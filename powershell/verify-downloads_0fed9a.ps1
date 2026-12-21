#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "75814e6ca7d68a8754d21280d17284b721ba006a1b5c0a92f674646ac2603d0f", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "powershell"}
# verify-downloads.py — portiert nach powershell
# Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

$baseUrl = $null
$report = $null
$arguments = @($args)
for ($i = 0; $i -lt $arguments.Count; $i++) {
    $argument = [string]$arguments[$i]
    if ($argument -eq '--base-url' -or $argument -eq '--report') {
        if ($i + 1 -ge $arguments.Count) {
            throw "Argument requires a value: $argument"
        }
        $i++
        if ($argument -eq '--base-url') {
            $baseUrl = [string]$arguments[$i]
        }
        else {
            $report = [string]$arguments[$i]
        }
    }
    elseif ($argument.StartsWith('--base-url=')) {
        $baseUrl = $argument.Substring('--base-url='.Length)
    }
    elseif ($argument.StartsWith('--report=')) {
        $report = $argument.Substring('--report='.Length)
    }
    else {
        throw "Unrecognized argument: $argument"
    }
}

if ($null -eq $baseUrl) {
    throw 'The --base-url argument is required.'
}
if ($null -eq $report) {
    throw 'The --report argument is required.'
}

function Get-ZipEntryCrcs {
    param(
        [Parameter(Mandatory)]
        [byte[]]$Data
    )

    $minimumOffset = [Math]::Max(0, $Data.Length - 65557)
    $endOffset = -1
    for ($offset = $Data.Length - 22; $offset -ge $minimumOffset; $offset--) {
        if ([BitConverter]::ToUInt32($Data, $offset) -eq [uint32]0x06054b50) {
            $commentLength = [BitConverter]::ToUInt16($Data, $offset + 20)
            if ($offset + 22 + $commentLength -eq $Data.Length) {
                $endOffset = $offset
                break
            }
        }
    }
    if ($endOffset -lt 0) {
        throw 'Invalid ZIP archive.'
    }

    [long]$entryCount = [BitConverter]::ToUInt16($Data, $endOffset + 10)
    [long]$centralOffset = [BitConverter]::ToUInt32($Data, $endOffset + 16)

    if ($entryCount -eq 65535 -or $centralOffset -eq 4294967295) {
        $locatorOffset = $endOffset - 20
        if ($locatorOffset -lt 0 -or [BitConverter]::ToUInt32($Data, $locatorOffset) -ne [uint32]0x07064b50) {
            throw 'Invalid ZIP64 archive.'
        }
        [long]$zip64Offset = [BitConverter]::ToUInt64($Data, $locatorOffset + 8)
        if ($zip64Offset -lt 0 -or $zip64Offset + 56 -gt $Data.Length) {
            throw 'Invalid ZIP64 archive.'
        }
        if ([BitConverter]::ToUInt32($Data, [int]$zip64Offset) -ne [uint32]0x06064b50) {
            throw 'Invalid ZIP64 archive.'
        }
        if ($entryCount -eq 65535) {
            $entryCount = [long][BitConverter]::ToUInt64($Data, [int]$zip64Offset + 32)
        }
        if ($centralOffset -eq 4294967295) {
            $centralOffset = [long][BitConverter]::ToUInt64($Data, [int]$zip64Offset + 48)
        }
    }

    if ($centralOffset -lt 0 -or $centralOffset -ge $Data.Length -or $entryCount -gt $Data.Length) {
        throw 'Invalid ZIP central directory.'
    }

    $crcs = [System.Collections.Generic.List[long]]::new()
    [long]$offset = $centralOffset
    for ([long]$i = 0; $i -lt $entryCount; $i++) {
        if ($offset + 46 -gt $Data.Length -or [BitConverter]::ToUInt32($Data, [int]$offset) -ne [uint32]0x02014b50) {
            throw 'Invalid ZIP central directory.'
        }
        $crcs.Add([long][BitConverter]::ToUInt32($Data, [int]$offset + 16))
        $nameLength = [BitConverter]::ToUInt16($Data, [int]$offset + 28)
        $extraLength = [BitConverter]::ToUInt16($Data, [int]$offset + 30)
        $commentLength = [BitConverter]::ToUInt16($Data, [int]$offset + 32)
        $offset += 46 + $nameLength + $extraLength + $commentLength
    }

    return ,$crcs.ToArray()
}

function Get-Crc32 {
    param(
        [Parameter(Mandatory)]
        [byte[]]$Data
    )

    [long]$crc = 4294967295
    foreach ($byte in $Data) {
        $crc = $crc -bxor [long]$byte
        for ($bit = 0; $bit -lt 8; $bit++) {
            if (($crc -band 1) -ne 0) {
                $crc = ($crc -shr 1) -bxor [long]3988292384
            }
            else {
                $crc = $crc -shr 1
            }
        }
    }
    return ($crc -bxor [long]4294967295)
}

function Test-ByteArraysEqual {
    param(
        [Parameter(Mandatory)]
        [byte[]]$First,
        [Parameter(Mandatory)]
        [byte[]]$Second
    )

    if ($First.Length -ne $Second.Length) {
        return $false
    }
    for ($i = 0; $i -lt $First.Length; $i++) {
        if ($First[$i] -ne $Second[$i]) {
            return $false
        }
    }
    return $true
}

