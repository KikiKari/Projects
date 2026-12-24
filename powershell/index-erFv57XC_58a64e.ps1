#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ee994dff1503f76ea6b51441f9ed6336b3e2a4a2ea50ffa29d6965df85e29a55", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "powershell"}
# index-erFv57XC.css — portiert nach powershell
# Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$OutputPath,

    [Parameter(Position = 1)]
    [string]$SourcePath = (Join-Path $PWD 'index-erFv57XC.css')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $SourcePath -PathType Leaf)) {
    throw "CSS-Quelldatei nicht gefunden: $SourcePath"
}

$script:CssText = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $SourcePath))
$script:Position = 0

function Read-CssBoundary {
    $start = $script:Position
    $quote = [char]0
    $escaped = $false
    $parenDepth = 0
    $bracketDepth = 0

    while ($script:Position -lt $script:CssText.Length) {
        $ch = $script:CssText[$script:Position]

        if ($quote -ne [char]0) {
            if ($escaped) {
                $escaped = $false
            }
            elseif ($ch -eq '\') {
                $escaped = $true
            }
            elseif ($ch -eq $quote) {
                $quote = [char]0
            }

            $script:Position++
            continue
        }

        if ($ch -eq '"' -or $ch -eq "'") {
            $quote = $ch
            $script:Position++
            continue
        }

        if ($ch -eq '(') {
            $parenDepth++
        }
        elseif ($ch -eq ')' -and $parenDepth -gt 0) {
            $parenDepth--
        }
        elseif ($ch -eq '[') {
            $bracketDepth++
        }
        elseif ($ch -eq ']' -and $bracketDepth -gt 0) {
            $bracketDepth--
        }
        elseif ($parenDepth -eq 0 -and $bracketDepth -eq 0) {
            if ($ch -eq '{' -or $ch -eq ';' -or $ch -eq '}') {
                $value = $script:CssText.Substring($start, $script:Position - $start).Trim()
                $boundary = $ch
                $script:Position++
                return [pscustomobject]@{
                    Text     = $value
                    Boundary = $boundary
                }
            }
        }

        $script:Position++
    }

    return [pscustomobject]@{
        Text     = $script:CssText.Substring($start).Trim()
        Boundary = [char]0
    }
}

function Read-CssDeclarations {
    $declarations = [System.Collections.Generic.List[object]]::new()
    $quote = [char]0
    $escaped = $false
    $parenDepth = 0
    $bracketDepth = 0
    $start = $script:Position

    while ($script:Position -lt $script:CssText.Length) {
        $ch = $script:CssText[$script:Position]

        if ($quote -ne [char]0) {
            if ($escaped) {
                $escaped = $false
            }
            elseif ($ch -eq '\') {
                $escaped = $true
            }
            elseif ($ch -eq $quote) {
                $quote = [char]0
            }

            $script:Position++
            continue
        }

        if ($ch -eq '"' -or $ch -eq "'") {
            $quote = $ch
            $script:Position++
            continue
        }

        if ($ch -eq '(') {
            $parenDepth++
        }
        elseif ($ch -eq ')' -and $parenDepth -gt 0) {
            $parenDepth--
        }
        elseif ($ch -eq '[') {
            $bracketDepth++
        }
        elseif ($ch -eq ']' -and $bracketDepth -gt 0) {
            $bracketDepth--
        }
        elseif ($parenDepth -eq 0 -and $bracketDepth -eq 0) {
            if ($ch -eq ';' -or $ch -eq '}') {
                $segment = $script:CssText.Substring($start, $script:Position - $start).Trim()
                if ($segment.Length -gt 0) {
                    $colon = $segment.IndexOf(':')
                    if ($colon -lt 0) {
                        throw "Ungültige CSS-Deklaration: $segment"
                    }

                    $property = $segment.Substring(0, $colon).Trim()
                    $value = $segment.Substring($colon + 1).Trim()
                    $declarations.Add([pscustomobject]@{
                        Property = $property
                        Value    = $value
                    })
                }

                if ($ch -eq '}') {
                    $script:Position++
                    return ,$declarations
                }

                $script:Position++
                $start = $script:Position
                continue
            }
        }

        $script:Position++
    }

    $segment = $script:CssText.Substring($start).Trim()
    if ($segment.Length -gt 0) {
        $colon = $segment.IndexOf(':')
        if ($colon -lt 0) {
            throw "Ungültige CSS-Deklaration: $segment"
        }

        $declarations.Add([pscustomobject]@{
            Property = $segment.Substring(0, $colon).Trim()
            Value    = $segment.Substring($colon + 1).Trim()
        })
    }

    return ,$declarations
}

