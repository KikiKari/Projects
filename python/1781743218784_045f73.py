#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "015d381d7d5669e31b64d8b501f7ee69c40d77cea16b20176d0c3b422205a27a", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "python"}
# 1781743218784.css — portiert nach python
# Quelle: css, Projects@abstractions:css/1781743218784.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import sys

def generate_css():
    """Generate the CSS content as a string."""
    css_parts = []
    
    # Root variables
    css_parts.append(":root {")
    css_parts.append("  color-scheme: light;")
    css_parts.append("  --ink: #1b1c1f;")
    css_parts.append("  --muted: #6c6e75;")
    css_parts.append("  --faint: #9a9ca3;")
    css_parts.append("  --card: #fff;")
    css_parts.append("  --line: #e9eaee;")
    css_parts.append("  --accent: #5b5bd6;")
    css_parts.append("  --accent2: #7c5cff;")
    css_parts.append("  --ok: #22a06b;")
    css_parts.append("  --err: #e0533d;")
    css_parts.append("  --radius: 16px;")
    css_parts.append("  --shadow: 0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);")
    css_parts.append("}")
    
    # Universal selector
    css_parts.append("* {")
    css_parts.append("  box-sizing: border-box;")
    css_parts.append("}")
    
    # Body styles
    css_parts.append("body {")
    css_parts.append("  margin: 0;")
    css_parts.append("  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;")
    css_parts.append("  color: var(--ink);")
    css_parts.append("  min-height: 100vh;")
    css_parts.append("  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);")
    css_parts.append("  background-attachment: fixed;")
    css_parts.append("}")
    
    # Wrap container
    css_parts.append(".wrap {")
    css_parts.append("  max-width: 820px;")
    css_parts.append("  margin: 0 auto;")
    css_parts.append("  padding: 24px 18px 70px;")
    css_parts.append("}")
    
    # Brand styling
    css_parts.append(".brand {")
    css_parts.append("  display: flex;")
    css_parts.append("  align-items: center;")
    css_parts.append("  gap: 12px;")
    css_parts.append("  margin-bottom: 4px;")
    css_parts.append("}")
    
    # Mark element
    css_parts.append(".mark {")
    css_parts.append("  width: 32px;")
    css_parts.append("  height: 32px;")
    css_parts.append("  border-radius: 9px;")
    css_parts.append("  background: linear-gradient(135deg,var(--accent),var(--accent2));")
    css_parts.append("  box-shadow: 0 4px 12px rgba(91,91,214,.35);")
    css_parts.append("  position: relative;")
    css_parts.append("  flex: 0 0 auto;")
    css_parts.append("}")
    
    css_parts.append(".mark:after {")
    css_parts.append("  content: \"\";")
    css_parts.append("  position: absolute;")
    css_parts.append("  inset: 8px;")
    css_parts.append("  border-radius: 4px;")
    css_parts.append("  border: 2px solid rgba(255,255,255,.92);")
    css_parts.append("}")
    
    # Headings
    css_parts.append("h1 {")
    css_parts.append("  font-size: 21px;")
    css_parts.append("  margin: 0;")
    css_parts.append("  font-weight: 700;")
    css_parts.append("}")
    
    css_parts.append(".sub {")
    css_parts.append("  color: var(--muted);")
    css_parts.append("  font-size: 13px;")
    css_parts.append("  margin: 2px 0 16px;")
    css_parts.append("}")
    
    # Card component
    css_parts.append(".card {")
    css_parts.append("  background: var(--card);")
    css_parts.append("  border: 1px solid var(--line);")
    css_parts.append("  border-radius: var(--radius);")
    css_parts.append("  box-shadow: var(--shadow);")
    css_parts.append("  padding: 16px;")
    css_parts.append("  margin-bottom: 14px;")
    css_parts.append("}")
    
    css_parts.append(".card h2 {")
    css_parts.append("  font-size: 14px;")
    css_parts.append("  margin: 0 0 10px;")
    css_parts.append("}")
    
    # Labels
    css_parts.append("label.lab {")
    css_parts.append("  display: block;")
    css_parts.append("  font-size: 12px;")
    css_parts.append("  font-weight: 600;")
    css_parts.append("  color: var(--muted);")
    css_parts.append("  margin: 8px 0 3px;")
    css_parts.append("}")
    
    # Inputs and textareas
    css_parts.append("input, textarea {")
    css_parts.append("  width: 100%;")
    css_parts.append("  font-size: 13px;")
    css_parts.append("  padding: 8px 10px;")
    css_parts.append("  border: 1px solid var(--line);")
    css_parts.append("  border-radius: 9px;")
    css_parts.append("  font-family: ui-monospace,Menlo,Consolas,monospace;")
    css_parts.append("  background: #fff;")
    css_parts.append("}")
    
    css_parts.append("textarea {")
    css_parts.append("  min-height: 90px;")
    css_parts.append("  white-space: pre;")
    css_parts.append("  overflow: auto;")
    css_parts.append("}")
    
    # Row layout
    css_parts.append(".row {")
    css_parts.append("  display: flex;")
    css_parts.append("  gap: 8px;")
    css_parts.append("  flex-wrap: wrap;")
    css_parts.append("  align-items: center;")
    css_parts.append("}")
    
    # Buttons
    css_parts.append(".btn {")
    css_parts.append("  font-size: 13px;")
    css_parts.append("  font-weight: 600;")
    css_parts.append("  padding: 8px 14px;")
    css_parts.append("  border: 1px solid var(--line);")
    css_parts.append("  border-radius: 10px;")
    css_parts.append("  background: #fff;")
    css_parts.append("  cursor: pointer;")
    css_parts.append("  box-shadow: var(--shadow);")
    css_parts.append("  transition: transform .1s;")
    css_parts.append("}")
    
    css_parts.append(".btn:hover {")
    css_parts.append("  transform: translateY(-1px);")
    css_parts.append("}")
    
    css_parts.append(".btn.primary {")
    css_parts.append("  background: linear-gradient(135deg,var(--accent),var(--accent2));")
    css_parts.append("  color: #fff;")
    css_parts.append("  border-color: transparent;")
    css_parts.append("}")
    
    css_parts.append(".btn.sm {")
    css_parts.append("  padding: 5px 9px;")
    css_parts.append("  font-size: 12px;")
    css_parts.append("}")
    
    # Messages
    css_parts.append(".msg {")
    css_parts.append("  font-size: 12px;")
    css_parts.append("  margin-left: 6px;")
    css_parts.append("}")
    
    css_parts.append(".msg.ok {")
    css_parts.append("  color: var(--ok);")
    css_parts.append("}")
    
    css_parts.append(".msg.err {")
    css_parts.append("  color: var(--err);")
    css_parts.append("}")
    
    # Provenance section
    css_parts.append(".prov {")
    css_parts.append("  border: 1px solid var(--line);")
    css_parts.append("  border-radius: 12px;")
    css_parts.append("  padding: 10px 12px;")
    css_parts.append("  margin-bottom: 10px;")
    css_parts.append("}")
    
    css_parts.append(".prov h3 {")
    css_parts.append("  margin: 0 0 6px;")
    css_parts.append("  font-size: 13.5px;")
    css_parts.append("  display: flex;")
    css_parts.append("  align-items: center;")
    css_parts.append("  gap: 8px;")
    css_parts.append("}")
    
    # Key-value pairs
    css_parts.append(".kv {")
    css_parts.append("  display: grid;")
    css_parts.append("  grid-template-columns: 180px 1fr auto;")
    css_parts.append("  gap: 6px;")
    css_parts.append("  margin: 4px 0;")
    css_parts.append("  align-items: center;")
    css_parts.append("}")
    
    css_parts.append(".kv input {")
    css_parts.append("  font-size: 12px;")
    css_parts.append("  padding: 5px 7px;")
    css_parts.append("}")
    
    css_parts.append(".kv .k {")
    css_parts.append("  color: var(--muted);")
    css_parts.append("  font-weight: 600;")
    css_parts.append("}")
    
    # Muted text
    css_parts.append(".muted {")
    css_parts.append("  color: var(--faint);")
    css_parts.append("  font-size: 13px;")
    css_parts.append("}")
    
    # Hidden elements
    css_parts.append(".hide {")
    css_parts.append("  display: none;")
    css_parts.append("}")
    
    # Footer
    css_parts.append(".foot {")
    css_parts.append("  color: var(--faint);")
    css_parts.append("  font-size: 11.5px;")
    css_parts.append("  text-align: center;")
    css_parts.append("  margin-top: 18px;")
    css_parts.append("  line-height: 1.5;")
    css_parts.append("}")
    
    # Links
    css_parts.append("a {")
    css_parts.append("  color: var(--accent);")
    css_parts.append("}")
    
    return "\n".join(css_parts)

def write_css_to_file(filename):
    """Write the generated CSS to a file."""
    css_content = generate_css()
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(css_content)

def main():
    """Main function to generate CSS and write to file if argument provided."""
    # Add comments at the beginning
    header_comments = [
        "/* abstraction-provenance: {\"artifact_sha256\": \"0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64\", \"source_sha256\": \"2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641\", \"target_language\": \"css\"} */",
        "/* 1781743218784.html — portiert nach css */",
        "/* Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html */",
        "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */",
        ""
    ]
    
    if len(sys.argv) > 1:
        filename = sys.argv[1]
        # Write header comments and CSS content to file
        with open(filename, 'w', encoding='utf-8') as f:
            for comment in header_comments[:-1]:  # Exclude last empty string
                f.write(comment + '\n')
            f.write(generate_css())
    else:
        # Print header comments and CSS content to stdout
        for comment in header_comments:
            print(comment)
        print(generate_css())

if __name__ == "__main__":
    main()
