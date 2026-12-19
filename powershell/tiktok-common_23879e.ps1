# abstraction-provenance: {"artifact_sha256": "fc0cd1d3a9d2754d5be01564b25eda20c6044455fc0b42b387fbf444910a3a5a", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "powershell"}
# tiktok-common.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# Shared TikTok LIVE safety contract: handle normalization, per-CPU load
# preflight, exact account LIVE selectors, strict HTTPS TikTok-CDN FLV
# validation, and normalized extractor statuses.

$script:DEFAULT_MAX_LOAD_PER_CPU = 1.5
$script:USERNAME_PATTERN = '^[A-Za-z0-9._]{1,24}$'
$script:FAILURE_STATUSES = @(
    'offline',
    'restricted',
    'overloaded',
    'dependency_missing',
    'technical_error'
) | ForEach-Object { $_ } | Sort-Object -Unique

function Normalize-Username {
    param(
        [Parameter(Mandatory = $false)]
        [string]$Raw
    )
    $username = ($Raw -replace '^@+', '').Trim()
    if (-not ($username -match $script:USERNAME_PATTERN)) {
        throw 'Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores'
    }
    return $username
}

function Get-LoadState {
    param(
        [hashtable]$Env = $env
    )
    $cpuCount = [Math]::Max(1, (Get-CimInstance -ClassName Win32_ComputerSystem).NumberOfLogicalProcessors)
    $observed = if ($null -eq $Env.TIKTOK_TEST_LOAD_PER_CPU) {
        # PowerShell does not have a direct equivalent to os.loadavg()
        # We approximate with CPU usage over 1 second
        $prevCpu = Get-Counter '\Processor(_Total)\% Processor Time' -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 1000
        $currCpu = Get-Counter '\Processor(_Total)\% Processor Time' -ErrorAction SilentlyContinue
        if ($prevCpu -and $currCpu) {
            $load = ($currCpu.CounterSamples[0].CookedValue - $prevCpu.CounterSamples[0].CookedValue) / 100
        } else {
            $load = 0
        }
        $load / $cpuCount
    } else {
        [double]$Env.TIKTOK_TEST_LOAD_PER_CPU
    }
    $maximum = if ($null -eq $Env.TIKTOK_MAX_LOAD_PER_CPU) {
        $script:DEFAULT_MAX_LOAD_PER_CPU
    } else {
        [double]$Env.TIKTOK_MAX_LOAD_PER_CPU
    }
    if (-not [double]::IsFinite($observed) -or -not [double]::IsFinite($maximum) -or $maximum -le 0) {
        throw 'Invalid TikTok load configuration'
    }
    return @{
        overloaded = $observed -gt $maximum
        loadPerCpu = $observed
        maximum    = $maximum
    }
}

function Invoke-EnforceLoadLimit {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Method
    )
    $state = Get-LoadState
    if (-not $state.overloaded) {
        return $state
    }
    $json = @{
        status       = 'overloaded'
        method       = $Method
        loadPerCpu   = [math]::Round($state.loadPerCpu, 3)
        maximum      = $state.maximum
        message      = 'Host is overloaded; retry on another node or later'
    } | ConvertTo-Json -Compress
    Write-Error $json -ErrorAction Continue
    exit 75
}

function Get-LiveHrefSelectors {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username
    )
    $href = "/@$Username/live"
    return @(
        "a[href=`"$href`"]",
        "a[href^=`"$href?`"]"
    )
}

function Test-AllowedStreamUrl {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )
    try {
        $url = New-Object System.Uri($Value)
        $hostname = $url.Host.ToLower()
        return $url.Scheme -eq 'https' -and
            $url.LocalPath.ToLower().Contains('.flv') -and
            $hostname -match '(^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com$'
    } catch {
        return $false
    }
}

function Test-SuccessfulStreamResponse {
    param(
        [Parameter(Mandatory = $true)]
        [int]$Status,
        [Parameter(Mandatory = $true)]
        [string]$Value
    )
    return $Status -ge 200 -and $Status -lt 300 -and (Test-AllowedStreamUrl -Value $Value)
}

$script:QUALITY_URL_PATTERN = '_(?:uhd_60|hd_60|origin|hd|sd|ld|ao)\.(?:flv|m3u8)'

function Get-QualityKeyFromUrl {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )
    try {
        $url = New-Object System.Uri($Value)
        if ($url.LocalPath -match $script:QUALITY_URL_PATTERN) {
            return $Matches[1]
        }
        return $null
    } catch {
        return $null
    }
}

function Normalize-ExtractorResult {
    param(
        [Parameter(Mandatory = $true)]
        $Value,
        [Parameter(Mandatory = $true)]
        [string]$Method,
        [Parameter(Mandatory = $true)]
        [string]$Username
    )
    $technicalError = @{
        success  = $false
        status   = 'technical_error'
        method   = $Method
        username = $Username
        message  = 'invalid extractor result'
    }
    if (-not $Value -or $Value -isnot [hashtable] -or $Value -is [array]) {
        return $technicalError
    }
    if ($Value.success -eq $true) {
        if ($Value.status -ne 'live' -or -not (Test-AllowedStreamUrl -Value $Value.url)) {
            return $technicalError
        }
        return @{
            success = $true
            status  = 'live'
            url     = $Value.url
            streams = $Value.streams
            allUrls = $Value.allUrls
        }
    }
    if ($Value.success -ne $false) {
        return $technicalError
    }
    $result = @{
        success  = $false
        status   = if ($script:FAILURE_STATUSES -contains $Value.status) { $Value.status } else { 'technical_error' }
        method   = if ($Value.method -is [string]) { $Value.method } else { $Method }
        username = if ($Value.username -is [string]) { $Value.username } else { $Username }
    }
    # Remove url, streams, allUrls if present
    $result.Remove('url') | Out-Null
    $result.Remove('streams') | Out-Null
    $result.Remove('allUrls') | Out-Null
    return $result
}