function Test-CssContainerAtRule {
    param([string]$Prelude)

    return $Prelude -match '^@(media|supports|container|layer|document|scope|keyframes|-webkit-keyframes)\b'
}

function Read-CssRules {
    $nodes = [System.Collections.Generic.List[object]]::new()

    while ($script:Position -lt $script:CssText.Length) {
        while ($script:Position -lt $script:CssText.Length -and [char]::IsWhiteSpace($script:CssText[$script:Position])) {
            $script:Position++
        }

        if ($script:Position -ge $script:CssText.Length) {
            break
        }

        if ($script:CssText[$script:Position] -eq '}') {
            $script:Position++
            break
        }

        $part = Read-CssBoundary
        if ($part.Text.Length -eq 0 -and $part.Boundary -eq [char]0) {
            break
        }

        if ($part.Boundary -eq ';') {
            $nodes.Add([pscustomobject]@{
                Kind     = 'Statement'
                Prelude  = $part.Text
                Children = $null
                Decls    = $null
            })
            continue
        }

        if ($part.Boundary -eq '{') {
            if (Test-CssContainerAtRule $part.Text) {
                $children = Read-CssRules
                $nodes.Add([pscustomobject]@{
                    Kind     = 'Container'
                    Prelude  = $part.Text
                    Children = $children
                    Decls    = $null
                })
            }
            else {
                $declarations = Read-CssDeclarations
                $nodes.Add([pscustomobject]@{
                    Kind     = 'Rule'
                    Prelude  = $part.Text
                    Children = $null
                    Decls    = $declarations
                })
            }
            continue
        }

        if ($part.Boundary -eq '}') {
            break
        }

        if ($part.Text.Length -gt 0) {
            $nodes.Add([pscustomobject]@{
                Kind     = 'Statement'
                Prelude  = $part.Text
                Children = $null
                Decls    = $null
            })
        }
    }

    return ,$nodes
}

function Write-CssNodes {
    param(
        [System.Collections.Generic.IEnumerable[object]]$Nodes,
        [System.Text.StringBuilder]$Builder,
        [int]$Depth
    )

    $indent = '  ' * $Depth

    foreach ($node in $Nodes) {
        switch ($node.Kind) {
            'Statement' {
                [void]$Builder.Append($indent).Append($node.Prelude).AppendLine(';')
            }

            'Container' {
                [void]$Builder.Append($indent).Append($node.Prelude).AppendLine(' {')
                Write-CssNodes -Nodes $node.Children -Builder $Builder -Depth ($Depth + 1)
                [void]$Builder.Append($indent).AppendLine('}')
            }

            'Rule' {
                [void]$Builder.Append($indent).Append($node.Prelude).AppendLine(' {')
                foreach ($declaration in $node.Decls) {
                    [void]$Builder.Append('  ' * ($Depth + 1))
                    [void]$Builder.Append($declaration.Property).Append(':')
                    if ($declaration.Value.Length -gt 0) {
                        [void]$Builder.Append(' ').Append($declaration.Value)
                    }
                    [void]$Builder.AppendLine(';')
                }
                [void]$Builder.Append($indent).AppendLine('}')
            }
        }
    }
}

$syntaxTree = Read-CssRules
$builder = [System.Text.StringBuilder]::new()
Write-CssNodes -Nodes $syntaxTree -Builder $builder -Depth 0

$destination = [System.IO.Path]::GetFullPath($OutputPath)
$directory = [System.IO.Path]::GetDirectoryName($destination)
if ($directory -and -not (Test-Path -LiteralPath $directory -PathType Container)) {
    [void][System.IO.Directory]::CreateDirectory($directory)
}

[System.IO.File]::WriteAllText(
    $destination,
    $builder.ToString(),
    [System.Text.UTF8Encoding]::new($false)
)
