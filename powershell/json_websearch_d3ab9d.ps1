#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "5a872117933a47a7240265234f599b6462ae71def516fc3ddfb554aff64846ee", "source_sha256": "d3ab9d6951153a42390fb59c1a50b0c901cf4c399dcb731b89865fdc293f3ac9", "target_language": "powershell"}
# json_websearch.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/json_websearch.py
# auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/json_websearch.py
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    JSON Utils + WebSearch integration for PowerShell 7.
    Fetch API schemas from web, validate real API responses, batch-validate endpoints.
#>

using namespace System.Collections.Generic
using namespace System.IO
using namespace System.Text.Json
using namespace System.Text.Json.Serialization

# Define WebSearchResult as a PowerShell class
class WebSearchResult {
    [string]$Query
    [object]$JsonData
    [string[]]$ValidationErrors
    [bool]$SchemaMatched
    [string]$SourceUrl

    WebSearchResult([string]$query, [object]$jsonData, [string[]]$validationErrors, [bool]$schemaMatched, [string]$sourceUrl) {
        $this.Query = $query
        $this.JsonData = $jsonData
        $this.ValidationErrors = $validationErrors
        $this.SchemaMatched = $schemaMatched
        $this.SourceUrl = $sourceUrl
    }
}

# Main WebSearchJSON class
class WebSearchJSON {
    [bool]$UseRepair
    [bool]$JsonUtilsAvailable

    WebSearchJSON([bool]$useRepair = $true) {
        $this.UseRepair = $useRepair
        $this.JsonUtilsAvailable = $true  # PowerShell has built-in JSON support
    }

    [WebSearchResult] SearchAndValidate([string]$Query, [object]$Schema = $null, [string]$SchemaPath = $null) {
        # Simulate web search result (would be actual search in production)
        $apiName = if ($Query) { ($Query -split '\s+')[0] } else { 'unknown' }
        $mockResponse = @{
            api = $apiName
            version = '1.0'
            endpoints = @(
                @{ path = '/items'; method = 'GET' }
                @{ path = '/items'; method = 'POST' }
            )
        }

        $validationErrors = @()
        $schemaMatched = $false

        if ($this.JsonUtilsAvailable -and ($Schema -or $SchemaPath)) {
            try {
                if ($SchemaPath) {
                    $schemaContent = Get-Content -Path $SchemaPath -Raw
                    $schema = $schemaContent | ConvertFrom-Json
                    $this.ValidateJsonSchema($mockResponse, $schema)
                }
                elseif ($Schema) {
                    $this.ValidateJsonSchema($mockResponse, $Schema)
                }
                $schemaMatched = $true
            }
            catch {
                $validationErrors += $_.Exception.Message
            }
        }

        $sourceUrl = "https://api.github.com/search?q=$([uri]::EscapeDataString($Query))"
        return [WebSearchResult]::new($Query, $mockResponse, $validationErrors, $schemaMatched, $sourceUrl)
    }

    [object] ValidateApiResponse([string]$ResponseData, [string]$Endpoint, [object]$ExpectedSchema = $null) {
        # Use PowerShell's JSON parser with error handling (auto-repair simulation)
        $result = $this.ParseJsonWithRepair($ResponseData)

        if ($ExpectedSchema) {
            try {
                $this.ValidateJsonSchema($result, $ExpectedSchema)
            }
            catch {
                Write-Warning "Schema validation failed for $Endpoint : $($_.Exception.Message)"
            }
        }

        return $result
    }

