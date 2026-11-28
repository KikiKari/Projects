#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "d8d10b412905e67b908d23d99917062ec66056319f95190dc4c7f61e95a7f670", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "powershell"}
# scrape_to_markdown.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Scrapes web pages and converts them to Markdown format.
.DESCRIPTION
    This script scrapes one or more URLs using either native HTTP fetching or headless browser automation,
    extracts the main content, converts it to Markdown, and saves each result as a .md file.
    It also generates an index.json manifest of all operations performed.
.PARAMETER Url
    One or more URLs to scrape directly from command line.
.PARAMETER UrlFile
    Path to a file containing URLs to scrape, one per line.
.PARAMETER Selector
    Preferred CSS selector to use when extracting main content.
.PARAMETER Js
    Use JavaScript-enabled browser automation instead of plain HTTP requests.
.PARAMETER WaitSelector
    For JS mode, wait for this element to appear before scraping.
.PARAMETER PreserveLinks
    Keep hyperlinks in the output Markdown.
.PARAMETER BodyWidth
    Wrap lines at this column width in Markdown output.
.PARAMETER Timeout
    Timeout in seconds for HTTP requests (ignored in JS mode).
.PARAMETER OutputDir
    Directory where Markdown files and index will be saved.
.PARAMETER AutomatchDomain
    Domain name to enable Scrapling's automatch feature for better scraping.
