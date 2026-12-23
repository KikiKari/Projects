#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "1942e13984f79ff97c5f2f9f03c4f6f016e6c780eb66ce05c733b60382e4b921", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "powershell"}
# tavily_search.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
# auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

function Get-ObjectValue {
    param(
        [AllowNull()]
        [object]$Object,

        [Parameter(Mandatory)]
        [string]$Name,

        [AllowNull()]
        [object]$Default = $null
    )

    if ($null -eq $Object) {
        return $Default
    }

    if ($Object -is [System.Collections.IDictionary]) {
        if ($Object.Contains($Name)) {
            return $Object[$Name]
        }
        return $Default
    }

    $property = $Object.PSObject.Properties[$Name]
    if ($null -ne $property) {
        return $property.Value
    }

    return $Default
}

function Search {
    <#
    Execute a Tavily search query.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Query,

        [AllowEmptyString()]
        [string]$ApiKey,

        [string]$SearchDepth = "basic",

        [string]$Topic = "general",

        [int]$MaxResults = 5,

        [bool]$IncludeAnswer = $true,

        [bool]$IncludeRawContent = $false,

        [bool]$IncludeImages = $false,

        [AllowNull()]
        [string[]]$IncludeDomains,

        [AllowNull()]
        [string[]]$ExcludeDomains
    )

    if ([string]::IsNullOrEmpty($ApiKey)) {
        return @{
            error = "Tavily API key required. Get one at https://tavily.com"
            setup_instructions = "Set TAVILY_API_KEY environment variable or pass --api-key"
        }
    }

    $searchParams = @{
        api_key = $ApiKey
        query = $Query
        search_depth = $SearchDepth
        topic = $Topic
        max_results = $MaxResults
        include_answer = $IncludeAnswer
        include_raw_content = $IncludeRawContent
        include_images = $IncludeImages
    }

    if ($IncludeDomains -and $IncludeDomains.Count -gt 0) {
        $searchParams.include_domains = @($IncludeDomains)
    }
    if ($ExcludeDomains -and $ExcludeDomains.Count -gt 0) {
        $searchParams.exclude_domains = @($ExcludeDomains)
    }

    try {
        $body = $searchParams | ConvertTo-Json -Depth 20 -Compress
        $response = Invoke-RestMethod `
            -Method Post `
            -Uri "https://api.tavily.com/search" `
            -ContentType "application/json" `
            -Body $body `
            -ErrorAction Stop

        return @{
            success = $true
            query = $Query
            answer = Get-ObjectValue -Object $response -Name "answer"
            results = @(Get-ObjectValue -Object $response -Name "results" -Default @())
            images = @(Get-ObjectValue -Object $response -Name "images" -Default @())
            response_time = Get-ObjectValue -Object $response -Name "response_time"
            usage = Get-ObjectValue -Object $response -Name "usage" -Default @{}
        }
    }
    catch {
        $message = $_.Exception.Message
        if ($_.ErrorDetails -and $_.ErrorDetails.Message) {
            try {
                $errorResponse = $_.ErrorDetails.Message | ConvertFrom-Json -ErrorAction Stop
                $apiMessage = Get-ObjectValue -Object $errorResponse -Name "detail"
                if ($null -eq $apiMessage) {
                    $apiMessage = Get-ObjectValue -Object $errorResponse -Name "error"
                }
                if ($null -ne $apiMessage) {
                    if ($apiMessage -is [string]) {
                        $message = $apiMessage
                    }
                    else {
                        $message = $apiMessage | ConvertTo-Json -Depth 10 -Compress
                    }
                }
            }
            catch {
                $message = $_.ErrorDetails.Message
            }
        }

        return @{
            error = $message
            query = $Query
        }
    }
}

function Show-Usage {
    param(
        [string]$Program = "tavily_search.ps1"
    )

    @"
usage: $Program [--api-key API_KEY] [--depth {basic,advanced}] [--topic {general,news}]
                [--max-results MAX_RESULTS] [--no-answer] [--raw-content] [--images]
                [--include-domains DOMAIN [DOMAIN ...]]
                [--exclude-domains DOMAIN [DOMAIN ...]] [--json] query

Tavily AI Search - Optimized search for LLMs

Examples:
  # Basic search
  $Program "What is quantum computing?"

  # Advanced search with more results
  $Program "Climate change solutions" --depth advanced --max-results 10

  # News-focused search
  $Program "AI developments" --topic news

  # Domain filtering
  $Program "Python tutorials" --include-domains python.org --exclude-domains w3schools.com

  # Include images in results
  $Program "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)
"@
}

function Write-ArgumentError {
    param(
        [string]$Message,
        [string]$Program
    )

    [Console]::Error.WriteLine("$Program`: error: $Message")
    [Console]::Error.WriteLine("Try '$Program --help' for more information.")
    exit 2
}

