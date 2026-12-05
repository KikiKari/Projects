#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "880c9b12191960e35af3903ad3d3a3f4debeb869f5e4f3bd985e9911661a405f", "source_sha256": "fecaa7522aec9008996f5664c745893f7fb7a2a4a3134a9f2855acde7f79596c", "target_language": "powershell"}
# extract-tiktok-streamlink.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/extraction-methods/extract-tiktok-streamlink.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Bounded fallback used by the enhanced extractor. Output is normalized again
# by tiktok-get-stream.js; standalone success must remain URL-only unless
# --json is requested. Exit 75 means preflight overload.

param(
    [Parameter(Mandatory=$true)]
    [string]$Username,
    [Parameter(Mandatory=$false)]
    [string]$Quality = "best",
    [Parameter(Mandatory=$false)]
    [string]$JsonFlag = ""
)

# Normalize username (remove leading @)
$Username = $Username.TrimStart('@')

# Validate username
if ($Username -notmatch '^[A-Za-z0-9._]{1,24}$') {
    Write-Error "Invalid TikTok username" -ErrorAction Stop
    exit 64
}

# Validate quality
$validQualities = @("best", "worst", "original", "1080p60", "720p60", "720p", "540p", "360p", "auto")
if ($Quality -notin $validQualities) {
    Write-Error "Invalid stream quality" -ErrorAction Stop
    exit 64
}

# Get timestamp in UTC
$Timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

# Function to emit JSON
function Emit-Json {
    param(
        [string]$Success,
        [string]$Method,
        [string]$Username,
        [string]$Url,
        [string]$Quality,
        [string]$Author,
        [string]$Title,
        [string]$Error,
        [string]$Timestamp,
        [string]$Status
    )

    $values = @($Success, $Method, $Username, $Url, $Quality, $Author, $Title, $Error, $Timestamp, $Status)
    $keys = @("success", "method", "username", "url", "quality", "author", "title", "error", "timestamp", "status")
    
    $payload = @{}
    for ($i = 0; $i -lt $keys.Count; $i++) {
        if ($values[$i] -ne "") {
            if ($keys[$i] -eq "success") {
                $payload[$keys[$i]] = ($values[$i].ToLower() -eq "true")
            } else {
                $payload[$keys[$i]] = $values[$i]
            }
        }
    }
    
    # Convert to JSON using PowerShell's built-in cmdlet
    $json = $payload | ConvertTo-Json -Depth 10 -Compress
    Write-Output $json
}

# Check system load
try {
    $loadAvg = (Get-CimInstance -ClassName Win32_PerfRawData_PerfOS_System).SystemUpTime
    # PowerShell doesn't provide load average directly, so we approximate with CPU usage
    $cpuUsage = (Get-CimInstance -ClassName Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
    $cpuCount = (Get-CimInstance -ClassName Win32_ComputerSystem).NumberOfLogicalProcessors
    $loadPerCpu = $cpuUsage / 100.0 / $cpuCount
} catch {
    $loadPerCpu = 0
}

$MAX_LOAD = if ($env:TIKTOK_MAX_LOAD_PER_CPU) { [double]$env:TIKTOK_MAX_LOAD_PER_CPU } else { 1.5 }

if ($loadPerCpu -gt $MAX_LOAD) {
    Emit-Json "false" "streamlink" $Username "" $Quality "" "" "host overloaded" $Timestamp "overloaded" | Write-Error
    exit 75
}

# Check if streamlink is installed
try {
    $streamlinkPath = Get-Command streamlink -ErrorAction Stop | Select-Object -ExpandProperty Source
} catch {
    Emit-Json "false" "streamlink" $Username "" $Quality "" "" "streamlink not installed" $Timestamp "dependency_missing" | Write-Error
    exit 2
}

# Build live URL and selector
$LIVE_URL = "https://www.tiktok.com/@$Username/live"

switch ($Quality) {
    "original" { $SELECTOR = "origin,uhd_60,hd_60,hd,sd,ld,best,worst" }
    "auto" { $SELECTOR = "best,origin,uhd_60,hd_60,hd,sd,ld,worst" }
    "1080p60" { $SELECTOR = "uhd_60,hd_60,hd,sd,ld,worst" }
    "720p60" { $SELECTOR = "hd_60,hd,sd,ld,worst" }
    "720p" { $SELECTOR = "hd,sd,ld,worst" }
    "540p" { $SELECTOR = "sd,ld,worst" }
    "360p" { $SELECTOR = "ld,worst" }
    default { $SELECTOR = $Quality }
}

# Try to get stream with --json first
try {
    $OUTPUT = & streamlink --json $LIVE_URL $SELECTOR 2>&1
    $EXIT_CODE = $LASTEXITCODE
} catch {
    $OUTPUT = ""
    $EXIT_CODE = 1
}

if ($EXIT_CODE -ne 0 -or [string]::IsNullOrWhiteSpace($OUTPUT)) {
    # Fallback to --stream-url
    try {
        $URL = & streamlink --stream-url $LIVE_URL $SELECTOR 2>&1
        $EXIT_CODE = $LASTEXITCODE
    } catch {
        $URL = ""
        $EXIT_CODE = 1
    }

    if ($EXIT_CODE -ne 0 -or [string]::IsNullOrWhiteSpace($URL)) {
        Emit-Json "false" "streamlink" $Username "" $Quality "" "" "streamlink failed or no stream found" $Timestamp "offline" | Write-Error
        exit 1
    }

    if ($JsonFlag -eq "--json") {
        Emit-Json "true" "streamlink" $Username $URL $Quality "" "" "" $Timestamp "live"
    } else {
        Write-Output $URL
    }
    exit 0
}

# Parse JSON output from streamlink
try {
    $parsedData = $OUTPUT | ConvertFrom-Json
    $url = $parsedData.url
    $streams = $parsedData.streams

    if ([string]::IsNullOrWhiteSpace($url) -and $streams -is [System.Collections.IDictionary]) {
        foreach ($key in @("best", "worst") + $streams.Keys) {
            $value = $streams[$key]
            if ($value -is [System.Collections.IDictionary] -and $value.url) {
                $url = $value.url
                break
            }
        }
    }

    $metadata = $parsedData.metadata
    $author = if ($metadata) { $metadata.author } else { "" }
    $title = if ($metadata) { $metadata.title } else { "" }

    $PARSED = [PSCustomObject]@{
        url = $url
        author = $author
        title = $title
    } | ConvertTo-Json -Depth 10 -Compress
} catch {
    Emit-Json "false" "streamlink" $Username "" $Quality "" "" "invalid streamlink JSON" $Timestamp "technical_error" | Write-Error
    exit 2
}

# Extract fields from parsed JSON
try {
    $parsedObj = $PARSED | ConvertFrom-Json
    $URL = $parsedObj.url
    $AUTHOR = $parsedObj.author
    $TITLE = $parsedObj.title
} catch {
    Emit-Json "false" "streamlink" $Username "" $Quality "" "" "could not parse parsed JSON" $Timestamp "technical_error" | Write-Error
    exit 2
}

if ([string]::IsNullOrWhiteSpace($URL)) {
    Emit-Json "false" "streamlink" $Username "" $Quality $AUTHOR $TITLE "could not extract stream URL" $Timestamp "offline" | Write-Error
    exit 1
}

if ($JsonFlag -eq "--json") {
    Emit-Json "true" "streamlink" $Username $URL $Quality $AUTHOR $TITLE "" $Timestamp "live"
} else {
    Write-Output $URL
}
