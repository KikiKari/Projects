#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "928ca644224d94f305bea8f9272ba6fa26a70430d21f41c7499a52d76513f9fe", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "powershell"}
# test_package_skill.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#requires -Version 7.0
#requires -Modules Pester

BeforeAll {
    $script:packageSkillPath = Join-Path $PSScriptRoot 'package_skill.ps1'
    if (-not (Test-Path -LiteralPath $script:packageSkillPath -PathType Leaf)) {
        throw "Could not find package_skill.ps1 next to this test file."
    }

    $script:hadOriginalValidateSkill = Test-Path Function:\validate_skill
    if ($script:hadOriginalValidateSkill) {
        $script:originalValidateSkill = (Get-Item Function:\validate_skill).ScriptBlock
    }

    function validate_skill {
        param([string] $Path)
        return @($true, 'Skill is valid!')
    }

    . $script:packageSkillPath
}

AfterAll {
    if ($script:hadOriginalValidateSkill) {
        Set-Item -Path Function:\validate_skill -Value $script:originalValidateSkill
    }
    else {
        Remove-Item Function:\validate_skill -ErrorAction SilentlyContinue
    }
}

BeforeEach {
    $script:tempDir = Join-Path ([IO.Path]::GetTempPath()) ("test_skill_" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $script:tempDir | Out-Null
}

AfterEach {
    if ($script:tempDir -and (Test-Path -LiteralPath $script:tempDir)) {
        Remove-Item -LiteralPath $script:tempDir -Recurse -Force
    }
}

function New-TestSkill {
    param([string] $Name = 'test-skill')

    $skillDir = Join-Path $script:tempDir $Name
    New-Item -ItemType Directory -Path $skillDir -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $skillDir 'SKILL.md') -Value "---`nname: test-skill`ndescription: test`n---`n" -NoNewline
    Set-Content -LiteralPath (Join-Path $skillDir 'script.py') -Value "print('ok')`n" -NoNewline
    return $skillDir
}

function Get-SkillArchiveNames {
    param([string] $ArchivePath)

    Add-Type -AssemblyName System.IO.Compression
    $archive = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        return @($archive.Entries | ForEach-Object { $_.FullName })
    }
    finally {
        $archive.Dispose()
    }
}

Describe 'Package skill security regression tests' {
    It 'packages normal files' {
        $skillDir = New-TestSkill -Name 'normal-skill'
        $outDir = Join-Path $script:tempDir 'out'
        New-Item -ItemType Directory -Path $outDir | Out-Null

        $result = package_skill $skillDir $outDir

        $result | Should -Not -Be $null
        $skillFile = Join-Path $outDir 'normal-skill.skill'
        Test-Path -LiteralPath $skillFile -PathType Leaf | Should -BeTrue
        $names = Get-SkillArchiveNames $skillFile
        $names | Should -Contain 'normal-skill/SKILL.md'
        $names | Should -Contain 'normal-skill/script.py'
    }

    It 'skips a symlink to an external file' {
        $skillDir = New-TestSkill -Name 'symlink-file-skill'
        $outside = Join-Path $script:tempDir 'outside-secret.txt'
        Set-Content -LiteralPath $outside -Value "super-secret`n" -NoNewline
        $link = Join-Path $skillDir 'loot.txt'
        $outDir = Join-Path $script:tempDir 'out'
        New-Item -ItemType Directory -Path $outDir | Out-Null

        try {
            New-Item -ItemType SymbolicLink -Path $link -Target $outside -ErrorAction Stop | Out-Null
        }
        catch {
            Set-ItResult -Skipped -Because 'symlink unsupported on this platform'
            return
        }

        $result = package_skill $skillDir $outDir

        $result | Should -Not -Be $null
        $skillFile = Join-Path $outDir 'symlink-file-skill.skill'
        Test-Path -LiteralPath $skillFile -PathType Leaf | Should -BeTrue
        $names = Get-SkillArchiveNames $skillFile
        $names | Should -Contain 'symlink-file-skill/SKILL.md'
        $names | Should -Contain 'symlink-file-skill/script.py'
        $names | Should -Not -Contain 'symlink-file-skill/loot.txt'
    }

    It 'skips a symlink directory' {
        $skillDir = New-TestSkill -Name 'symlink-dir-skill'
        $outsideDir = Join-Path $script:tempDir 'outside'
        New-Item -ItemType Directory -Path $outsideDir | Out-Null
        Set-Content -LiteralPath (Join-Path $outsideDir 'secret.txt') -Value "secret`n" -NoNewline
        $link = Join-Path $skillDir 'docs'
        $outDir = Join-Path $script:tempDir 'out'
        New-Item -ItemType Directory -Path $outDir | Out-Null

        try {
            New-Item -ItemType SymbolicLink -Path $link -Target $outsideDir -ErrorAction Stop | Out-Null
        }
        catch {
            Set-ItResult -Skipped -Because 'symlink unsupported on this platform'
            return
        }

        $result = package_skill $skillDir $outDir

        $result | Should -Not -Be $null
        $skillFile = Join-Path $outDir 'symlink-dir-skill.skill'
        $names = Get-SkillArchiveNames $skillFile
        $names | Should -Contain 'symlink-dir-skill/SKILL.md'
        $names | Should -Contain 'symlink-dir-skill/script.py'
        $names | Should -Not -Contain 'symlink-dir-skill/docs/secret.txt'
    }

    It 'rejects a resolved path outside the skill root' {
        $skillDir = New-TestSkill -Name 'escape-skill'
        $outDir = Join-Path $script:tempDir 'out'
        New-Item -ItemType Directory -Path $outDir | Out-Null

        $script:originalWithin = (Get-Item Function:\_is_within).ScriptBlock
        Mock _is_within {
            param($path_obj, $root)

            if ([IO.Path]::GetFileName([string]$path_obj) -eq 'script.py') {
                return $false
            }
            return (& $script:originalWithin $path_obj $root)
        }

        $result = package_skill $skillDir $outDir

        $result | Should -Be $null
    }

    It 'allows nested regular files' {
        $skillDir = New-TestSkill -Name 'nested-skill'
        $nested = Join-Path $skillDir 'lib/helpers'
        New-Item -ItemType Directory -Path $nested -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $nested 'util.py') -Value "def run():`n    return 1`n" -NoNewline
        $outDir = Join-Path $script:tempDir 'out'
        New-Item -ItemType Directory -Path $outDir | Out-Null

        $result = package_skill $skillDir $outDir

        $result | Should -Not -Be $null
        $skillFile = Join-Path $outDir 'nested-skill.skill'
        $names = Get-SkillArchiveNames $skillFile
        $names | Should -Contain 'nested-skill/lib/helpers/util.py'
    }

    It 'skips the output archive when the output directory is the skill directory' {
        $skillDir = New-TestSkill -Name 'self-output-skill'

        $result = package_skill $skillDir $skillDir

        $result | Should -Not -Be $null
        $skillFile = Join-Path $skillDir 'self-output-skill.skill'
        Test-Path -LiteralPath $skillFile -PathType Leaf | Should -BeTrue
        $names = Get-SkillArchiveNames $skillFile
        $names | Should -Contain 'self-output-skill/SKILL.md'
        $names | Should -Contain 'self-output-skill/script.py'
        $names | Should -Not -Contain 'self-output-skill/self-output-skill.skill'
    }
}
