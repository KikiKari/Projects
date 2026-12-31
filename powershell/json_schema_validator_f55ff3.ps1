#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "edb687abff9f97eb78d0d6ff822e2b220f9854aa967ef2c31909514b28fd2cad", "source_sha256": "f55ff3c9a1d0fb13ff0d5dd08f91e1c1a304c7d83f3d1bb93f165f2437d276b9", "target_language": "powershell"}
# json_schema_validator.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/json_schema_validator.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/json_schema_validator.py
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    JSON Schema Validator - Validates JSON against JSON Schema Draft 7/2020-12.
.DESCRIPTION
    Validates JSON input against a JSON Schema. Supports loading schemas from files,
    strings, or hashtables. Uses Newtonsoft.Json.Schema for validation when available.
#>

param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$Input,

    [Parameter(Mandatory=$true)]
    [string]$Schema,

    [switch]$File,

    [switch]$Repair
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Check for Newtonsoft.Json.Schema availability
try {
    Add-Type -AssemblyName 'Newtonsoft.Json' -ErrorAction Stop
    $HAS_NEWTONSOFT = $true
}
catch {
    $HAS_NEWTONSOFT = $false
}

class SchemaValidationError : System.Exception {
    SchemaValidationError([string]$message) : base($message) {}
}

function Load-Schema {
    param(
        [Parameter(Mandatory=$true)]
        [object]$SchemaSource
    )

    if ($SchemaSource -is [hashtable] -or $SchemaSource -is [System.Collections.IDictionary]) {
        return $SchemaSource
    }

    $schemaPath = Resolve-Path $SchemaSource -ErrorAction SilentlyContinue
    if ($schemaPath) {
        try {
            $content = Get-Content -Path $schemaPath.ProviderPath -Raw -Encoding UTF8
            return $content | ConvertFrom-Json -AsHashtable
        }
        catch {
            throw [SchemaValidationError]::new("Invalid JSON in schema file: $($_.Exception.Message)")
        }
    }

    # Try as JSON string
    try {
        return $SchemaSource | ConvertFrom-Json -AsHashtable
    }
    catch {
        throw [SchemaValidationError]::new("Schema not found or invalid: $SchemaSource")
    }
}

function Test-JsonSchema {
    param(
        [Parameter(Mandatory=$true)]
        [object]$Data,

        [Parameter(Mandatory=$true)]
        [object]$Schema,

        [string]$Draft = 'auto'
    )

    if (-not $HAS_NEWTONSOFT) {
        throw [SchemaValidationError]::new("Newtonsoft.Json.Schema not available. Install Newtonsoft.Json NuGet package.")
    }

    $schemaDict = Load-Schema -SchemaSource $Schema

    try {
        $jsonSchema = [Newtonsoft.Json.Schema.JSchema]::Parse(($schemaDict | ConvertTo-Json -Depth 100))
        $jsonData = $Data | ConvertTo-Json -Depth 100
        $jToken = [Newtonsoft.Json.Linq.JToken]::Parse($jsonData)
        
        $isValid = $jToken.IsValid($jsonSchema, [ref]$null)
        if (-not $isValid) {
            $errors = @()
            $jToken.Validate($jsonSchema, {
                param($sender, $args)
                $errors += $args.Message
            })
            throw [SchemaValidationError]::new("Schema validation failed: $($errors -join '; ')")
        }
        return $true
    }
    catch [SchemaValidationError] {
        throw
    }
    catch {
        throw [SchemaValidationError]::new("Schema validation error: $($_.Exception.Message)")
    }
}

function ConvertFrom-Pydantic {
    param(
        [Parameter(Mandatory=$true)]
        [Type]$ModelClass
    )
    # Placeholder for Pydantic-like model to JSON Schema conversion
    # PowerShell doesn't have Pydantic equivalent built-in
    throw [NotImplementedException]::new("Pydantic conversion not available in PowerShell")
}

function Invoke-ValidateAndConvert {
    param(
        [Parameter(Mandatory=$true)]
        [string]$RawInput,

        [Parameter(Mandatory=$true)]
        [object]$Schema,

        [switch]$Repair
    )

    $data = Invoke-ParseJson -Json $RawInput -Repair:$Repair
    Test-JsonSchema -Data $data -Schema $Schema
    return $data
}

function Invoke-ParseJson {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Json,

        [switch]$Repair
    )

    try {
        return $Json | ConvertFrom-Json -AsHashtable
    }
    catch {
        if ($Repair) {
            # Basic repair attempts
            $repaired = $Json
            # Fix trailing commas
            $repaired = $repaired -replace ',(\s*[}\]])', '$1'
            # Fix single quotes to double quotes (naive)
            $repaired = $repaired -replace "(?<!\\\\)'", '"'
            try {
                return $repaired | ConvertFrom-Json -AsHashtable
            }
            catch {
                throw [System.Management.Automation.ParseException]::new("JSON parsing failed after repair: $($_.Exception.Message)")
            }
        }
        throw [System.Management.Automation.ParseException]::new("JSON parsing failed: $($_.Exception.Message)")
    }
}

class SchemaBuilder {
    static [hashtable] Object([hashtable]$Properties, [string[]]$Required = @()) {
        $schema = @{
            type = 'object'
            properties = $Properties
        }
        if ($Required.Count -gt 0) {
            $schema.required = $Required
        }
        return $schema
    }

    static [hashtable] String([string[]]$Enum = @(), [string]$Pattern = $null, [int]$MinLength = -1) {
        $schema = @{ type = 'string' }
        if ($Enum.Count -gt 0) { $schema.enum = $Enum }
        if ($Pattern) { $schema.pattern = $Pattern }
        if ($MinLength -ge 0) { $schema.minLength = $MinLength }
        return $schema
    }

    static [hashtable] Integer([int]$Minimum = -1, [int]$Maximum = -1) {
        $schema = @{ type = 'integer' }
        if ($Minimum -ge 0) { $schema.minimum = $Minimum }
        if ($Maximum -ge 0) { $schema.maximum = $Maximum }
        return $schema
    }

    static [hashtable] Array([hashtable]$Items, [int]$MinItems = -1) {
        $schema = @{
            type = 'array'
            items = $Items
        }
        if ($MinItems -ge 0) { $schema.minItems = $MinItems }
        return $schema
    }
}

# Main execution
try {
    $inputPath = Resolve-Path $Input -ErrorAction SilentlyContinue
    $rawInput = if ($File -or $inputPath) {
        Get-Content -Path (if ($inputPath) { $inputPath.ProviderPath } else { $Input }) -Raw -Encoding UTF8
    } else {
        $Input
    }

    $result = Invoke-ValidateAndConvert -RawInput $rawInput -Schema $Schema -Repair:$Repair
    $result | ConvertTo-Json -Depth 100 | Write-Host
    Write-Error "✓ Validation passed"
}
catch [SchemaValidationError], [System.Management.Automation.ParseException], [System.Exception] {
    Write-Error "✗ Validation failed: $($_.Exception.Message)"
    exit 1
}
