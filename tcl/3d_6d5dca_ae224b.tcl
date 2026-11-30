#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "22dccefb3433b1bf6951c3f3502cc05b7b9ecf5b3bb3f7681b8a83510fa1e848", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "tcl"}
# 3d_6d5dca.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/3d_6d5dca.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# Erzeugt die CSS-Datei dynamisch basierend auf den definierten Regeln
proc generate_css {} {
    set css ""

    # Root-Variablen für helles Design
    append css ":root {\n"
    append css "  --bg: #fbfaf7;\n"
    append css "  --panel: #fff;\n"
    append css "  --line: #e6e3dc;\n"
    append css "  --text: #16191d;\n"
    append css "  --muted: #5f6773;\n"
    append css "  --ac: #fe2c55;\n"
    append css "  --buehne: #0e1420;\n"
    append css "  --buehne-line: #1d2739;\n"
    append css "  color-scheme: light;\n"
    append css "}\n\n"

    # Media Query für dunkles Design
    append css "@media (prefers-color-scheme: dark) {\n"
    append css "  :root {\n"
    append css "    --bg: #0f1115;\n"
    append css "    --panel: #171a21;\n"
    append css "    --line: #262b36;\n"
    append css "    --text: #f2f4f8;\n"
    append css "    --muted: #9aa3b2;\n"
    append css "    color-scheme: dark;\n"
    append css "  }\n"
    append css "}\n\n"

    # Allgemeine Box-Sizing Regel
    append css "* {\n"
    append css "  box-sizing: border-box;\n"
    append css "}\n\n"

    # Body-Stil
    append css "body {\n"
    append css "  margin: 0;\n"
    append css "  background: var(--bg);\n"
    append css "  color: var(--text);\n"
    append css "  font: 15px/1.55 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif;\n"
    append css "}\n\n"

    # Wrap Container
    append css ".wrap {\n"
    append css "  max-width: 1240px;\n"
    append css "  margin: 0 auto;\n"
    append css "  padding: 34px 22px 60px;\n"
    append css "}\n\n"

    # Technik Text
    append css ".technik {\n"
    append css "  font-size: 12px;\n"
    append css "  font-weight: 700;\n"
    append css "  letter-spacing: .1em;\n"
    append css "  text-transform: uppercase;\n"
    append css "  color: var(--ac);\n"
    append css "  margin: 0 0 10px;\n"
    append css "}\n\n"

    # Überschrift H1
    append css "h1 {\n"
    append css "  font-size: clamp(30px, 5vw, 52px);\n"
    append css "  line-height: 1.05;\n"
    append css "  margin: 0 0 14px;\n"
    append css "  letter-spacing: -.03em;\n"
    append css "}\n\n"

    # Lede Text
    append css ".lede {\n"
    append css "  font-size: 16.5px;\n"
    append css "  color: var(--muted);\n"
    append css "  max-width: 62ch;\n"
    append css "  margin: 0 0 26px;\n"
    append css "}\n\n"

    # Grid Layout
    append css ".raster {\n"
    append css "  display: grid;\n"
    append css "  grid-template-columns: minmax(0, 1fr) 288px;\n"
    append css "  gap: 18px;\n"
    append css "  align-items: start;\n"
    append css "}\n\n"

    # Media Query für kleinere Bildschirme
    append css "@media (max-width: 880px) {\n"
    append css "  .raster {\n"
    append css "    grid-template-columns: 1fr;\n"
    append css "  }\n"
    append css "}\n\n"

    # Bühnenbereich
    append css ".buehne {\n"
    append css "  position: relative;\n"
    append css "  background: var(--buehne);\n"
    append css "  border-radius: 14px;\n"
    append css "  overflow: hidden;\n"
    append css "  min-height: 520px;\n"
    append css "  aspect-ratio: 16/11;\n"
    append css "}\n\n"

    # Canvas im Bühnenbereich
    append css ".buehne canvas {\n"
    append css "  display: block;\n"
    append css "  width: 100%;\n"
    append css "  height: 100%;\n"
    append css "}\n\n"

    # Button-Bereich
    append css ".knoepfe {\n"
    append css "  position: absolute;\n"
    append css "  top: 14px;\n"
    append css "  right: 14px;\n"
    append css "  display: flex;\n"
    append css "  gap: 8px;\n"
    append css "  z-index: 2;\n"
    append css "}\n\n"

    # Buttons allgemein
    append css "button {\n"
    append css "  font: inherit;\n"
    append css "  font-size: 14px;\n"
    append css "  font-weight: 650;\n"
    append css "  padding: 9px 14px;\n"
    append css "  border-radius: 9px;\n"
    append css "  border: 1px solid var(--line);\n"
    append css "  background: var(--panel);\n"
    append css "  color: var(--text);\n"
    append css "  cursor: pointer;\n"
    append css "}\n\n"

    # Hover-Effekt für Buttons
    append css "button:hover {\n"
    append css "  border-color: var(--ac);\n"
    append css "}\n\n"

    # Aktiver Button
    append css "button[aria-pressed=\"true\"] {\n"
    append css "  background: var(--ac);\n"
    append css "  border-color: var(--ac);\n"
    append css "  color: #fff;\n"
    append css "}\n\n"

    # Kartencontainer
    append css ".karte {\n"
    append css "  background: var(--panel);\n"
    append css "  border: 1px solid var(--line);\n"
    append css "  border-radius: 14px;\n"
    append css "  padding: 20px;\n"
    append css "}\n\n"

    # Überschrift H2 in Karte
    append css ".karte h2 {\n"
    append css "  font-size: 11px;\n"
    append css "  font-weight: 700;\n"
    append css "  letter-spacing: .09em;\n"
    append css "  text-transform: uppercase;\n"
    append css "  color: var(--muted);\n"
    append css "  margin: 0 0 12px;\n"
    append css "}\n\n"

    # Überschrift H3 in Karte
    append css ".karte h3 {\n"
    append css "  font-size: 23px;\n"
    append css "  margin: 0 0 4px;\n"
    append css "  letter-spacing: -.02em;\n"
    append css "}\n\n"

    # Subtitle in Karte
    append css ".karte .sub {\n"
    append css "  color: var(--muted);\n"
    append css "  margin: 0 0 18px;\n"
    append css "  font-size: 14.5px;\n"
    append css "}\n\n"

    # Felder in Karte
    append css ".feld {\n"
    append css "  border-top: 1px solid var(--line);\n"
    append css "  padding: 12px 0 0;\n"
    append css "  margin: 0 0 12px;\n"
    append css "}\n\n"

    # Beschreibungsbereich
    append css ".feld dt {\n"
    append css "  font-size: 11px;\n"
    append css "  font-weight: 700;\n"
    append css "  letter-spacing: .08em;\n"
    append css "  text-transform: uppercase;\n"
    append css "  color: var(--muted);\n"
    append css "  margin: 0 0 3px;\n"
    append css "}\n\n"

    # Datenwert
    append css ".feld dd {\n"
    append css "  margin: 0;\n"
    append css "  font-weight: 650;\n"
    append css "}\n\n"

    # Blätterfunktion
    append css ".blaettern {\n"
    append css "  display: flex;\n"
    append css "  gap: 8px;\n"
    append css "  margin-top: 16px;\n"
    append css "}\n\n"

    # Blätterbuttons
    append css ".blaettern button {\n"
    append css "  flex: 1;\n"
    append css "  text-align: center;\n"
    append css "  line-height: 1.25;\n"
    append css "  padding: 11px 8px;\n"
    append css "}\n\n"

    # Legende
    append css ".legende {\n"
    append css "  display: flex;\n"
    append css "  gap: 22px;\n"
    append css "  flex-wrap: wrap;\n"
    append css "  margin: 16px 0 0;\n"
    append css "  font-size: 13.5px;\n"
    append css "  color: var(--muted);\n"
    append css "}\n\n"

    # Legendenelemente
    append css ".legende span {\n"
    append css "  display: inline-flex;\n"
    append css "  align-items: center;\n"
    append css "  gap: 9px;\n"
    append css "}\n\n"

    # Trennstrich in Legende
    append css ".strich {\n"
    append css "  width: 30px;\n"
    append css "  height: 0;\n"
    append css "  border-top-width: 3px;\n"
    append css "  border-top-style: solid;\n"
    append css "  display: inline-block;\n"
    append css "}\n\n"

    # Fußbereich
    append css ".fuss {\n"
    append css "  margin: 14px 0 0;\n"
    append css "  font-size: 13px;\n"
    append css "  color: var(--muted);\n"
    append css "  max-width: 80ch;\n"
    append css "}\n\n"

    # Fehlermeldung
    append css ".fehler {\n"
    append css "  padding: 40px;\n"
    append css "  text-align: center;\n"
    append css "  color: var(--muted);\n"
    append css "}\n\n"

    # Links
    append css "a {\n"
    append css "  color: var(--ac);\n"
    append css "}\n"

    return $css
}

# Hauptprogramm
if {$argc != 1} {
    puts stderr "Verwendung: [info script] <ausgabedatei>"
    exit 1
}

set output_file [lindex $argv 0]
set css_content [generate_css]

# Schreibe CSS in Datei
if {[catch {open $output_file w} file_handle]} {
    puts stderr "Fehler beim Öffnen der Datei '$output_file': $file_handle"
    exit 1
}

puts -nonewline $file_handle $css_content
close $file_handle
