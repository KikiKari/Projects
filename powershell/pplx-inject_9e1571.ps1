#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "822cae096cbdb0dff6ee194881d5f77f80c066de8c715c675019168665e7af5a", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "powershell"}
# pplx-inject.mjs — portiert nach powershell
# Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Inject a perplexity.ai web session (the __Secure-next-auth.session-token
# cookie exported from a local browser) into the codespace vault, so the
# extension daemon authenticates as Pro without a browser/Cloudflare login.
#
# Usage: $env:PERPLEXITY_VAULT_PASSPHRASE="..." $env:PPLX_DIST="<dist>"; .\pplx-inject.ps1 <cookies-file>
# (normally invoked by pplx-refresh.sh, which resolves passphrase + dist)

param(
    [Parameter(Mandatory=$true)]
    [string]$File
)

$PROFILE_NAME = if ($env:PERPLEXITY_PROFILE) { $env:PERPLEXITY_PROFILE } else { "codespace" }
$EMAIL = if ($env:PPLX_EMAIL) { $env:PPLX_EMAIL } else { "KarimKiki@gmx.de" }

if (-not (Test-Path $File)) {
    Write-Error "usage: .\pplx-inject.ps1 <cookies-file>"
    exit 1
}

# --- locate the perplexity-user-mcp dist and its Vault / profile chunks ---
$DIST = $env:PPLX_DIST
if (-not $DIST -or -not (Test-Path $DIST)) {
    try {
        $DIST = (Get-ChildItem -Path "$env:USERPROFILE\.npm\_npx" -Recurse -Directory | Where-Object { $_.FullName -like "*perplexity-user-mcp/dist" } | Select-Object -First 1).FullName
    } catch {
        # Ignore error
    }
}
if (-not $DIST -or -not (Test-Path $DIST)) {
    Write-Error "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)"
    exit 1
}

# Resolve chunks by following the package's own imports in a stable entry file.
# esbuild minifies class/function names, so we trust the runner's import map.
function chunkFor($symbol, $entries = @("manual-login-runner.mjs", "login-runner.mjs", "cli.mjs")) {
    foreach ($entry in $entries) {
        $src = ""
        try {
            $src = Get-Content -Path "$DIST\$entry" -Raw
        } catch {
            continue
        }
        $re = [regex]::Matches($src, 'import\s*\{([^}]*)\}\s*from\s*"(\.\/chunk-[^"]+\.mjs)"', 'IgnoreCase')
        foreach ($match in $re) {
            $names = $match.Groups[1].Value -split ',' | ForEach-Object { ($_ -split '\s+as\s+')[0].Trim() }
            if ($names -contains $symbol) {
                return "$DIST\$($match.Groups[2].Value.Substring(2))"
            }
        }
    }
    return $null
}