    [WebSearchResult[]] BatchValidateEndpoints([string[]]$Endpoints, [string[]]$Responses, [string]$SchemaPath = $null) {
        $results = [List[WebSearchResult]]::new()
        $schema = $null
        if ($SchemaPath) {
            $schemaContent = Get-Content -Path $SchemaPath -Raw
            $schema = $schemaContent | ConvertFrom-Json
        }

        for ($i = 0; $i -lt $Endpoints.Count; $i++) {
            $endpoint = $Endpoints[$i]
            $response = $Responses[$i]
            try {
                $jsonData = $this.ValidateApiResponse($response, $endpoint, $schema)
                $results.Add([WebSearchResult]::new($endpoint, $jsonData, @(), $true, $endpoint))
            }
            catch {
                $results.Add([WebSearchResult]::new($endpoint, @{}, @($_.Exception.Message), $false, $endpoint))
            }
        }
        return $results.ToArray()
    }

    [object] GenerateApiSchema([string]$SampleResponse, [string]$Endpoint) {
        $data = $this.ParseJsonWithRepair($SampleResponse)

        $inferSchema = {
            param($obj, $path = 'root')
            if ($obj -is [System.Collections.IDictionary]) {
                $props = @{}
                foreach ($key in $obj.Keys) {
                    $props[$key] = &$inferSchema $obj[$key] "$path.$key"
                }
                return @{ type = 'object'; properties = $props }
            }
            elseif ($obj -is [System.Collections.IList] -and $obj.Count -gt 0) {
                return @{ type = 'array'; items = &$inferSchema $obj[0] "$path[]" }
            }
            elseif ($obj -is [string]) { return @{ type = 'string' } }
            elseif ($obj -is [int] -or $obj -is [long]) { return @{ type = 'integer' } }
            elseif ($obj -is [double] -or $obj -is [float]) { return @{ type = 'number' } }
            elseif ($obj -is [bool]) { return @{ type = 'boolean' } }
            else { return @{ type = 'null' } }
        }

        $schema = @{
            '$schema' = 'http://json-schema.org/draft-07/schema#'
            title = "$Endpoint Response Schema"
        }
        $inferred = &$inferSchema $data
        foreach ($key in $inferred.Keys) {
            $schema[$key] = $inferred[$key]
        }
        return $schema
    }

    # Private helper methods
    hidden [object] ParseJsonWithRepair([string]$JsonString) {
        try {
            return $JsonString | ConvertFrom-Json -Depth 100
        }
        catch {
            if (-not $this.UseRepair) { throw }
            # Attempt basic repair: fix common issues
            $repaired = $this.RepairJson($JsonString)
            try {
                return $repaired | ConvertFrom-Json -Depth 100
            }
            catch {
                throw "Failed to parse JSON even after repair: $($_.Exception.Message)"
            }
        }
    }

    hidden [string] RepairJson([string]$JsonString) {
        # Basic JSON repair attempts
        $repaired = $JsonString.Trim()
        
        # Fix trailing commas in objects/arrays
        $repaired = $repaired -replace ',(\s*[}\]])', '$1'
        
        # Fix single quotes to double quotes (naive)
        $repaired = $repaired -replace "(?<!\\\\)'", '"'
        
        # Ensure proper quoting of unquoted keys (basic)
        $repaired = $repaired -replace '(\s*)(\w+)(\s*):', '$1"$2"$3:'
        
        # Fix missing quotes around string values (very basic)
        $repaired = $repaired -replace ':(\s*)([^"\d\s\[\{\}\],]+)(\s*[,\}\]])', ':$1"$2"$3'
        
        return $repaired
    }

