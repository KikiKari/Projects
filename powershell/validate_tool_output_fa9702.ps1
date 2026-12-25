#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "dc3ebd1531fbaab1ac71a2d0d17df95da42c1600613b7b9a47cc362aa2c1ecbe", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "powershell"}
# validate_tool_output.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Validiert Tool-Outputs gegen ein JSON-Schema.
    Für OpenClaw Tool-Call-Validierung.

.DESCRIPTION
    Diese Funktion validiert JSON-Daten gegen ein bereitgestelltes JSON-Schema.
    Sie unterstützt dynamische Modelle, Reparatur von Fehlern und strikte Validierung.
#>

param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$JsonInput,

    [Parameter(Mandatory=$true)]
    [Alias("s")]
    [string]$Schema,

    [Alias("f")]
    [switch]$File,

    [Alias("r")]
    [switch]$Repair = $true,

    [Alias("strict")]
    [switch]$Strict
)

# Hilfsfunktion: JSON-Schema in dynamisches PowerShell-Objekt umwandeln
function New-DynamicModel {
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$Schema
    )

    # Erstelle eine temporäre Klasse mit dynamischen Properties
    $properties = @{}
    $requiredFields = @($Schema.required ?? @())

    foreach ($field in $Schema.properties.GetEnumerator()) {
        $fieldName = $field.Key
        $fieldInfo = $field.Value
        $jsonType = $fieldInfo.type ?? "string"
        
        # Bestimme den Typ
        $type = switch ($jsonType) {
            "integer" { [int] }
            "number"  { [double] }
            "boolean" { [bool] }
            "array"   { [System.Collections.IList] }
            "object"  { [hashtable] }
            default   { [string] }
        }

        # Prüfe auf Optionalität
        $isOptional = -not ($requiredFields -contains $fieldName)
        if ($isOptional) {
            $type = [Nullable[object]]
        }

        # Standardwert
        $defaultValue = if ($fieldInfo.default -ne $null) { $fieldInfo.default } else { $null }

        # Erstelle Property-Definition
        $propDef = @{
            Name = $fieldName
            Type = $type
            Default = $defaultValue
            Description = $fieldInfo.description ?? ""
        }
        $properties[$fieldName] = $propDef
    }

    return $properties
}

# Hilfsfunktion: JSON-Validierung und Reparatur
function Test-JsonSchema {
    param(
        [Parameter(Mandatory=$true)]
        [string]$JsonString,

        [Parameter(Mandatory=$true)]
        [hashtable]$Schema,

        [Parameter(Mandatory=$true)]
        [hashtable]$DynamicModel,

        [switch]$Repair,

        [switch]$Strict
    )

    try {
        $data = $JsonString | ConvertFrom-Json -AsHashtable
    } catch {
        throw "Invalid JSON input: $_"
    }

    # Validierung
    $errors = @()

    foreach ($prop in $DynamicModel.GetEnumerator()) {
        $name = $prop.Key
        $propDef = $prop.Value
        $expectedType = $propDef.Type
        $isOptional = $expectedType -is [Nullable[object]]
        $actualType = $expectedType -is [Nullable[object]] ? $expectedType.GetGenericArguments()[0] : $expectedType

        # Prüfen, ob das Feld existiert
        if (-not $data.ContainsKey($name)) {
            if (-not $isOptional) {
                $errors += "Missing required field: $name"
            }
            continue
        }

        $value = $data[$name]

        # Typüberprüfung
        if ($value -ne $null) {
            $isValidType = $false
            switch ($actualType.Name) {
                "Int32" {
                    $isValidType = $value -is [int] -or ($value -is [string] -and [int]::TryParse($value, [ref]0))
                }
                "Double" {
                    $isValidType = $value -is [double] -or $value -is [float] -or $value -is [int] -or ($value -is [string] -and [double]::TryParse($value, [ref]0))
                }
                "Boolean" {
                    $isValidType = $value -is [bool] -or ($value -is [string] -and @("true","false","0","1") -contains $value.ToLower())
                }
                "String" {
                    $isValidType = $value -is [string]
                }
                "IList" {
                    $isValidType = $value -is [System.Collections.IList] -or $value -is [array]
                }
                "Hashtable" {
                    $isValidType = $value -is [hashtable]
                }
                default {
                    $isValidType = $value -is $actualType
                }
            }

            if (-not $isValidType) {
                $errors += "Field '$name' has invalid type. Expected: $($actualType.Name), Got: $($value.GetType().Name)"
            }
        }
    }

    # Prüfen auf zusätzliche Felder im strikten Modus
    if ($Strict) {
        foreach ($key in $data.Keys) {
            if (-not $DynamicModel.ContainsKey($key)) {
                $errors += "Unexpected field: $key"
            }
        }
    }

    if ($errors.Count -gt 0) {
        throw [System.Exception]::new("Validation errors: `n$($errors -join "`n")")
    }

    # Optional: Reparatur (einfache Umwandlung)
    if ($Repair) {
        foreach ($prop in $DynamicModel.GetEnumerator()) {
            $name = $prop.Key
            if (-not $data.ContainsKey($name)) { continue }

            $propDef = $prop.Value
            $expectedType = $propDef.Type
            $actualType = $expectedType -is [Nullable[object]] ? $expectedType.GetGenericArguments()[0] : $expectedType

            $value = $data[$name]
            if ($value -eq $null) { continue }

            # Versuche Typumwandlung
            try {
                switch ($actualType.Name) {
                    "Int32" {
                        if ($value -is [string]) {
                            $data[$name] = [int]$value
                        }
                    }
                    "Double" {
                        if ($value -is [string]) {
                            $data[$name] = [double]$value
                        }
                    }
                    "Boolean" {
                        if ($value -is [string]) {
                            $data[$name] = [bool]::Parse($value)
                        }
                    }
                }
            } catch {
                # Ignoriere Reparaturfehler
            }
        }
    }

    return $data
}

# Hauptlogik
try {
    # Lade Schema
    if (-not (Test-Path $Schema)) {
        Write-Error "Schema file not found: $Schema"
        exit 1
    }
    $schemaContent = Get-Content -Raw -Path $Schema
    try {
        $schema = $schemaContent | ConvertFrom-Json -AsHashtable
    } catch {
        Write-Error "Error parsing schema JSON: $_"
        exit 1
    }

    # Lade Input
    if ($File) {
        if (-not (Test-Path $JsonInput)) {
            Write-Error "Input file not found: $JsonInput"
            exit 1
        }
        $rawInput = Get-Content -Raw -Path $JsonInput
    } else {
        $rawInput = $JsonInput
    }

    # Erstelle dynamisches Modell
    $dynamicModel = New-DynamicModel -Schema $schema

    # Validiere
    try {
        $result = Test-JsonSchema -JsonString $rawInput -Schema $schema -DynamicModel $dynamicModel -Repair:$Repair -Strict:$Strict
        $result | ConvertTo-Json -Depth 100 -Compress:$false
    } catch {
        Write-Error "Validation error: $_"
        exit 1
    }
} catch {
    Write-Error "Error: $_"
    exit 1
}