function Main {
    param(
        [string[]]$Arguments
    )

    $program = if ($MyInvocation.ScriptName) {
        [System.IO.Path]::GetFileName($MyInvocation.ScriptName)
    }
    else {
        "tavily_search.ps1"
    }

    $query = $null
    $apiKey = $null
    $depth = "basic"
    $topic = "general"
    $maxResults = 5
    $noAnswer = $false
    $rawContent = $false
    $images = $false
    $includeDomains = $null
    $excludeDomains = $null
    $jsonOutput = $false
    $positionalOnly = $false

    for ($i = 0; $i -lt $Arguments.Count; $i++) {
        $argument = $Arguments[$i]

        if (-not $positionalOnly -and $argument -eq "--") {
            $positionalOnly = $true
            continue
        }

        if (-not $positionalOnly -and ($argument -eq "-h" -or $argument -eq "--help")) {
            Show-Usage -Program $program
            return
        }

        if (-not $positionalOnly -and $argument.StartsWith("--")) {
            switch ($argument) {
                "--api-key" {
                    if (++$i -ge $Arguments.Count) {
                        Write-ArgumentError "argument --api-key: expected one argument" $program
                    }
                    $apiKey = $Arguments[$i]
                }
                "--depth" {
                    if (++$i -ge $Arguments.Count) {
                        Write-ArgumentError "argument --depth: expected one argument" $program
                    }
                    $depth = $Arguments[$i]
                    if ($depth -notin @("basic", "advanced")) {
                        Write-ArgumentError "argument --depth: invalid choice: '$depth' (choose from 'basic', 'advanced')" $program
                    }
                }
                "--topic" {
                    if (++$i -ge $Arguments.Count) {
                        Write-ArgumentError "argument --topic: expected one argument" $program
                    }
                    $topic = $Arguments[$i]
                    if ($topic -notin @("general", "news")) {
                        Write-ArgumentError "argument --topic: invalid choice: '$topic' (choose from 'general', 'news')" $program
                    }
                }
                "--max-results" {
                    if (++$i -ge $Arguments.Count) {
                        Write-ArgumentError "argument --max-results: expected one argument" $program
                    }
                    $parsedResults = 0
                    if (-not [int]::TryParse($Arguments[$i], [ref]$parsedResults)) {
                        Write-ArgumentError "argument --max-results: invalid int value: '$($Arguments[$i])'" $program
                    }
                    $maxResults = $parsedResults
                }
                "--no-answer" {
                    $noAnswer = $true
                }
                "--raw-content" {
                    $rawContent = $true
                }
                "--images" {
                    $images = $true
                }
                "--json" {
                    $jsonOutput = $true
                }
                "--include-domains" {
                    $domains = [System.Collections.Generic.List[string]]::new()
                    while (($i + 1) -lt $Arguments.Count -and -not $Arguments[$i + 1].StartsWith("--")) {
                        $i++
                        $domains.Add($Arguments[$i])
                    }
                    if ($domains.Count -eq 0) {
                        Write-ArgumentError "argument --include-domains: expected at least one argument" $program
                    }
                    $includeDomains = @($domains.ToArray())
                }
                "--exclude-domains" {
                    $domains = [System.Collections.Generic.List[string]]::new()
                    while (($i + 1) -lt $Arguments.Count -and -not $Arguments[$i + 1].StartsWith("--")) {
                        $i++
                        $domains.Add($Arguments[$i])
                    }
                    if ($domains.Count -eq 0) {
                        Write-ArgumentError "argument --exclude-domains: expected at least one argument" $program
                    }
                    $excludeDomains = @($domains.ToArray())
                }
                default {
                    Write-ArgumentError "unrecognized arguments: $argument" $program
                }
            }
            continue
        }

        if ($null -eq $query) {
            $query = $argument
        }
        else {
            Write-ArgumentError "unrecognized arguments: $argument" $program
        }
    }

    if ($null -eq $query) {
        Write-ArgumentError "the following arguments are required: query" $program
    }

    if ([string]::IsNullOrEmpty($apiKey)) {
        $apiKey = $env:TAVILY_API_KEY
    }

    $result = Search `
        -Query $query `
        -ApiKey $apiKey `
        -SearchDepth $depth `
        -Topic $topic `
        -MaxResults $maxResults `
        -IncludeAnswer (-not $noAnswer) `
        -IncludeRawContent $rawContent `
        -IncludeImages $images `
        -IncludeDomains $includeDomains `
        -ExcludeDomains $excludeDomains

    if ($jsonOutput) {
        ConvertTo-Json -InputObject $result -Depth 100
        return
    }

    if ($result.Contains("error")) {
        [Console]::Error.WriteLine("Error: $($result.error)")
        if ($result.Contains("install_command")) {
            [Console]::Error.WriteLine("")
            [Console]::Error.WriteLine("To install: $($result.install_command)")
        }
        if ($result.Contains("setup_instructions")) {
            [Console]::Error.WriteLine("")
            [Console]::Error.WriteLine("Setup: $($result.setup_instructions)")
        }
        exit 1
    }

    $responseTime = Get-ObjectValue -Object $result -Name "response_time"
    if ($null -eq $responseTime) {
        $responseTime = "None"
    }
    $usage = Get-ObjectValue -Object $result -Name "usage" -Default @{}
    $credits = Get-ObjectValue -Object $usage -Name "credits"
    if ($null -eq $credits) {
        $credits = "N/A"
    }

    Write-Output "Query: $($result.query)"
    Write-Output "Response time: ${responseTime}s"
    Write-Output "Credits used: $credits"
    Write-Output ""

    if ($result.answer) {
        Write-Output "=== AI ANSWER ==="
        Write-Output $result.answer
        Write-Output ""
    }

    if ($result.results -and $result.results.Count -gt 0) {
        Write-Output "=== RESULTS ==="
        for ($i = 0; $i -lt $result.results.Count; $i++) {
            $item = $result.results[$i]
            $title = Get-ObjectValue -Object $item -Name "title" -Default "No title"
            $url = Get-ObjectValue -Object $item -Name "url" -Default "N/A"
            $score = Get-ObjectValue -Object $item -Name "score"
            if ($null -eq $score) {
                $formattedScore = "N/A"
            }
            else {
                try {
                    $formattedScore = ([double]$score).ToString("F3", [System.Globalization.CultureInfo]::InvariantCulture)
                }
                catch {
                    $formattedScore = [string]$score
                }
            }

            Write-Output ""
            Write-Output "$($i + 1). $title"
            Write-Output "   URL: $url"
            Write-Output "   Score: $formattedScore"

            $content = Get-ObjectValue -Object $item -Name "content"
            if ($content) {
                $content = [string]$content
                if ($content.Length -gt 200) {
                    $content = $content.Substring(0, 200) + "..."
                }
                Write-Output "   $content"
            }
        }
    }

    if ($result.images -and $result.images.Count -gt 0) {
        Write-Output ""
        Write-Output "=== IMAGES ($($result.images.Count)) ==="
        $imageCount = [Math]::Min(5, $result.images.Count)
        for ($i = 0; $i -lt $imageCount; $i++) {
            Write-Output "   $($result.images[$i])"
        }
    }
}

if ($MyInvocation.InvocationName -ne ".") {
    Main -Arguments $args
}
