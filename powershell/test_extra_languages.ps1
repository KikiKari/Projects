#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "53c81d9cfab10b1cab93523af9e89b5bc9f9d7f816cab514244ad1d05709f70f", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "powershell"}
# test_extra_languages.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Regression checks for the six added languages in the manager runtime.
#>

# Import the manager module (assuming it's available as a PowerShell script or module)
# For this example, we'll assume ABSTRACTIONS_MANAGER.psm1 exists and contains the required functions
Import-Module -Name ABSTRACTIONS_MANAGER -Force

# Define test cases
$CASES = @{
    'java'   = @(
        "class A {`n int x;`n void f() {`n x = 1;`n }`n}",
        "class A {`n int x;`n void f( {`n x = 1;`n }`n}"
    )
    'c'      = @(
        "int main(void) {`n int x = 1;`n x++;`n return x;`n}",
        "int main(void) {`n int x = ;`n x++;`n return x;`n}"
    )
    'cpp'    = @(
        "int main() {`n int x = 1;`n x++;`n return x;`n}",
        "int main() {`n int x = ;`n x++;`n return x;`n}"
    )
    'php'    = @(
        "<?php`n`$x = 1;`n`$x++;`necho `$x;`n?>",
        "<?php`n`$x = ;`n`$x++;`necho `$x;`n?>"
    )
    'fsharp' = @(
        "let x = 1`nlet y = 2`nlet z = x + y`nprintfn `"%d`" z`nlet t = z + 1",
        "let x =`nlet y = 2`nlet z = x + y`nprintfn `"%d`" z`nlet t = z + 1"
    )
    'css'    = @(
        "a {`n color: red;`n background: white;`n margin: 1px;`n padding: 2px;`n}",
        "a {`n color: red;`n background: white;`n margin: 1px;`n padding: 2px;`n}"
    )
}

function Test-ValidAndInvalidParserResults {
    foreach ($lang in $CASES.Keys) {
        $valid = $CASES[$lang][0]
        $invalid = $CASES[$lang][1]
        
        # Test valid case
        $resultValid = erzeugnis_pruefen $valid $lang
        if (-not $resultValid[0]) {
            Write-Error "Failed validation for valid $lang code"
            return $false
        }
        
        # Test invalid case
        $resultInvalid = erzeugnis_pruefen $invalid $lang
        if ($resultInvalid[0]) {
            Write-Error "Passed validation for invalid $lang code"
            return $false
        }
    }
    return $true
}

function Test-CsTargetRequiresHtmlWithStyle {
    $htmlWithStyle = "<style>a {color:red}</style>"
    $htmlWithoutStyle = "<div>without style</div>"
    
    $targetsForHtmlWithStyle = zielsprachen_fuer 'html' $htmlWithStyle
    if ($targetsForHtmlWithStyle -notcontains 'css') {
        Write-Error "CSS should be in target languages for HTML with style"
        return $false
    }
    
    $targetsForHtmlWithoutStyle = zielsprachen_fuer 'html' $htmlWithoutStyle
    if ($targetsForHtmlWithoutStyle -contains 'css') {
        Write-Error "CSS should not be in target languages for HTML without style"
        return $false
    }
    
    $targetsForPython = zielsprachen_fuer 'python' 'print(1)'
    if ($targetsForPython -contains 'css') {
        Write-Error "CSS should not be in target languages for Python"
        return $false
    }
    
    return $true
}

function Test-MissingValidatorIsNotAccepted {
    try {
        # Mock subprocess.run to throw an exception
        Mock -CommandName Start-Process -MockWith {
            throw "validator unavailable"
        }
        
        $result = erzeugnis_pruefen $CASES['java'][0] 'java'
        if ($result[0]) {
            Write-Error "Should fail when validator is unavailable"
            return $false
        }
    } catch {
        # Restore original behavior
        Unmock -CommandName Start-Process
        if ($_ -match "validator unavailable") {
            return $true
        } else {
            Write-Error "Unexpected error: $_"
            return $false
        }
    }
    
    # Restore original behavior
    Unmock -CommandName Start-Process
    return $true
}

# Run tests
Write-Host "Running Extra Language Tests..." -ForegroundColor Green

$test1Result = Test-ValidAndInvalidParserResults
if ($test1Result) {
    Write-Host "✓ Valid and Invalid Parser Results Test Passed" -ForegroundColor Green
} else {
    Write-Host "✗ Valid and Invalid Parser Results Test Failed" -ForegroundColor Red
}

$test2Result = Test-CsTargetRequiresHtmlWithStyle
if ($test2Result) {
    Write-Host "✓ CSS Target Requires HTML With Style Test Passed" -ForegroundColor Green
} else {
    Write-Host "✗ CSS Target Requires HTML With Style Test Failed" -ForegroundColor Red
}

$test3Result = Test-MissingValidatorIsNotAccepted
if ($test3Result) {
    Write-Host "✓ Missing Validator Is Not Accepted Test Passed" -ForegroundColor Green
} else {
    Write-Host "✗ Missing Validator Is Not Accepted Test Failed" -ForegroundColor Red
}

# Final result
if ($test1Result -and $test2Result -and $test3Result) {
    Write-Host "`nAll tests passed!" -ForegroundColor Green
    exit 0
} else {
    Write-Host "`nSome tests failed!" -ForegroundColor Red
    exit 1
}