$root = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$downloadsDirectory = Join-Path $root 'public/downloads'
$checksumPath = Join-Path $downloadsDirectory 'tiktok-live-companion-0.8.2-SHA256.txt'
$checksumText = [System.IO.File]::ReadAllText($checksumPath, [System.Text.Encoding]::UTF8)
$lines = [regex]::Split($checksumText, "\r\n|\n|\r")
if ($lines.Length -gt 0 -and $lines[$lines.Length - 1] -eq '') {
    $lines = $lines[0..($lines.Length - 2)]
}

$results = [System.Collections.Generic.List[object]]::new()
$httpClient = [System.Net.Http.HttpClient]::new()
$httpClient.Timeout = [TimeSpan]::FromSeconds(30)

try {
    foreach ($line in $lines) {
        $separator = $line.IndexOf('  ', [StringComparison]::Ordinal)
        if ($separator -lt 0) {
            throw "Invalid checksum line: $line"
        }
        $expected = $line.Substring(0, $separator)
        $name = $line.Substring($separator + 2)
        $url = $baseUrl.TrimEnd('/') + '/downloads/' + $name
        $data = $httpClient.GetByteArrayAsync($url).GetAwaiter().GetResult()

        $actual = [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($data)).ToLowerInvariant()
        $committedPath = Join-Path $downloadsDirectory $name
        $committedData = [System.IO.File]::ReadAllBytes($committedPath)
        if ($actual -cne $expected -or -not (Test-ByteArraysEqual -First $data -Second $committedData)) {
            throw "HTTP artifact mismatch: $name"
        }

        $memoryStream = [System.IO.MemoryStream]::new($data)
        try {
            $archive = [System.IO.Compression.ZipArchive]::new(
                $memoryStream,
                [System.IO.Compression.ZipArchiveMode]::Read,
                $false
            )
            try {
                $entryCrcs = Get-ZipEntryCrcs -Data $data
                if ($entryCrcs.Count -ne $archive.Entries.Count) {
                    throw "Corrupt archive: $name"
                }

                for ($entryIndex = 0; $entryIndex -lt $archive.Entries.Count; $entryIndex++) {
                    $entry = $archive.Entries[$entryIndex]
                    $entryStream = $entry.Open()
                    $entryMemory = [System.IO.MemoryStream]::new()
                    try {
                        $entryStream.CopyTo($entryMemory)
                        $entryData = $entryMemory.ToArray()
                    }
                    finally {
                        $entryStream.Dispose()
                        $entryMemory.Dispose()
                    }

                    if ((Get-Crc32 -Data $entryData) -ne $entryCrcs[$entryIndex]) {
                        throw "Corrupt archive: $name"
                    }
                }

                if ($name.Contains('-extension-', [StringComparison]::Ordinal)) {
                    $manifestEntry = $archive.GetEntry('manifest.json')
                    if ($null -eq $manifestEntry) {
                        throw "File not found in archive: manifest.json"
                    }
                    $manifestStream = $manifestEntry.Open()
                    $manifestMemory = [System.IO.MemoryStream]::new()
                    try {
                        $manifestStream.CopyTo($manifestMemory)
                        $manifest = [System.Text.Encoding]::UTF8.GetString($manifestMemory.ToArray()) | ConvertFrom-Json
                    }
                    finally {
                        $manifestStream.Dispose()
                        $manifestMemory.Dispose()
                    }
                    if ($manifest.version -cne '0.8.2') {
                        throw 'Wrong extension version'
                    }

                    $extensionSourceDirectory = Join-Path (Split-Path -Parent $root) 'plugin-source/browser-extension'
                    foreach ($source in @('background.js', 'content.js', 'sidepanel.js', 'sidepanel.html')) {
                        $sourceEntry = $archive.GetEntry($source)
                        if ($null -eq $sourceEntry) {
                            throw "File not found in archive: $source"
                        }
                        $sourceStream = $sourceEntry.Open()
                        $sourceMemory = [System.IO.MemoryStream]::new()
                        try {
                            $sourceStream.CopyTo($sourceMemory)
                            $archiveSourceData = $sourceMemory.ToArray()
                        }
                        finally {
                            $sourceStream.Dispose()
                            $sourceMemory.Dispose()
                        }

                        $sourcePath = Join-Path $extensionSourceDirectory $source
                        $sourceData = [System.IO.File]::ReadAllBytes($sourcePath)
                        if (-not (Test-ByteArraysEqual -First $archiveSourceData -Second $sourceData)) {
                            throw "Extension source mismatch: $source"
                        }
                    }
                }
            }
            finally {
                $archive.Dispose()
            }
        }
        finally {
            $memoryStream.Dispose()
        }

        $results.Add([ordered]@{
            name     = $name
            sha256   = $actual
            bytes    = $data.Length
            verified = $true
        })
    }
}
finally {
    $httpClient.Dispose()
}

$resultArray = @($results.ToArray())
$reportJson = ConvertTo-Json -InputObject ([ordered]@{
    base_url  = $baseUrl
    artifacts = $resultArray
}) -Depth 100
$utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($report, $reportJson, $utf8WithoutBom)

Write-Output (ConvertTo-Json -InputObject $resultArray -Depth 100)
