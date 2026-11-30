#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "1b45a7aaf445aaaeb4b4c77996549e48a478420b8b558de362e918a28ba18a99", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "tcl"}
# 1781743218784.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/1781743218784.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64", "source_sha256": "2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641", "target_language": "tcl"}
# 1781743218784.html — portiert nach css
# Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

proc generate_css {} {
    set css_content ""

    # Root variables
    append css_content ":root {\n"
    append css_content "  color-scheme: light;\n"
    append css_content "  --ink: #1b1c1f;\n"
    append css_content "  --muted: #6c6e75;\n"
    append css_content "  --faint: #9a9ca3;\n"
    append css_content "  --card: #fff;\n"
    append css_content "  --line: #e9eaee;\n"
    append css_content "  --accent: #5b5bd6;\n"
    append css_content "  --accent2: #7c5cff;\n"
    append css_content "  --ok: #22a06b;\n"
    append css_content "  --err: #e0533d;\n"
    append css_content "  --radius: 16px;\n"
    append css_content "  --shadow: 0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);\n"
    append css_content "}\n\n"

    # Universal selector
    append css_content "* {\n"
    append css_content "  box-sizing: border-box;\n"
    append css_content "}\n\n"

    # Body styles
    append css_content "body {\n"
    append css_content "  margin: 0;\n"
    append css_content "  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;\n"
    append css_content "  color: var(--ink);\n"
    append css_content "  min-height: 100vh;\n"
    append css_content "  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);\n"
    append css_content "  background-attachment: fixed;\n"
    append css_content "}\n\n"

    # Wrap class
    append css_content ".wrap {\n"
    append css_content "  max-width: 820px;\n"
    append css_content "  margin: 0 auto;\n"
    append css_content "  padding: 24px 18px 70px;\n"
    append css_content "}\n\n"

    # Brand class
    append css_content ".brand {\n"
    append css_content "  display: flex;\n"
    append css_content "  align-items: center;\n"
    append css_content "  gap: 12px;\n"
    append css_content "  margin-bottom: 4px;\n"
    append css_content "}\n\n"

    # Mark class
    append css_content ".mark {\n"
    append css_content "  width: 32px;\n"
    append css_content "  height: 32px;\n"
    append css_content "  border-radius: 9px;\n"
    append css_content "  background: linear-gradient(135deg,var(--accent),var(--accent2));\n"
    append css_content "  box-shadow: 0 4px 12px rgba(91,91,214,.35);\n"
    append css_content "  position: relative;\n"
    append css_content "  flex: 0 0 auto;\n"
    append css_content "}\n\n"

    # Mark after pseudo-element
    append css_content ".mark:after {\n"
    append css_content "  content: \"\";\n"
    append css_content "  position: absolute;\n"
    append css_content "  inset: 8px;\n"
    append css_content "  border-radius: 4px;\n"
    append css_content "  border: 2px solid rgba(255,255,255,.92);\n"
    append css_content "}\n\n"

    # H1 styles
    append css_content "h1 {\n"
    append css_content "  font-size: 21px;\n"
    append css_content "  margin: 0;\n"
    append css_content "  font-weight: 700;\n"
    append css_content "}\n\n"

    # Sub class
    append css_content ".sub {\n"
    append css_content "  color: var(--muted);\n"
    append css_content "  font-size: 13px;\n"
    append css_content "  margin: 2px 0 16px;\n"
    append css_content "}\n\n"

    # Card class
    append css_content ".card {\n"
    append css_content "  background: var(--card);\n"
    append css_content "  border: 1px solid var(--line);\n"
    append css_content "  border-radius: var(--radius);\n"
    append css_content "  box-shadow: var(--shadow);\n"
    append css_content "  padding: 16px;\n"
    append css_content "  margin-bottom: 14px;\n"
    append css_content "}\n\n"

    # Card h2 styles
    append css_content ".card h2 {\n"
    append css_content "  font-size: 14px;\n"
    append css_content "  margin: 0 0 10px;\n"
    append css_content "}\n\n"

    # Label.lab styles
    append css_content "label.lab {\n"
    append css_content "  display: block;\n"
    append css_content "  font-size: 12px;\n"
    append css_content "  font-weight: 600;\n"
    append css_content "  color: var(--muted);\n"
    append css_content "  margin: 8px 0 3px;\n"
    append css_content "}\n\n"

    # Input and textarea styles
    append css_content "input, textarea {\n"
    append css_content "  width: 100%;\n"
    append css_content "  font-size: 13px;\n"
    append css_content "  padding: 8px 10px;\n"
    append css_content "  border: 1px solid var(--line);\n"
    append css_content "  border-radius: 9px;\n"
    append css_content "  font-family: ui-monospace,Menlo,Consolas,monospace;\n"
    append css_content "  background: #fff;\n"
    append css_content "}\n\n"

    # Textarea specific styles
    append css_content "textarea {\n"
    append css_content "  min-height: 90px;\n"
    append css_content "  white-space: pre;\n"
    append css_content "  overflow: auto;\n"
    append css_content "}\n\n"

    # Row class
    append css_content ".row {\n"
    append css_content "  display: flex;\n"
    append css_content "  gap: 8px;\n"
    append css_content "  flex-wrap: wrap;\n"
    append css_content "  align-items: center;\n"
    append css_content "}\n\n"

    # Button styles
    append css_content ".btn {\n"
    append css_content "  font-size: 13px;\n"
    append css_content "  font-weight: 600;\n"
    append css_content "  padding: 8px 14px;\n"
    append css_content "  border: 1px solid var(--line);\n"
    append css_content "  border-radius: 10px;\n"
    append css_content "  background: #fff;\n"
    append css_content "  cursor: pointer;\n"
    append css_content "  box-shadow: var(--shadow);\n"
    append css_content "  transition: transform .1s;\n"
    append css_content "}\n\n"

    # Button hover state
    append css_content ".btn:hover {\n"
    append css_content "  transform: translateY(-1px);\n"
    append css_content "}\n\n"

    # Primary button
    append css_content ".btn.primary {\n"
    append css_content "  background: linear-gradient(135deg,var(--accent),var(--accent2));\n"
    append css_content "  color: #fff;\n"
    append css_content "  border-color: transparent;\n"
    append css_content "}\n\n"

    # Small button
    append css_content ".btn.sm {\n"
    append css_content "  padding: 5px 9px;\n"
    append css_content "  font-size: 12px;\n"
    append css_content "}\n\n"

    # Message styles
    append css_content ".msg {\n"
    append css_content "  font-size: 12px;\n"
    append css_content "  margin-left: 6px;\n"
    append css_content "}\n\n"

    # OK message
    append css_content ".msg.ok {\n"
    append css_content "  color: var(--ok);\n"
    append css_content "}\n\n"

    # Error message
    append css_content ".msg.err {\n"
    append css_content "  color: var(--err);\n"
    append css_content "}\n\n"

    # Provisioning styles
    append css_content ".prov {\n"
    append css_content "  border: 1px solid var(--line);\n"
    append css_content "  border-radius: 12px;\n"
    append css_content "  padding: 10px 12px;\n"
    append css_content "  margin-bottom: 10px;\n"
    append css_content "}\n\n"

    # Provisioning h3 styles
    append css_content ".prov h3 {\n"
    append css_content "  margin: 0 0 6px;\n"
    append css_content "  font-size: 13.5px;\n"
    append css_content "  display: flex;\n"
    append css_content "  align-items: center;\n"
    append css_content "  gap: 8px;\n"
    append css_content "}\n\n"

    # Key-value styles
    append css_content ".kv {\n"
    append css_content "  display: grid;\n"
    append css_content "  grid-template-columns: 180px 1fr auto;\n"
    append css_content "  gap: 6px;\n"
    append css_content "  margin: 4px 0;\n"
    append css_content "  align-items: center;\n"
    append css_content "}\n\n"

    # Key-value input styles
    append css_content ".kv input {\n"
    append css_content "  font-size: 12px;\n"
    append css_content "  padding: 5px 7px;\n"
    append css_content "}\n\n"

    # Key-value key styles
    append css_content ".kv .k {\n"
    append css_content "  color: var(--muted);\n"
    append css_content "  font-weight: 600;\n"
    append css_content "}\n\n"

    # Muted text
    append css_content ".muted {\n"
    append css_content "  color: var(--faint);\n"
    append css_content "  font-size: 13px;\n"
    append css_content "}\n\n"

    # Hidden elements
    append css_content ".hide {\n"
    append css_content "  display: none;\n"
    append css_content "}\n\n"

    # Footer styles
    append css_content ".foot {\n"
    append css_content "  color: var(--faint);\n"
    append css_content "  font-size: 11.5px;\n"
    append css_content "  text-align: center;\n"
    append css_content "  margin-top: 18px;\n"
    append css_content "  line-height: 1.5;\n"
    append css_content "}\n\n"

    # Link styles
    append css_content "a {\n"
    append css_content "  color: var(--accent);\n"
    append css_content "}\n"

    return $css_content
}

# Main execution
if {$argc != 1} {
    puts "Usage: $argv0 <output_file>"
    exit 1
}

set output_file [lindex $argv 0]
set css_content [generate_css]

# Write to file
set fh [open $output_file w]
puts -nonewline $fh $css_content
close $fh

puts "CSS file generated successfully: $output_file"
