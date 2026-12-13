#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f9cc2d4724d9ed8ba3ed7ff3fed610fb4e795a0ebea7123d76d9ccbd8f13d203", "source_sha256": "638dc60323e7b18098ef0f5b3cef4b90dd9bb4ffeca2fdedb49c5b2aebbe59c3", "target_language": "powershell"}
# popup.css — portiert nach powershell
# Quelle: css, Projects@abstractions:css/popup.css
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Mandatory = $false)]
    [string]$OutputPath = "popup.css"
)

# abstraction-provenance: {"artifact_sha256": "9a98ca6b7904c136087b8d4d69db570323e127c17f3231983fad5ab0ede46fb9", "source_sha256": "460df65e46318ad1986c44053aeaeda0d4be58e1787c4233154a42f92badec94", "target_language": "css"}
# popup.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:plugin/extension/popup.html
# Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py

function Get-CssContent {
    $css = @()

    # Helper function to add lines
    function Add-Line {
        param([string]$line)
        $css += $line
    }

    # Helper function to add block
    function Add-Block {
        param([string]$selector, [scriptblock]$content)
        Add-Line "$selector {"
        & $content
        Add-Line "}"
    }

    # Helper function to add media query
    function Add-MediaQuery {
        param([string]$condition, [scriptblock]$content)
        Add-Line "@media ($condition) {"
        & $content
        Add-Line "}"
    }

    # Helper function to add keyframes
    function Add-Keyframes {
        param([string]$name, [scriptblock]$content)
        Add-Line "@keyframes $name {"
        & $content
        Add-Line "}"
    }

    # Root variables
    Add-Block ":root" {
        Add-Line "  --bg: #0f1115;"
        Add-Line "  --card: #171a21;"
        Add-Line "  --line: #262b36;"
        Add-Line "  --text: #f2f4f8;"
        Add-Line "  --muted: #9aa3b2;"
        Add-Line "  --accent: #fe2c55;"
        Add-Line "  --ok: #22c55e;"
        Add-Line "  color-scheme: dark;"
    }

    # Light mode override
    Add-MediaQuery "prefers-color-scheme: light" {
        Add-Block ":root" {
            Add-Line "  --bg: #fff;"
            Add-Line "  --card: #f6f7f9;"
            Add-Line "  --line: #e3e6ea;"
            Add-Line "  --text: #16191d;"
            Add-Line "  --muted: #6b7280;"
        }
    }

    # Global styles
    Add-Block "*" {
        Add-Line "  box-sizing: border-box;"
    }

    Add-Block "body" {
        Add-Line "  margin: 0;"
        Add-Line "  width: 420px;"
        Add-Line "  max-height: 600px;"
        Add-Line "  overflow: auto;"
        Add-Line "  background: var(--bg);"
        Add-Line "  color: var(--text);"
        Add-Line '  font: 14px/1.45 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;'
    }

    Add-Block ".wrap" {
        Add-Line "  padding: 12px;"
    }

    Add-Block "header" {
        Add-Line "  display: flex;"
        Add-Line "  gap: 8px;"
        Add-Line "  align-items: center;"
        Add-Line "  margin-bottom: 10px;"
    }

    Add-Block "h1" {
        Add-Line "  font-size: 14px;"
        Add-Line "  margin: 0;"
        Add-Line "  font-weight: 650;"
        Add-Line "  flex: 1;"
    }

    Add-Block ".badge" {
        Add-Line "  font-size: 11px;"
        Add-Line "  font-weight: 700;"
        Add-Line "  padding: 3px 9px;"
        Add-Line "  border-radius: 99px;"
        Add-Line "  background: #2a2f3a;"
        Add-Line "  color: var(--muted);"
        Add-Line "  display: inline-flex;"
        Add-Line "  align-items: center;"
        Add-Line "  gap: 5px;"
    }

    Add-Block ".badge.live" {
        Add-Line "  background: var(--accent);"
        Add-Line "  color: #fff;"
    }

    Add-Block ".badge .dot" {
        Add-Line "  width: 6px;"
        Add-Line "  height: 6px;"
        Add-Line "  border-radius: 50%;"
        Add-Line "  background: currentColor;"
    }

    Add-Block ".badge.live .dot" {
        Add-Line "  animation: pulse 1.6s infinite;"
    }

    Add-Keyframes "pulse" {
        Add-Block "0%, 100%" {
            Add-Line "    opacity: 1;"
        }
        Add-Block "50%" {
            Add-Line "    opacity: .25;"
        }
    }

    Add-Block ".row" {
        Add-Line "  display: flex;"
        Add-Line "  gap: 6px;"
        Add-Line "  flex-wrap: wrap;"
        Add-Line "  align-items: center;"
        Add-Line "  margin-bottom: 8px;"
    }

    Add-Block "input, select, button" {
        Add-Line "  font: inherit;"
        Add-Line "  border-radius: 7px;"
        Add-Line "  border: 1px solid var(--line);"
        Add-Line "  background: var(--card);"
        Add-Line "  color: var(--text);"
        Add-Line "  padding: 6px 9px;"
    }

    Add-Block "button" {
        Add-Line "  cursor: pointer;"
        Add-Line "  font-weight: 600;"
    }

    Add-Block "button.primary" {
        Add-Line "  background: var(--accent);"
        Add-Line "  border-color: var(--accent);"
        Add-Line "  color: #fff;"
    }

    Add-Block ".player" {
        Add-Line "  position: relative;"
        Add-Line "  width: 100%;"
        Add-Line "  aspect-ratio: 9/16;"
        Add-Line "  max-height: 360px;"
        Add-Line "  background: #000;"
        Add-Line "  border-radius: 10px;"
        Add-Line "  overflow: hidden;"
        Add-Line "  border: 1px solid var(--line);"
        Add-Line "  margin: 8px 0;"
    }

    Add-Block ".player iframe" {
        Add-Line "  position: absolute;"
        Add-Line "  inset: 0;"
        Add-Line "  width: 100%;"
        Add-Line "  height: 100%;"
        Add-Line "  border: 0;"
    }

    Add-Block ".placeholder" {
        Add-Line "  position: absolute;"
        Add-Line "  inset: 0;"
        Add-Line "  display: flex;"
        Add-Line "  flex-direction: column;"
        Add-Line "  gap: 6px;"
        Add-Line "  align-items: center;"
        Add-Line "  justify-content: center;"
        Add-Line "  color: var(--muted);"
        Add-Line "  text-align: center;"
        Add-Line "  padding: 16px;"
        Add-Line "  font-size: 13px;"
    }

    Add-Block ".card" {
        Add-Line "  background: var(--card);"
        Add-Line "  border: 1px solid var(--line);"
        Add-Line "  border-radius: 10px;"
        Add-Line "  padding: 10px 12px;"
        Add-Line "  margin-bottom: 8px;"
    }

    Add-Block "h2" {
        Add-Line "  font-size: 11px;"
        Add-Line "  text-transform: uppercase;"
        Add-Line "  letter-spacing: .05em;"
        Add-Line "  color: var(--muted);"
        Add-Line "  margin: 0 0 6px;"
        Add-Line "  font-weight: 650;"
    }

    Add-Block ".meta" {
        Add-Line "  color: var(--muted);"
        Add-Line "  font-size: 12.5px;"
    }

    Add-Block ".strong" {
        Add-Line "  color: var(--text);"
        Add-Line "  font-weight: 600;"
    }

    Add-Block ".stream" {
        Add-Line "  display: flex;"
        Add-Line "  gap: 8px;"
        Add-Line "  padding: 5px 0;"
        Add-Line "  border-bottom: 1px solid var(--line);"
        Add-Line "  font-size: 12.5px;"
    }

    Add-Block ".stream:last-child" {
        Add-Line "  border-bottom: 0;"
    }

    Add-Block ".stream .when" {
        Add-Line "  color: var(--muted);"
        Add-Line "  white-space: nowrap;"
        Add-Line "  font-variant-numeric: tabular-nums;"
    }

    Add-Block ".stream .t" {
        Add-Line "  flex: 1;"
        Add-Line "  min-width: 0;"
        Add-Line "  overflow: hidden;"
        Add-Line "  text-overflow: ellipsis;"
        Add-Line "  white-space: nowrap;"
    }

    Add-Block ".stream.now" {
        Add-Line "  color: var(--accent);"
        Add-Line "  font-weight: 650;"
    }

    Add-Block ".err" {
        Add-Line "  background: #3a1d22;"
        Add-Line "  border: 1px solid #5c2a33;"
        Add-Line "  color: #ffb4c0;"
        Add-Line "  padding: 8px 10px;"
        Add-Line "  border-radius: 8px;"
        Add-Line "  font-size: 12.5px;"
        Add-Line "  margin-bottom: 8px;"
    }

    Add-MediaQuery "prefers-color-scheme: light" {
        Add-Block ".err" {
            Add-Line "    background: #fdeceb;"
            Add-Line "    border-color: #f5c6c2;"
            Add-Line "    color: #b91c1c;"
        }
    }

    Add-Block ".note" {
        Add-Line "  font-size: 11.5px;"
        Add-Line "  color: var(--muted);"
        Add-Line "  line-height: 1.4;"
        Add-Line "  margin-top: 8px;"
    }

    Add-Block "a" {
        Add-Line "  color: var(--accent);"
    }

    # Join all lines with newline
    return $css -join "`n"
}

# Generate CSS content
$content = Get-CssContent

# Write to file
$content | Out-File -FilePath $OutputPath -Encoding utf8NoBOM -NoNewline