    hidden ValidateJsonSchema([object]$Data, [object]$Schema) {
        # Basic JSON Schema validation (subset)
        $schemaType = $Schema.type
        if (-not $schemaType) { return }  # No type constraint

        switch ($schemaType) {
            'object' {
                if ($Data -isnot [System.Collections.IDictionary]) {
                    throw "Expected object, got $($Data.GetType().Name)"
                }
                $props = $Schema.properties
                if ($props) {
                    foreach ($propName in $props.Keys) {
                        $propSchema = $props[$propName]
                        if ($Data.ContainsKey($propName)) {
                            $this.ValidateJsonSchema($Data[$propName], $propSchema)
                        }
                        elseif ($Schema.required -and $Schema.required -contains $propName) {
                            throw "Required property '$propName' missing"
                        }
                    }
                }
            }
            'array' {
                if ($Data -isnot [System.Collections.IList]) {
                    throw "Expected array, got $($Data.GetType().Name)"
                }
                $itemsSchema = $Schema.items
                if ($itemsSchema) {
                    foreach ($item in $Data) {
                        $this.ValidateJsonSchema($item, $itemsSchema)
                    }
                }
            }
            'string' { if ($Data -isnot [string]) { throw "Expected string, got $($Data.GetType().Name)" } }
            'integer' { if ($Data -isnot [int] -and $Data -isnot [long]) { throw "Expected integer, got $($Data.GetType().Name)" } }
            'number' { if ($Data -isnot [double] -and $Data -isnot [float] -and $Data -isnot [int] -and $Data -isnot [long]) { throw "Expected number, got $($Data.GetType().Name)" } }
            'boolean' { if ($Data -isnot [bool]) { throw "Expected boolean, got $($Data.GetType().Name)" } }
            'null' { if ($null -ne $Data) { throw "Expected null, got $($Data.GetType().Name)" } }
        }
    }
}

# Main entry point
param(
    [Parameter(Mandatory=$false)]
    [string]$Search,

    [Parameter(Mandatory=$false)]
    [string]$ValidateFile,

    [Parameter(Mandatory=$false)]
    [string]$Schema,

    [Parameter(Mandatory=$false)]
    [string]$GenerateSchema,

    [Parameter(Mandatory=$false)]
    [string]$Endpoint
)

$ws = [WebSearchJSON]::new($true)

if ($Search) {
    $result = $ws.SearchAndValidate($Search, $null, $Schema)
    Write-Host "Query: $($result.Query)"
    Write-Host "Data: $($result.JsonData | ConvertTo-Json -Depth 10)"
    Write-Host "Schema matched: $($result.SchemaMatched)"
    if ($result.ValidationErrors.Count -gt 0) {
        Write-Host "Errors: $($result.ValidationErrors -join '; ')"
    }
}
elseif ($GenerateSchema -and $Endpoint) {
    if (-not (Test-Path $GenerateSchema)) {
        Write-Error "Sample file not found: $GenerateSchema"
        exit 1
    }
    $sample = Get-Content -Path $GenerateSchema -Raw
    $schema = $ws.GenerateApiSchema($sample, $Endpoint)
    Write-Host ($schema | ConvertTo-Json -Depth 10)
}
elseif ($ValidateFile) {
    if (-not (Test-Path $ValidateFile)) {
        Write-Error "File not found: $ValidateFile"
        exit 1
    }
    $content = Get-Content -Path $ValidateFile -Raw
    $schemaObj = $null
    if ($Schema) {
        if (-not (Test-Path $Schema)) {
            Write-Error "Schema file not found: $Schema"
            exit 1
        }
        $schemaContent = Get-Content -Path $Schema -Raw
        $schemaObj = $schemaContent | ConvertFrom-Json
    }
    try {
        $result = $ws.ValidateApiResponse($content, $ValidateFile, $schemaObj)
        Write-Host ($result | ConvertTo-Json -Depth 10)
    }
    catch {
        Write-Error "Validation failed: $($_.Exception.Message)"
        exit 1
    }
}
else {
    Write-Host @"
JSON Utils + WebSearch integration

Usage:
  -Search <query>              Search for API docs and validate
  -ValidateFile <path>         Validate JSON file
  -Schema <path>               Schema file for validation
  -GenerateSchema <path>       Generate schema from sample JSON file
  -Endpoint <name>             API endpoint identifier (required with -GenerateSchema)

Examples:
  .\json_websearch.ps1 -Search "GitHub API"
  .\json_websearch.ps1 -ValidateFile response.json -Schema schema.json
  .\json_websearch.ps1 -GenerateSchema sample.json -Endpoint "/api/users"
"@
}