function Classify-FinalFailure {
    param(
        [Parameter(Mandatory = $true)]
        [array]$Results
    )
    $statuses = @()
    foreach ($result in $Results) {
        if ($result -and $result.status -and $script:FAILURE_STATUSES -contains $result.status) {
            $statuses += $result.status
        }
    }
    $uniqueStatuses = $statuses | Sort-Object -Unique
    if ($uniqueStatuses -contains 'overloaded') { return 'overloaded' }
    if ($uniqueStatuses -contains 'restricted') { return 'restricted' }
    if ($uniqueStatuses -contains 'technical_error') { return 'technical_error' }
    if ($uniqueStatuses -contains 'offline') { return 'offline' }
    if ($uniqueStatuses -contains 'dependency_missing') { return 'dependency_missing' }
    return 'technical_error'
}

function Get-ExitCodeForResult {
    param(
        [Parameter(Mandatory = $false)]
        $Result
    )
    if ($Result -and $Result.success -eq $true -and $Result.status -eq 'live') {
        return 0
    }
    if ($Result -and $Result.status -eq 'overloaded') {
        return 75
    }
    if ($Result -and @('offline', 'restricted') -contains $Result.status) {
        return 1
    }
    return 2
}

function Classify-DirectLiveState {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username,
        [Parameter(Mandatory = $true)]
        [string]$CurrentPath,
        [Parameter(Mandatory = $false)]
        [string]$Title = '',
        [Parameter(Mandatory = $false)]
        [string]$BodyText = '',
        [Parameter(Mandatory = $false)]
        [bool]$SuccessfulStreamResponse = $false
    )
    $expectedPath = "/@$Username/live"
    if ($CurrentPath -ne $expectedPath) {
        return @{
            status = 'offline'
            reason = 'target live page redirected'
        }
    }
    if ($SuccessfulStreamResponse) {
        return @{
            status = 'live'
            reason = 'successful TikTok CDN stream response'
        }
    }
    $normalizedBody = ($BodyText -replace '\s+', ' ').ToLower()
    $normalizedTitle = $Title.ToLower()
    $accountLiveTitle = $normalizedTitle -contains "(@$($Username.ToLower())) is live" -or
        $normalizedTitle -like "*(@$($Username.ToLower())) is live*" -or
        $normalizedTitle -like "*is live*@$($Username.ToLower())*" -or
        $normalizedTitle -like "*@$($Username.ToLower())*is live*"
    $endedMarkers = @(
        'live has ended',
        'das live ist beendet',
        'live wurde beendet',
        'dieses live ist beendet',
        'stream has ended'
    )
    foreach ($marker in $endedMarkers) {
        if ($normalizedBody -like "*$marker*") {
            return @{
                status = 'offline'
                reason = 'target live page reports ended stream'
            }
        }
    }
    $restrictionMarkers = @(
        'dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten',
        'melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen',
        'bei tiktok anmelden',
        'melde dich an für das volle live-erlebnis',
        'melde dich an für das vollständige erlebnis',
        'this live may contain content that could be uncomfortable',
        'log in to tiktok',
        'log in for the full live experience',
        'mature content',
        'age-restricted',
        'viewer discretion'
    )
    if ($accountLiveTitle) {
        foreach ($marker in $restrictionMarkers) {
            if ($normalizedBody -like "*$marker*") {
                return @{
                    status = 'restricted'
                    reason = 'target live page requires authentication'
                }
            }
        }
        return @{
            status = 'restricted'
            reason = 'target is live but no accessible media response was available'
        }
    }
    return @{
        status = 'offline'
        reason = 'no account-specific live signal'
    }
}

function Test-ForcedOffline {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Method,
        [Parameter(Mandatory = $true)]
        [string]$Username
    )
    if ($env:TIKTOK_TEST_OFFLINE -ne '1') {
        return $false
    }
    $json = @{
        success  = $false
        status   = 'offline'
        method   = $Method
        username = $Username
        message  = 'forced offline test mode'
    } | ConvertTo-Json -Compress
    Write-Error $json -ErrorAction Continue
    return $true
}

# Export functions for use in other scripts
Export-ModuleMember -Function Normalize-Username, Get-LoadState, Invoke-EnforceLoadLimit,
    Get-LiveHrefSelectors, Test-AllowedStreamUrl, Test-SuccessfulStreamResponse,
    Get-QualityKeyFromUrl, Normalize-ExtractorResult, Classify-FinalFailure,
    Get-ExitCodeForResult, Classify-DirectLiveState, Test-ForcedOffline
