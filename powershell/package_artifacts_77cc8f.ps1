#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "6bdbb930fbcaec49a8241692a14d911cf38ea57ae1ce2b6ae046c7ebae2ee297", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "powershell"}
# package_artifacts.py — portiert nach powershell
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory=$true)]
    [string]$OutputDir,

    [string]$AndroidApk,

    [string]$AndroidSource = "$PROJECT_ROOT/mobile/android",

    [string]$IosSource = "$PROJECT_ROOT/mobile/ios",

    [string]$NativeSharedSource = "$PROJECT_ROOT/mobile/shared"
)

$ErrorActionPreference = "Stop"

$ROOT = Resolve-Path "$PSScriptRoot/../.."
$PROJECT_ROOT = Resolve-Path "$ROOT/.."
$EXCLUDED_PARTS = @("__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods")

function Add-Tree {
    param(
        [System.IO.Compression.ZipArchive]$Archive,
        [System.IO.FileInfo]$Source,
        [string]$Prefix = ""
    )

    Get-ChildItem -Path $Source -Recurse -File | 
    Where-Object {
        $relativePath = Resolve-Path $_.FullName -Relative
        $parts = $relativePath.Split([System.IO.Path]::DirectorySeparatorChar)
        $excluded = $false
        foreach ($part in $parts) {
            if ($EXCLUDED_PARTS -contains $part) {
                $excluded = $true
                break
            }
        }
        if (-not $excluded -and $_.Extension -notin @(".pyc", ".aar")) {
            return $true
        }
        return $false
    } |
    ForEach-Object {
        $relative = Resolve-Path $_.FullName -Relative
        $archivePath = Join-Path $Prefix $relative
        $entry = New-Object System.IO.Compression.ZipArchiveEntry($Archive, $archivePath.Replace("\", "/"))
        $entry.LastWriteTime = [DateTime]::new(1980, 1, 1)
        $reader = [System.IO.File]::OpenRead($_.FullName)
        $writer = $entry.Open()
        $reader.CopyTo($writer)
        $reader.Close()
        $writer.Close()
    }
}

$manifestContent = Get-Content "$ROOT/browser-extension/manifest.json" -Raw | ConvertFrom-Json
$version = $manifestContent.version
$extensionZip = Join-Path $OutputDir "tiktok-live-companion-extension-$version.zip"
$pluginZip = Join-Path $OutputDir "tiktok-live-companion-plugin-$version.zip"
$serviceZip = Join-Path $OutputDir "tiktok-live-companion-service-$version.zip"
$iosSourceZip = Join-Path $OutputDir "tiktok-live-companion-ios-$version-source.zip"
$androidSourceZip = Join-Path $OutputDir "tiktok-live-companion-android-$version-source.zip"
$androidApk = Join-Path $OutputDir "tiktok-live-companion-android-$version.apk"
$extensionDir = Join-Path $OutputDir "tiktok-live-companion-extension-$version"
$checksumFile = Join-Path $OutputDir "tiktok-live-companion-$version-SHA256.txt"

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

$resolvedExtensionDir = Resolve-Path $extensionDir -ErrorAction SilentlyContinue
if ($resolvedExtensionDir -and (Split-Path $resolvedExtensionDir.Parent.Path) -ne $OutputDir) {
    throw "Refusing to package outside the requested output directory"
}

if (Test-Path $extensionDir) {
    Remove-Item $extensionDir -Recurse -Force
}

Copy-Item "$ROOT/browser-extension" $extensionDir -Recurse
Copy-Item "$ROOT/companion-service" "$extensionDir/companion-service" -Recurse

Set-Content "$extensionDir/Sprachdienst-reparieren.cmd" '@echo off
call "%~dp0companion-service\Sprachdienst-reparieren.cmd"' -Encoding UTF8

$packageJson = @{
    name = "tiktok-live-companion-extension-package"
    private = $true
    version = $version
    scripts = @{
        setup = "npm --prefix companion-service run setup --"
        start = "npm --prefix companion-service start"
        test = "npm --prefix companion-service test"
    }
}
$packageJson | ConvertTo-Json -Depth 10 | Set-Content "$extensionDir/package.json" -Encoding UTF8

[System.IO.Compression.ZipFile]::CreateFromDirectory($extensionDir, $extensionZip)

$pluginTempDir = Join-Path ([System.IO.Path]::GetTempPath()) "plugin-temp"
if (Test-Path $pluginTempDir) {
    Remove-Item $pluginTempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $pluginTempDir | Out-Null
Copy-Item "$ROOT/*" $pluginTempDir -Recurse -Force
Add-Type -AssemblyName System.IO.Compression.FileSystem
$pluginArchive = [System.IO.Compression.ZipFile]::Open($pluginZip, "Create")
Add-Tree -Archive $pluginArchive -Source $pluginTempDir -Prefix "tiktok-live-companion"
$pluginArchive.Dispose()
Remove-Item $pluginTempDir -Recurse -Force

$serviceTempDir = Join-Path ([System.IO.Path]::GetTempPath()) "service-temp"
if (Test-Path $serviceTempDir) {
    Remove-Item $serviceTempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $serviceTempDir | Out-Null
Copy-Item "$ROOT/companion-service/*" $serviceTempDir -Recurse -Force
[System.IO.Compression.ZipFile]::CreateFromDirectory($serviceTempDir, $serviceZip)
Remove-Item $serviceTempDir -Recurse -Force

$iosSourceResolved = Resolve-Path $IosSource
$androidSourceResolved = Resolve-Path $AndroidSource
if (-not (Test-Path $iosSourceResolved -PathType Container) -or -not (Test-Path $androidSourceResolved -PathType Container)) {
    throw "--ios-source and --android-source must point to existing source directories"
}

$nativeSharedResolved = Resolve-Path $NativeSharedSource
if (-not (Test-Path "$nativeSharedResolved/native/tlc_peak_limiter.h" -PathType Leaf)) {
    throw "Shared native limiter source is required for both mobile source packages"
}

$iosArchive = [System.IO.Compression.ZipFile]::Open($iosSourceZip, "Create")
Add-Tree -Archive $iosArchive -Source $iosSourceResolved -Prefix "TikTokLiveCompanion-iOS"
Add-Tree -Archive $iosArchive -Source $nativeSharedResolved -Prefix "shared"
$iosArchive.Dispose()

$androidArchive = [System.IO.Compression.ZipFile]::Open($androidSourceZip, "Create")
Add-Tree -Archive $androidArchive -Source $androidSourceResolved -Prefix "TikTokLiveCompanion-Android"
Add-Tree -Archive $androidArchive -Source $nativeSharedResolved -Prefix "shared"
$androidArchive.Dispose()

if ($AndroidApk) {
    $sourceApk = Resolve-Path $AndroidApk
    if (-not (Test-Path $sourceApk -PathType Leaf) -or [System.IO.Path]::GetExtension($sourceApk) -ne ".apk") {
        throw "--android-apk must point to an existing APK"
    }
    if ((Resolve-Path $sourceApk) -ne (Resolve-Path $androidApk)) {
        Copy-Item $sourceApk $androidApk
    }
}

$artifacts = @($extensionZip, $pluginZip, $serviceZip, $iosSourceZip, $androidSourceZip)
if (Test-Path $androidApk) {
    $artifacts += $androidApk
}

$checksums = @()
foreach ($artifact in $artifacts) {
    $hash = Get-FileHash $artifact -Algorithm SHA256
    $checksums += "$($hash.Hash)  $(Split-Path $artifact -Leaf)"
}
Set-Content $checksumFile ($checksums -join "`n") -Encoding UTF8

$result = @{
    extension_dir = $extensionDir
    extension_zip = $extensionZip
    plugin_zip = $pluginZip
    service_zip = $serviceZip
    ios_source_zip = $iosSourceZip
    android_source_zip = $androidSourceZip
    android_apk = if (Test-Path $androidApk) { $androidApk } else { $null }
    checksum_file = $checksumFile
    version = $version
}

ConvertTo-Json $result -Depth 10
