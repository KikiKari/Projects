#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "8c538d8e3ed62f6cd4f69f8a37ba141042b05d517dc2311a2582ec7964aac7c9", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "powershell"}
# package_skill.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Skill Packager - Creates a distributable .skill file of a skill folder

.DESCRIPTION
    Packages a skill folder into a .skill file (ZIP format).

.PARAMETER SkillPath
    Path to the skill folder to package.

.PARAMETER OutputDirectory
    Optional output directory for the .skill file (defaults to current directory).

.EXAMPLE
    .\utils\package_skill.ps1 skills\public\my-skill

.EXAMPLE
    .\utils\package_skill.ps1 skills\public\my-skill ./dist

.NOTES
    Requires PowerShell 7+.
#>

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$SkillPath,

    [Parameter(Position = 1)]
    [string]$OutputDirectory = $null
)

# Import quick_validate module if available
$quickValidateModule = Get-Module -Name quick_validate -ListAvailable | Select-Object -First 1
if ($quickValidateModule) {
    Import-Module $quickValidateModule
} else {
    Write-Error "[ERROR] Module 'quick_validate' not found. Please install it first."
    exit 1
}

function Test-IsWithin {
    param(
        [System.IO.FileInfo]$Path,
        [System.IO.DirectoryInfo]$Root
    )
    try {
        $null = $Path.FullName.Substring($Root.FullName.Length)
        return $true
    } catch {
        return $false
    }
}

function Package-Skill {
    param(
        [Parameter(Mandatory = $true)]
        [string]$SkillPath,

        [string]$OutputDirectory = $null
    )

    # Resolve paths
    $skillPathInfo = [System.IO.DirectoryInfo]::new($SkillPath).FullName
    $skillPathInfo = [System.IO.DirectoryInfo]::new($skillPathInfo)

    # Validate skill folder exists
    if (-not $skillPathInfo.Exists) {
        Write-Error "[ERROR] Skill folder not found: $SkillPath"
        return $null
    }

    # Validate SKILL.md exists
    $skillMdPath = Join-Path $skillPathInfo.FullName "SKILL.md"
    if (-not (Test-Path $skillMdPath)) {
        Write-Error "[ERROR] SKILL.md not found in $SkillPath"
        return $null
    }

    # Run validation before packaging
    Write-Host "Validating skill..."
    $validationResult = Validate-Skill -SkillPath $skillPathInfo.FullName
    if (-not $validationResult.Valid) {
        Write-Error "[ERROR] Validation failed: $($validationResult.Message)"
        Write-Host "   Please fix the validation errors before packaging." -ForegroundColor Yellow
        return $null
    }
    Write-Host "[OK] $($validationResult.Message)`n" -ForegroundColor Green

    # Determine output location
    $skillName = $skillPathInfo.Name
    if ($OutputDirectory) {
        $outputPathInfo = [System.IO.DirectoryInfo]::new($OutputDirectory).FullName
        if (-not (Test-Path $outputPathInfo)) {
            New-Item -ItemType Directory -Path $outputPathInfo | Out-Null
        }
    } else {
        $outputPathInfo = [System.IO.DirectoryInfo]::new($PWD.Path).FullName
    }

    $skillFilename = Join-Path $outputPathInfo "$skillName.skill"

    $excludedDirs = @(".git", ".svn", ".hg", "__pycache__", "node_modules")

    # Create the .skill file (zip format)
    try {
        # Remove existing .skill file if present
        if (Test-Path $skillFilename) {
            Remove-Item $skillFilename -Force
        }

        # Create ZIP archive
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zipArchive = [System.IO.Compression.ZipFile]::Open($skillFilename, "Create")

        # Walk through the skill directory
        Get-ChildItem -Path $skillPathInfo.FullName -Recurse -File | ForEach-Object {
            $fileInfo = $_

            # Security: never follow or package symlinks.
            if ($fileInfo.LinkTarget) {
                Write-Warning "[WARN] Skipping symlink: $($fileInfo.FullName)"
                return
            }

            $relPath = $fileInfo.FullName.Substring($skillPathInfo.FullName.Length + 1)
            $relParts = $relPath -split [System.IO.Path]::DirectorySeparatorChar

            # Skip excluded directories
            if ($excludedDirs -contains ($relParts | Select-Object -First 1)) {
                return
            }

            # Check for path traversal
            $resolvedFile = [System.IO.FileInfo]::new($fileInfo.FullName).FullName
            if (-not (Test-IsWithin -Path $resolvedFile -Root $skillPathInfo.FullName)) {
                Write-Error "[ERROR] File escapes skill root: $($fileInfo.FullName)"
                $zipArchive.Dispose()
                return $null
            }

            # Avoid writing archive into itself.
            if ($resolvedFile -eq $skillFilename) {
                Write-Warning "[WARN] Skipping output archive: $($fileInfo.FullName)"
                return
            }

            # Calculate the relative path within the zip.
            $arcname = "$skillName/$relPath"
            $zipArchive.CreateEntryFromFile($fileInfo.FullName, $arcname, "Optimal")
            Write-Host "  Added: $arcname"
        }

        $zipArchive.Dispose()

        Write-Host "`n[OK] Successfully packaged skill to: $skillFilename" -ForegroundColor Green
        return $skillFilename

    } catch {
        Write-Error "[ERROR] Error creating .skill file: $_"
        return $null
    }
}

# Main logic
if ($SkillPath -eq $null -or $SkillPath -eq "") {
    Write-Host "Usage: .\utils\package_skill.ps1 <path/to/skill-folder> [output-directory]"
    Write-Host "`nExample:"
    Write-Host "  .\utils\package_skill.ps1 skills\public\my-skill"
    Write-Host "  .\utils\package_skill.ps1 skills\public\my-skill ./dist"
    exit 1
}

Write-Host "Packaging skill: $SkillPath"
if ($OutputDirectory) {
    Write-Host "   Output directory: $OutputDirectory"
}
Write-Host ""

$result = Package-Skill -SkillPath $SkillPath -OutputDirectory $OutputDirectory

if ($result) {
    exit 0
} else {
    exit 1
}
