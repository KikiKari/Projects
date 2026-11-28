#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "50a16fce1b9d9da8d7bf9cb334579ec760c1f7633e3a7d79ba0f3edb2f56d3ff", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "powershell"}
# package_artifacts.py — portiert nach powershell
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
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

# Define constants
$ROOT = Resolve-Path "$PSScriptRoot/../.."
$PROJECT_ROOT = Resolve-Path "$ROOT/.."
$EXCLUDED_PARTS = @("__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods")

function Add-Tree {
    param(
        [System.IO.Compression.ZipArchive]$Archive,
        [System.IO.FileInfo]$Source,
        [string]$Prefix = ""
    )

    Get-ChildItem -Path $Source.FullName -Recurse | Where-Object {
        $_.PSIsContainer -eq $false -and
        ($EXCLUDED_PARTS | ForEach-Object { $_ -in $_.FullName.Split([System.IO.Path]::DirectorySeparatorChar) }) -eq $false -and
        $_.Extension -notin @(".pyc", ".aar")
    } | Sort-Object FullName | ForEach-Object {
        $relativePath = $_.FullName.Substring($Source.FullName.Length + 1)
        $entryName = if ($Prefix) { "$Prefix/$relativePath" } else { $relativePath }
        $entryName = $entryName.Replace("\", "/") # Ensure forward slashes for zip entries
        
        $entry = $Archive.CreateEntry($entryName, [System.IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = [DateTime]::new(1980, 1, 1)
        
        # Set permissions based on filename
        if ($_.Name -eq "gradlew") {
            $entry.ExternalAttributes = 0x81A40000 # 0o100755 << 16
        } else {
            $entry.ExternalAttributes = 0x81800000 # 0o100644 << 16
        }

        $stream = $entry.Open()
        try {
            [System.IO.File]::OpenRead($_.FullName).CopyTo($stream)
        } finally {
            $stream.Close()
        }
    }
}

# Create output directory if it doesn't exist
if (!(Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}
$outputDirResolved = Resolve-Path $OutputDir

# Read manifest and get version
$manifestContent = Get-Content "$ROOT/browser-extension/manifest.json" -Raw | ConvertFrom-Json
$version = $manifestContent.version

# Define artifact paths
$extensionZip = Join-Path $outputDirResolved "tiktok-live-companion-extension-$version.zip"
$pluginZip = Join-Path $outputDirResolved "tiktok-live-companion-plugin-$version.zip"
$serviceZip = Join-Path $outputDirResolved "tiktok-live-companion-service-$version.zip"
$iosSourceZip = Join-Path $outputDirResolved "tiktok-live-companion-ios-$version-source.zip"
$androidSourceZip = Join-Path $outputDirResolved "tiktok-live-companion-android-$version-source.zip"
$androidApk = Join-Path $outputDirResolved "tiktok-live-companion-android-$version.apk"
$extensionDir = Join-Path $outputDirResolved "tiktok-live-companion-extension-$version"
$checksumFile = Join-Path $outputDirResolved "tiktok-live-companion-$version-SHA256.txt"

# Validate extension directory location
$resolvedExtensionDir = Resolve-Path $extensionDir -ErrorAction SilentlyContinue
if ($resolvedExtensionDir.Parent -ne $outputDirResolved) {
    throw "Refusing to package outside the requested output directory"
}

# Remove existing extension directory if present
if (Test-Path $extensionDir) {
    Remove-Item $extensionDir -Recurse -Force
}

# Copy browser-extension and companion-service directories
Copy-Item "$ROOT/browser-extension" $extensionDir -Recurse
Copy-Item "$ROOT/companion-service" "$extensionDir/companion-service" -Recurse

# Create Windows batch file
Set-Content "$extensionDir/Sprachdienst-reparieren.cmd" '@echo off
call "%~dp0companion-service\Sprachdienst-reparieren.cmd"' -Encoding UTF8

# Create package.json content
$packageJsonContent = @{
    name = "tiktok-live-companion-extension-package"
    private = $true
    version = $version
    scripts = @{
        setup = "npm --prefix companion-service run setup --"
        start = "npm --prefix companion-service start"
        test = "npm --prefix companion-service test"
    }
} | ConvertTo-Json -Depth 10
Set-Content "$extensionDir/package.json" "$packageJsonContent`n" -Encoding UTF8

# Package extension zip
[System.IO.Compression.ZipFile]::CreateFromDirectory($extensionDir, $extensionZip, [System.IO.Compression.CompressionLevel]::Optimal, $false)

# Package plugin zip with custom tree addition
$pluginArchive = [System.IO.Compression.ZipFile]::Open($pluginZip, "Create")
try {
    Add-Tree -Archive $pluginArchive -Source (Get-Item $ROOT) -Prefix "tiktok-live-companion"
} finally {
    $pluginArchive.Dispose()
}

# Package service zip with custom tree addition
$serviceArchive = [System.IO.Compression.ZipFile]::Open($serviceZip, "Create")
try {
    Add-Tree -Archive $serviceArchive -Source (Get-Item "$ROOT/companion-service")
} finally {
    $serviceArchive.Dispose()
}

# Resolve source directories
$iosSourceResolved = Resolve-Path $IosSource
$androidSourceResolved = Resolve-Path $AndroidSource
if (!(Test-Path $iosSourceResolved -PathType Container) -or !(Test-Path $androidSourceResolved -PathType Container)) {
    throw "--ios-source and --android-source must point to existing source directories"
}

$nativeSharedResolved = Resolve-Path $NativeSharedSource
if (!(Test-Path "$nativeSharedResolved/native/tlc_peak_limiter.h" -PathType Leaf)) {
    throw "Shared native limiter source is required for both mobile source packages"
}

# Package iOS source zip
$iosArchive = [System.IO.Compression.ZipFile]::Open($iosSourceZip, "Create")
try {
    Add-Tree -Archive $iosArchive -Source $iosSourceResolved -Prefix "TikTokLiveCompanion-iOS"
    Add-Tree -Archive $iosArchive -Source $nativeSharedResolved -Prefix "shared"
} finally {
    $iosArchive.Dispose()
}

# Package Android source zip
$androidArchive = [System.IO.Compression.ZipFile]::Open($androidSourceZip, "Create")
try {
    Add-Tree -Archive $androidArchive -Source $androidSourceResolved -Prefix "TikTokLiveCompanion-Android"
    Add-Tree -Archive $androidArchive -Source $nativeSharedResolved -Prefix "shared"
} finally {
    $androidArchive.Dispose()
}

# Handle optional Android APK
if ($AndroidApk) {
    $sourceApkResolved = Resolve-Path $AndroidApk
    if (!(Test-Path $sourceApkResolved -PathType Leaf) -or [System.IO.Path]::GetExtension($sourceApkResolved) -ne ".apk") {
        throw "--android-apk must point to an existing APK"
    }
    if ((Resolve-Path $sourceApkResolved).Path -ne (Resolve-Path $androidApk).Path) {
        Copy-Item $sourceApkResolved $androidApk
    }
}

# Collect all artifacts for checksum calculation
$artifacts = @($extensionZip, $pluginZip, $serviceZip, $iosSourceZip, $androidSourceZip)
if (Test-Path $androidApk) {
    $artifacts += $androidApk
}

# Calculate SHA256 checksums
$checksums = @()
foreach ($artifact in $artifacts) {
    $hash = Get-FileHash $artifact -Algorithm SHA256
    $checksums += "{0}  {1}" -f $hash.Hash.ToLower(), (Split-Path $artifact -Leaf)
}
Set-Content $checksumFile ($checksums -join "`n") -Encoding UTF8

# Output result JSON
$result = @{
    extension_dir = (Resolve-Path $extensionDir).Path
    extension_zip = (Resolve-Path $extensionZip).Path
    plugin_zip = (Resolve-Path $pluginZip).Path
    service_zip = (Resolve-Path $serviceZip).Path
    ios_source_zip = (Resolve-Path $iosSourceZip).Path
    android_source_zip = (Resolve-Path $androidSourceZip).Path
    android_apk = if (Test-Path $androidApk) { (Resolve-Path $androidApk).Path } else { $null }
    checksum_file = (Resolve-Path $checksumFile).Path
    version = $version
}
$result | ConvertTo-Json -Compress
