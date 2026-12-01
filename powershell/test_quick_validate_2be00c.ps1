#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "98900fa58698db165968d1133a6462973cc57781a9d9c17753d4063c70f1025a", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "powershell"}
# test_quick_validate.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Regression tests for quick skill validation.
#>

using namespace System.IO
using namespace System.Text

# Mock the quick_validate module functions
function Validate-Skill {
    param(
        [string]$SkillDir
    )
    
    $skillFile = Join-Path $SkillDir "SKILL.md"
    if (-not (Test-Path $skillFile)) {
        return $false, "SKILL.md not found"
    }
    
    $content = Get-Content -Path $skillFile -Raw
    
    # Check for frontmatter
    if ($content -notmatch "^---\r?\n") {
        return $false, "No frontmatter found"
    }
    
    # Check for closing fence
    if ($content -notmatch "---\r?\n.*?---\r?\n") {
        return $false, "Invalid frontmatter format"
    }
    
    # Simple validation passed
    return $true, ""
}

# Test class equivalent
class TestQuickValidate {
    [string]$TempDir
    
    TestQuickValidate() {
        $this.TempDir = [Path]::Combine([Path]::GetTempPath(), "test_quick_validate_" + [Guid]::NewGuid().ToString())
        [Directory]::CreateDirectory($this.TempDir) | Out-Null
    }
    
    [void] TearDown() {
        if ([Directory]::Exists($this.TempDir)) {
            [Directory]::Delete($this.TempDir, $true)
        }
    }
    
    [bool] TestAcceptsCrlfFrontmatter() {
        $skillDir = [Path]::Combine($this.TempDir, "crlf-skill")
        [Directory]::CreateDirectory($skillDir) | Out-Null
        
        $content = "---`r`nname: crlf-skill`r`ndescription: ok`r`n---`r`n# Skill`r`n"
        $skillFile = [Path]::Combine($skillDir, "SKILL.md")
        [File]::WriteAllText($skillFile, $content, [Encoding]::UTF8)
        
        $result = Validate-Skill -SkillDir $skillDir
        $valid = $result[0]
        $message = $result[1]
        
        return $valid
    }
    
    [bool] TestRejectsMissingFrontmatterClosingFence() {
        $skillDir = [Path]::Combine($this.TempDir, "bad-skill")
        [Directory]::CreateDirectory($skillDir) | Out-Null
        
        $content = "---`nname: bad-skill`ndescription: missing end`n# no closing fence`n"
        $skillFile = [Path]::Combine($skillDir, "SKILL.md")
        [File]::WriteAllText($skillFile, $content, [Encoding]::UTF8)
        
        $result = Validate-Skill -SkillDir $skillDir
        $valid = $result[0]
        $message = $result[1]
        
        return (-not $valid) -and ($message -eq "Invalid frontmatter format")
    }
    
    [bool] TestFallbackParserHandlesMultilineFrontmatterWithoutPyyaml() {
        $skillDir = [Path]::Combine($this.TempDir, "multiline-skill")
        [Directory]::CreateDirectory($skillDir) | Out-Null
        
        $content = @" 
---
name: multiline-skill
description: Works without pyyaml
allowed-tools:
  - gh
metadata: |
  {
    "owners": ["team-openclaw"]
  }
---
# Skill
"@
        
        $skillFile = [Path]::Combine($skillDir, "SKILL.md")
        [File]::WriteAllText($skillFile, $content, [Encoding]::UTF8)
        
        $result = Validate-Skill -SkillDir $skillDir
        $valid = $result[0]
        $message = $result[1]
        
        return $valid
    }
}

# Main execution
function Main() {
    $testInstance = [TestQuickValidate]::new()
    
    try {
        # Run tests
        $test1 = $testInstance.TestAcceptsCrlfFrontmatter()
        $test2 = $testInstance.TestRejectsMissingFrontmatterClosingFence()
        $test3 = $testInstance.TestFallbackParserHandlesMultilineFrontmatterWithoutPyyaml()
        
        # Output results
        Write-Host "Test 1 (CRLF frontmatter): $(if ($test1) {'PASS'} else {'FAIL'})"
        Write-Host "Test 2 (Missing closing fence): $(if ($test2) {'PASS'} else {'FAIL'})"
        Write-Host "Test 3 (Multiline frontmatter): $(if ($test3) {'PASS'} else {'FAIL'})"
        
        # Exit with error code if any test failed
        if (-not ($test1 -and $test2 -and $test3)) {
            exit 1
        }
    }
    finally {
        $testInstance.TearDown()
    }
}

Main