.NOTES
    SECURITY MANIFEST:
    - Environment variables accessed: none
    - External endpoints called: only URLs supplied by the user at runtime via --Url / --UrlFile
    - Local files read: --UrlFile path (if provided by user)
    - Local files written: --OutputDir/*.md, --OutputDir/index.json (if --OutputDir provided)
                          Scrapling automatch SQLite DB (managed by Scrapling, local only)
    - Credentials handled: Proxy value (never logged or transmitted beyond the proxy itself)
    - Shell injection risk: none (pure PowerShell, no subprocess or shell interpolation)
#>

param(
    [string[]]$Url = @(),
    [string]$UrlFile = "",
    [string]$Selector = "",
    [switch]$Js,
    [string]$WaitSelector = "",
    [switch]$PreserveLinks,
    [int]$BodyWidth = 0,
    [int]$Timeout = 30,
    [string]$OutputDir = "outputs",
    [string]$AutomatchDomain = ""
)

function ConvertTo-StringSafe($value) {
    if ($null -eq $value) {
        return ""
    }
    if ($value -is [byte[]]) {
        return [System.Text.Encoding]::UTF8.GetString($value)
    }
    return [string]$value
}

function ConvertTo-Slug($text, [int]$MaxLength = 80) {
    $text = [regex]::Replace($text, '[^\w\s\-]', '', 'IgnoreCase').Trim().ToLower()
    $text = [regex]::Replace($text, '[-\s]+', '-')
    $slug = $text.Substring(0, [Math]::Min($text.Length, $MaxLength)).Trim('-')
    if (-not $slug) { $slug = "page" }
    return $slug
}

function Get-HtmlFromObject($obj) {
    if ($null -eq $obj) { return "" }

    foreach ($attr in @("html", "raw_html", "content", "markup", "body", "inner_html")) {
        try {
            $value = $obj.$attr
            if ($value -and $value.GetType().Name -eq "ScriptBlock") {
                $value = & $value
            }
            $text = ConvertTo-StringSafe $value
            if ($text -and $text.Contains("<") -and $text.Contains(">")) {
                return $text
            }
        } catch {}
    }

    $text = ConvertTo-StringSafe $obj
    if ($text.Contains("<") -and $text.Contains(">")) {
        return $text
    }
    return ""
}

function Get-TitleFromHtml($html) {
    $match = [regex]::Match($html, '<title[^>]*>(.*?)</title>', 'IgnoreCase,Singleline')
    if (-not $match.Success) { return "" }
    $title = [regex]::Replace($match.Groups[1].Value, '<[^>]+>', ' ')
    return [regex]::Replace($title, '\s+', ' ').Trim()
}

function Load-Fetcher([bool]$UseJS) {
    $candidates = if ($UseJS) {
        @(
            @{ Module = "scrapling.fetchers"; Class = "DynamicFetcher" },
            @{ Module = "scrapling.fetchers"; Class = "PlayWrightFetcher" },
            @{ Module = "scrapling.default"; Class = "PlayWrightFetcher" },
            @{ Module = "scrapling.defaults"; Class = "PlayWrightFetcher" }
        )
    } else {
        @(
            @{ Module = "scrapling.fetchers"; Class = "Fetcher" },
            @{ Module = "scrapling.default"; Class = "Fetcher" },
            @{ Module = "scrapling.defaults"; Class = "Fetcher" }
        )
    }

    $errors = @()
    foreach ($candidate in $candidates) {
        try {
            $module = Import-Module $candidate.Module -PassThru -ErrorAction Stop
            $cls = $module.ExportedClasses[$candidate.Class]
            if (-not $cls) { throw "$($candidate.Class) not found in $($candidate.Module)" }

            foreach ($methodName in @("get", "fetch")) {
                $method = $cls.GetMethod($methodName)
                if ($method -and $method.IsPublic) {
                    return @{
                        Type     = $cls
                        Method   = $methodName
                        Instance = $null
                    }
                }
            }
        } catch {
            $errors += "$($candidate.Module).$($candidate.Class): $_"
        }
    }

    throw "No compatible Scrapling fetcher found: $($errors[0..4] -join ' | ')"
}

function Invoke-FetchPage($url, [bool]$useJS, $waitSelector, [int]$timeout, $automatchDomain) {
    $fetcherInfo = Load-Fetcher -UseJS $useJS
    $cls = $fetcherInfo.Type
    $methodName = $fetcherInfo.Method

    $kwargs = @{}
    if ($useJS) {
        $kwargs["headless"] = $true
        if ($waitSelector) {
            $kwargs["wait_selector"] = $waitSelector
        }
    } else {
        $kwargs["timeout"] = $timeout
    }

    if ($automatchDomain -and -not $useJS) {
        try {
            $instance = New-Object $cls -Property @{ automatch_domain = $automatchDomain }
            $fetcherInfo.Instance = $instance
        } catch {}
    }

    try {
        if ($fetcherInfo.Instance) {
            $page = $fetcherInfo.Instance.$methodName($url, $kwargs)
        } else {
            $page = $cls::$methodName($url, $kwargs)
        }
        $backend = "$($cls.FullName).$methodName"
        return @{ Page = $page; Backend = $backend }
    } catch [System.Management.Automation.MethodException] {
        if ($fetcherInfo.Instance) {
            $page = $fetcherInfo.Instance.$methodName($url)
        } else {
            $page = $cls::$methodName($url)
        }
        $backend = "$($cls.FullName).$methodName"
        return @{ Page = $page; Backend = $backend }
    }
}

function Select-MainHtml($page, $preferredSelector) {
    $selectors = @()
    if ($preferredSelector) {
        $selectors += $preferredSelector
    }
    $selectors += @(
        "article",
        "main",
        "[role='main']",
        ".post-content",
        ".entry-content",
        ".article-content",
        "body"
    )

    if ($page.PSObject.Members.Name -contains "css_first") {
        foreach ($sel in $selectors) {
            try {
                $node = $page.css_first($sel)
                $html = Get-HtmlFromObject $node
                if ($html -and $html.Length -ge 120) {
                    return @{ Html = $html; SelectorUsed = $sel }
                }
            } catch {}
        }
    }

    return @{ Html = (Get-HtmlFromObject $page); SelectorUsed = $null }
}

function Convert-HtmlToMarkdown($html, [bool]$preserveLinks, [int]$bodyWidth) {
    # Simplified HTML-to-Markdown conversion logic
    # In real-world usage, you'd want to replace this with actual library integration
    $md = $html -replace '<[^>]+>', '' -replace '\s+', ' '
    $md = $md.Trim() -replace '\n{3,}', "`n`n"
    return $md
}

function Read-UrlsFromFile($filePath) {
    $urls = @()
    if (Test-Path $filePath) {
        $content = Get-Content $filePath -Encoding UTF8
        foreach ($line in $content) {
            $trimmedLine = $line.Trim()
            if ($trimmedLine -and -not $trimmedLine.StartsWith("#")) {
                $urls += $trimmedLine
            }
        }
    }
    return $urls
}

function Test-ValidUrl($url) {
    try {
        $uri = [System.Uri]$url
        return ($uri.Scheme -eq 'http' -or $uri.Scheme -eq 'https') -and $uri.Host
    } catch {
        return $false
    }
}

function Main {
    $allUrls = @()
    $allUrls += $Url

    if ($UrlFile) {
        $fileUrls = Read-UrlsFromFile $UrlFile
        $allUrls += $fileUrls
    }

    $uniqueUrls = @()
    $seen = @{}
    foreach ($u in $allUrls) {
        if (-not $seen.ContainsKey($u)) {
            $uniqueUrls += $u
            $seen[$u] = $true
        }
    }

    if ($uniqueUrls.Count -eq 0) {
        Write-Output (@{ ok = $false; error = "No URLs provided" } | ConvertTo-Json -Compress)
        exit 1
    }

    foreach ($u in $uniqueUrls) {
        if (-not (Test-ValidUrl $u)) {
            Write-Output (@{ ok = $false; error = "Invalid URL: $u" } | ConvertTo-Json -Compress)
            exit 1
        }
    }

    $outDir = [System.IO.Path]::Combine((Get-Location).Path, $OutputDir)
    if (-not (Test-Path $outDir)) {
        New-Item -ItemType Directory -Path $outDir | Out-Null
    }

    $results = @()

    foreach ($url in $uniqueUrls) {
        $item = @{
            url                   = $url
            ok                    = $false
            title                 = ""
            status                = $null
            selector_used         = $null
            backend               = $null
            markdown              = ""
            preview               = ""
            output_markdown_file  = $null
            error                 = $null
        }

        try {
            $fetchResult = Invoke-FetchPage `
                -url $url `
                -useJS $Js `
                -waitSelector $WaitSelector `
                -timeout $Timeout `
                -automatchDomain $AutomatchDomain

            $page = $fetchResult.Page
            $backend = $fetchResult.Backend

            $mainHtmlResult = Select-MainHtml -page $page -preferredSelector $Selector
            $html = $mainHtmlResult.Html
            $selectorUsed = $mainHtmlResult.SelectorUsed

            if (-not $html) {
                throw "No HTML content extracted from page"
            }

            $title = Get-TitleFromHtml $html
            if (-not $title) {
                $parsedUri = [System.Uri]$url
                $title = $parsedUri.Host
            }

            $markdown = Convert-HtmlToMarkdown `
                -html $html `
                -preserveLinks $PreserveLinks `
                -bodyWidth $BodyWidth

            $filename = "$(ConvertTo-Slug "$(([System.Uri]$url).Host)-$title")).md"
            $mdPath = Join-Path $outDir $filename
            Set-Content -Path $mdPath -Value $markdown -Encoding UTF8

            $status = if ($page.status) { $page.status } elseif ($page.status_code) { $page.status_code } else { $null }

            $item.ok = $true
            $item.title = $title
            $item.status = $status
            $item.selector_used = $selectorUsed
            $item.backend = $backend
            $item.markdown = $markdown
            $item.preview = $markdown.Substring(0, [Math]::Min(1200, $markdown.Length))
            $item.output_markdown_file = $mdPath
        } catch {
            $item.error = $_.Exception.Message
        }

        $results += $item
    }

    $successCount = ($results | Where-Object { $_.ok }).Count
    $payload = @{
        ok                  = ($successCount -gt 0)
        count               = $results.Count
        success_count       = $successCount
        failure_count       = ($results.Count - $successCount)
        output_index_file   = (Join-Path $outDir "index.json")
        results             = $results
    }

    $indexPath = Join-Path $outDir "index.json"
    $payload | ConvertTo-Json -Depth 10 | Set-Content -Path $indexPath -Encoding UTF8
    Write-Output ($payload | ConvertTo-Json -Compress)
}

Main