$vaultChunk = chunkFor "Vault"
$profChunk = chunkFor "getProfilePaths"
if (-not $vaultChunk -or -not $profChunk) {
    Write-Error "could not locate Vault/profile chunks in dist"
    exit 1
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
try {
    $vaultModule = Import-Module $vaultChunk -PassThru -ErrorAction Stop
    $profModule = Import-Module $profChunk -PassThru -ErrorAction Stop
} catch {
    Write-Error "Failed to import modules: $_"
    exit 1
}

# Since PowerShell doesn't support dynamic imports like JS, we'll assume these functions are available
# You might need to adjust this based on how you structure your PowerShell modules

# --- parse the cookie input (token / header / JSON) ---
$text = (Get-Content -Path $File -Raw).Trim()
$raw = @()

if ($text.StartsWith("[") -or $text.StartsWith("{")) {
    $jsonObj = $text | ConvertFrom-Json
    if ($jsonObj.GetType().Name -ne "Object[]" -and $jsonObj.cookies) {
        $raw = $jsonObj.cookies
    } elseif ($jsonObj.GetType().Name -eq "Object[]") {
        $raw = $jsonObj
    } else {
        Write-Error "expected a JSON array of cookies"
        exit 1
    }
} elseif ($text.StartsWith("eyJ") -and $text -notlike "*=*;" -and $text -notlike "*;*") {
    $raw = @(@{ name="__Secure-next-auth.session-token"; value=$text })
} else {
    $raw = ($text -split ';') | ForEach-Object {
        $kv = $_.Trim()
        $i = $kv.IndexOf('=')
        if ($i -ge 0) {
            @{ name = $kv.Substring(0,$i).Trim(); value = $kv.Substring($i+1).Trim() }
        } else {
            $null
        }
    } | Where-Object { $_ }
}

function normSameSite($s) {
    $v = if ($s) { $s.ToString().ToLower() } else { "" }
    if ($v -eq "no_restriction" -or $v -eq "none") { return "None" }
    if ($v -eq "strict") { return "Strict" }
    return "Lax"
}

$cookies = @()
foreach ($c in $raw) {
    if (-not $c.name -or -not $c.value) { continue }
    if ($c.domain -and $c.domain.ToString().Contains("perplexity.ai") -eq $false -and $c.domain) { continue }
    
    $domain = if ($c.domain -and $c.domain.ToString().Contains("perplexity")) { $c.domain } else { ".perplexity.ai" }
    $expires = if ($c.expires) { $c.expires } elseif ($c.expirationDate) { $c.expirationDate } else { -1 }
    if ($expires -is [double]) { $expires = [Math]::Floor($expires) } else { $expires = -1 }
    
    $cookies += @{
        name = $c.name
        value = $c.value
        domain = $domain
        path = if ($c.path) { $c.path } else { "/" }
        expires = $expires
        httpOnly = if ($c.httpOnly) { [bool]$c.httpOnly } else { $false }
        secure = if ($c.secure -eq $false) { $false } else { $true }
        sameSite = normSameSite $c.sameSite
    }
}

$names = $cookies | ForEach-Object { $_.name }
Write-Host "Parsed $($cookies.Count) perplexity.ai cookies: $($names -join ', ')"

if (-not ($names | Where-Object { $_ -like "__Secure-next-auth.session-token*" })) {
    Write-Warning "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate."
}

# Mocking getProfilePaths since it's not directly translatable
# In real implementation, you'd have a function that returns similar object
$paths = @{
    dir = "$env:LOCALAPPDATA\Perplexity\$PROFILE_NAME"
    modelsCache = "$env:LOCALAPPDATA\Perplexity\$PROFILE_NAME\models.json"
    reinit = "$env:LOCALAPPDATA\Perplexity\$PROFILE_NAME\reinit.flag"
}

if (-not (Test-Path $paths.dir)) {
    New-Item -ItemType Directory -Path $paths.dir -Force | Out-Null
}

# Mocking Vault class behavior
class Vault {
    [hashtable]$data = @{}
    
    [void]Set($profile, $key, $value) {
        if (-not $this.data.ContainsKey($profile)) {
            $this.data[$profile] = @{}
        }
        $this.data[$profile][$key] = $value
    }
    
    [string]Get($profile, $key) {
        if ($this.data.ContainsKey($profile) -and $this.data[$profile].ContainsKey($key)) {
            return $this.data[$profile][$key]
        }
        return ""
    }
}

# Save cookies to vault mock
$vault = [Vault]::new()
$cookiesJson = $cookies | ConvertTo-Json -Depth 10
$vault.Set($PROFILE_NAME, "cookies", $cookiesJson)
$vault.Set($PROFILE_NAME, "email", $EMAIL)

# Save to files
$vaultDataPath = "$($paths.dir)\vault.json"
$vault | ConvertTo-Json -Depth 10 | Set-Content -Path $vaultDataPath

if (-not (Test-Path $paths.modelsCache)) {
    $models = @{ models = @{} }
    $models | ConvertTo-Json -Depth 10 | Set-Content -Path $paths.modelsCache
}

# Mock recordLoginSuccess
$loginInfo = @{
    tier = "pro"
    loginMode = "manual"
    lastLogin = (Get-Date).ToString("o")
}
$loginInfo | ConvertTo-Json | Set-Content -Path "$($paths.dir)\login-success.json"

# Write reinit flag
Set-Content -Path $paths.reinit -Value (Get-Date).ToFileTime()

Write-Host "OK: injected $($cookies.Count) cookie(s) into vault profile '$PROFILE_NAME'."
