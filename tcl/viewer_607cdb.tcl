#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "c312af3f4f8149aeb5cf5361b1d20b83ba306381eb1d746c465960a5b17bf913", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "tcl"}
# viewer.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}
# viewer.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

proc generateViewerCSS {} {
    set css {}

    # Helper to append lines
    lappend css "/* abstraction-provenance: {\"artifact_sha256\": \"3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45\", \"source_sha256\": \"0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d\", \"target_language\": \"css\"} */"
    lappend css "/* viewer.html — portiert nach css */"
    lappend css "/* Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html */"
    lappend css "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */"
    lappend css ""

    # :root dark theme
    lappend css ":root {"
    lappend css "  --bg: #0f1115;"
    lappend css "  --card: #171a21;"
    lappend css "  --line: #262b36;"
    lappend css "  --text: #f2f4f8;"
    lappend css "  --muted: #9aa3b2;"
    lappend css "  --tt: #fe2c55;"
    lappend css "  --ok: #22c55e;"
    lappend css "  --warn: #f59e0b;"
    lappend css "  color-scheme: dark;"
    lappend css "}"
    lappend css ""

    # Light theme media query
    lappend css "@media (prefers-color-scheme: light) {"
    lappend css "  :root {"
    lappend css "    --bg: #f6f7f9;"
    lappend css "    --card: #fff;"
    lappend css "    --line: #e3e6ea;"
    lappend css "    --text: #16191d;"
    lappend css "    --muted: #6b7280;"
    lappend css "  }"
    lappend css "}"
    lappend css ""

    # Global styles
    lappend css "* {"
    lappend css "  box-sizing: border-box;"
    lappend css "}"
    lappend css ""

    lappend css "body {"
    lappend css "  margin: 0;"
    lappend css "  background: var(--bg);"
    lappend css "  color: var(--text);"
    lappend css "  font: 15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif;"
    lappend css "}"
    lappend css ""

    lappend css ".wrap {"
    lappend css "  max-width: 1180px;"
    lappend css "  margin: 0 auto;"
    lappend css "  padding: 16px;"
    lappend css "}"
    lappend css ""

    lappend css "header {"
    lappend css "  display: flex;"
    lappend css "  gap: 12px;"
    lappend css "  align-items: center;"
    lappend css "  flex-wrap: wrap;"
    lappend css "  margin-bottom: 12px;"
    lappend css "}"
    lappend css ""

    lappend css "h1 {"
    lappend css "  font-size: 17px;"
    lappend css "  margin: 0;"
    lappend css "  font-weight: 650;"
    lappend css "}"
    lappend css ""

    lappend css ".badge {"
    lappend css "  display: inline-flex;"
    lappend css "  align-items: center;"
    lappend css "  gap: 6px;"
    lappend css "  font-size: 11.5px;"
    lappend css "  font-weight: 700;"
    lappend css "  padding: 3px 10px;"
    lappend css "  border-radius: 99px;"
    lappend css "  background: #2a2f3a;"
    lappend css "  color: var(--muted);"
    lappend css "}"
    lappend css ""

    lappend css ".badge.live {"
    lappend css "  background: var(--tt);"
    lappend css "  color: #fff;"
    lappend css "}"
    lappend css ""

    lappend css ".badge .dot {"
    lappend css "  width: 6px;"
    lappend css "  height: 6px;"
    lappend css "  border-radius: 50%;"
    lappend css "  background: currentColor;"
    lappend css "}"
    lappend css ""

    lappend css ".badge.live .dot {"
    lappend css "  animation: pulse 1.6s infinite;"
    lappend css "}"
    lappend css ""

    lappend css "@keyframes pulse {"
    lappend css "  0%, 100% {"
    lappend css "    opacity: 1;"
    lappend css "  }"
    lappend css "  50% {"
    lappend css "    opacity: .25;"
    lappend css "  }"
    lappend css "}"
    lappend css ""

    lappend css "input, select, button {"
    lappend css "  font: inherit;"
    lappend css "  border-radius: 8px;"
    lappend css "  border: 1px solid var(--line);"
    lappend css "  background: var(--card);"
    lappend css "  color: var(--text);"
    lappend css "  padding: 9px 12px;"
    lappend css "}"
    lappend css ""

    lappend css "input {"
    lappend css "  min-width: 220px;"
    lappend css "}"
    lappend css ""

    lappend css "button {"
    lappend css "  cursor: pointer;"
    lappend css "  font-weight: 600;"
    lappend css "}"
    lappend css ""

    lappend css "button.primary {"
    lappend css "  background: var(--tt);"
    lappend css "  border-color: var(--tt);"
    lappend css "  color: #fff;"
    lappend css "}"
    lappend css ""

    lappend css ".row {"
    lappend css "  display: flex;"
    lappend css "  gap: 8px;"
    lappend css "  flex-wrap: wrap;"
    lappend css "  align-items: center;"
    lappend css "  margin-bottom: 10px;"
    lappend css "}"
    lappend css ""

    lappend css ".grid {"
    lappend css "  display: grid;"
    lappend css "  grid-template-columns: minmax(0, 2fr) minmax(280px, 1fr);"
    lappend css "  gap: 14px;"
    lappend css "}"
    lappend css ""

    lappend css "@media (max-width: 900px) {"
    lappend css "  .grid {"
    lappend css "    grid-template-columns: 1fr;"
    lappend css "  }"
    lappend css "}"
    lappend css ""

    lappend css ".card {"
    lappend css "  background: var(--card);"
    lappend css "  border: 1px solid var(--line);"
    lappend css "  border-radius: 12px;"
    lappend css "  padding: 14px;"
    lappend css "}"
    lappend css ""

    lappend css ".player {"
    lappend css "  position: relative;"
    lappend css "  width: 100%;"
    lappend css "  aspect-ratio: 9/16;"
    lappend css "  max-height: 80vh;"
    lappend css "  background: #000;"
    lappend css "  border-radius: 12px;"
    lappend css "  overflow: hidden;"
    lappend css "  border: 1px solid var(--line);"
    lappend css "}"
    lappend css ""

    lappend css ".player iframe {"
    lappend css "  position: absolute;"
    lappend css "  inset: 0;"
    lappend css "  width: 100%;"
    lappend css "  height: 100%;"
    lappend css "  border: 0;"
    lappend css "}"
    lappend css ""

    lappend css ".ph {"
    lappend css "  position: absolute;"
    lappend css "  inset: 0;"
    lappend css "  display: flex;"
    lappend css "  flex-direction: column;"
    lappend css "  gap: 10px;"
    lappend css "  align-items: center;"
    lappend css "  justify-content: center;"
    lappend css "  color: var(--muted);"
    lappend css "  text-align: center;"
    lappend css "  padding: 26px;"
    lappend css "}"
    lappend css ""

    lappend css "h2 {"
    lappend css "  font-size: 11.5px;"
    lappend css "  text-transform: uppercase;"
    lappend css "  letter-spacing: .05em;"
    lappend css "  color: var(--muted);"
    lappend css "  margin: 0 0 8px;"
    lappend css "  font-weight: 650;"
    lappend css "}"
    lappend css ""

    lappend css ".meta {"
    lappend css "  color: var(--muted);"
    lappend css "  font-size: 13px;"
    lappend css "}"
    lappend css ""

    lappend css ".strong {"
    lappend css "  color: var(--text);"
    lappend css "  font-weight: 600;"
    lappend css "}"
    lappend css ""

    lappend css ".stream {"
    lappend css "  display: flex;"
    lappend css "  gap: 10px;"
    lappend css "  padding: 6px 0;"
    lappend css "  border-bottom: 1px solid var(--line);"
    lappend css "  font-size: 13px;"
    lappend css "}"
    lappend css ""

    lappend css ".stream:last-child {"
    lappend css "  border-bottom: 0;"
    lappend css "}"
    lappend css ""

    lappend css ".stream .when {"
    lappend css "  color: var(--muted);"
    lappend css "  white-space: nowrap;"
    lappend css "  font-variant-numeric: tabular-nums;"
    lappend css "}"
    lappend css ""

    lappend css ".stream .t {"
    lappend css "  flex: 1;"
    lappend css "  min-width: 0;"
    lappend css "  overflow: hidden;"
    lappend css "  text-overflow: ellipsis;"
    lappend css "  white-space: nowrap;"
    lappend css "}"
    lappend css ""

    lappend css ".stream.now {"
    lappend css "  color: var(--tt);"
    lappend css "  font-weight: 650;"
    lappend css "}"
    lappend css ""

    lappend css ".hint {"
    lappend css "  font-size: 12.5px;"
    lappend css "  color: var(--muted);"
    lappend css "  line-height: 1.45;"
    lappend css "  margin-top: 10px;"
    lappend css "}"
    lappend css ""

    lappend css "a {"
    lappend css "  color: var(--tt);"
    lappend css "}"
    lappend css ""

    lappend css "a:hover {"
    lappend css "  text-decoration: underline;"
    lappend css "}"
    lappend css ""

    lappend css "code {"
    lappend css "  background: rgba(127, 127, 127, .15);"
    lappend css "  padding: 1px 5px;"
    lappend css "  border-radius: 4px;"
    lappend css "  font-size: 12.5px;"
    lappend css "  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;"
    lappend css "}"

    return [join $css "\n"]
}

# Main execution
if {[llength $argv] != 1} {
    puts stderr "Usage: $argv0 <output-file>"
    exit 1
}

set outputFile [lindex $argv 0]
set cssContent [generateViewerCSS]

if {[catch {
    set f [open $outputFile w]
    puts -nonewline $f $cssContent
    close $f
} err]} {
    puts stderr "Error writing file: $err"
    exit 1
}
