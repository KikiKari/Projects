#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "0fd541fc9ab22c3509a5f5f2662557ea7943973de2cc6c3d6ba9d1b2cc88de0a", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "python"}
# viewer.css — portiert nach python
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

"""
Generate viewer.css from a structured representation and write it to a file.
This program creates the CSS content programmatically, not as a static string.
"""

import sys
from pathlib import Path


def generate_css() -> str:
    """Generate the CSS content as a structured string."""
    
    # Define CSS rules as structured data
    root_vars_dark = {
        "--bg": "#0f1115",
        "--card": "#171a21",
        "--line": "#262b36",
        "--text": "#f2f4f8",
        "--muted": "#9aa3b2",
        "--tt": "#fe2c55",
        "--ok": "#22c55e",
        "--warn": "#f59e0b",
    }
    
    root_vars_light = {
        "--bg": "#f6f7f9",
        "--card": "#fff",
        "--line": "#e3e6ea",
        "--text": "#16191d",
        "--muted": "#6b7280",
    }
    
    rules = []
    
    # Root variables (dark mode)
    rules.append(":root {")
    for key, value in root_vars_dark.items():
        rules.append(f"  {key}: {value};")
    rules.append("  color-scheme: dark;")
    rules.append("}")
    
    # Light mode media query
    rules.append("@media (prefers-color-scheme: light) {")
    rules.append("  :root {")
    for key, value in root_vars_light.items():
        rules.append(f"    {key}: {value};")
    rules.append("  }")
    rules.append("}")
    
    # Basic resets and base styles
    rules.extend([
        "* {",
        "  box-sizing: border-box;",
        "}",
        "",
        "body {",
        "  margin: 0;",
        "  background: var(--bg);",
        "  color: var(--text);",
        '  font: 15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;',
        "}",
        "",
        ".wrap {",
        "  max-width: 1180px;",
        "  margin: 0 auto;",
        "  padding: 16px;",
        "}",
        "",
        "header {",
        "  display: flex;",
        "  gap: 12px;",
        "  align-items: center;",
        "  flex-wrap: wrap;",
        "  margin-bottom: 12px;",
        "}",
        "",
        "h1 {",
        "  font-size: 17px;",
        "  margin: 0;",
        "  font-weight: 650;",
        "}",
        "",
        ".badge {",
        "  display: inline-flex;",
        "  align-items: center;",
        "  gap: 6px;",
        "  font-size: 11.5px;",
        "  font-weight: 700;",
        "  padding: 3px 10px;",
        "  border-radius: 99px;",
        "  background: #2a2f3a;",
        "  color: var(--muted);",
        "}",
        "",
        ".badge.live {",
        "  background: var(--tt);",
        "  color: #fff;",
        "}",
        "",
        ".badge .dot {",
        "  width: 6px;",
        "  height: 6px;",
        "  border-radius: 50%;",
        "  background: currentColor;",
        "}",
        "",
        ".badge.live .dot {",
        "  animation: pulse 1.6s infinite;",
        "}",
        "",
        "@keyframes pulse {",
        "  0%, 100% {",
        "    opacity: 1;",
        "  }",
        "  50% {",
        "    opacity: .25;",
        "  }",
        "}",
        "",
        "input, select, button {",
        "  font: inherit;",
        "  border-radius: 8px;",
        "  border: 1px solid var(--line);",
        "  background: var(--card);",
        "  color: var(--text);",
        "  padding: 9px 12px;",
        "}",
        "",
        "input {",
        "  min-width: 220px;",
        "}",
        "",
        "button {",
        "  cursor: pointer;",
        "  font-weight: 600;",
        "}",
        "",
        "button.primary {",
        "  background: var(--tt);",
        "  border-color: var(--tt);",
        "  color: #fff;",
        "}",
        "",
        ".row {",
        "  display: flex;",
        "  gap: 8px;",
        "  flex-wrap: wrap;",
        "  align-items: center;",
        "  margin-bottom: 10px;",
        "}",
        "",
        ".grid {",
        "  display: grid;",
        "  grid-template-columns: minmax(0, 2fr) minmax(280px, 1fr);",
        "  gap: 14px;",
        "}",
        "",
        "@media (max-width: 900px) {",
        "  .grid {",
        "    grid-template-columns: 1fr;",
        "  }",
        "}",
        "",
        ".card {",
        "  background: var(--card);",
        "  border: 1px solid var(--line);",
        "  border-radius: 12px;",
        "  padding: 14px;",
        "}",
        "",
        ".player {",
        "  position: relative;",
        "  width: 100%;",
        "  aspect-ratio: 9/16;",
        "  max-height: 80vh;",
        "  background: #000;",
        "  border-radius: 12px;",
        "  overflow: hidden;",
        "  border: 1px solid var(--line);",
        "}",
        "",
        ".player iframe {",
        "  position: absolute;",
        "  inset: 0;",
        "  width: 100%;",
        "  height: 100%;",
        "  border: 0;",
        "}",
        "",
        ".ph {",
        "  position: absolute;",
        "  inset: 0;",
        "  display: flex;",
        "  flex-direction: column;",
        "  gap: 10px;",
        "  align-items: center;",
        "  justify-content: center;",
        "  color: var(--muted);",
        "  text-align: center;",
        "  padding: 26px;",
        "}",
        "",
        "h2 {",
        "  font-size: 11.5px;",
        "  text-transform: uppercase;",
        "  letter-spacing: .05em;",
        "  color: var(--muted);",
        "  margin: 0 0 8px;",
        "  font-weight: 650;",
        "}",
        "",
        ".meta {",
        "  color: var(--muted);",
        "  font-size: 13px;",
        "}",
        "",
        ".strong {",
        "  color: var(--text);",
        "  font-weight: 600;",
        "}",
        "",
        ".stream {",
        "  display: flex;",
        "  gap: 10px;",
        "  padding: 6px 0;",
        "  border-bottom: 1px solid var(--line);",
        "  font-size: 13px;",
        "}",
        "",
        ".stream:last-child {",
        "  border-bottom: 0;",
        "}",
        "",
        ".stream .when {",
        "  color: var(--muted);",
        "  white-space: nowrap;",
        "  font-variant-numeric: tabular-nums;",
        "}",
        "",
        ".stream .t {",
        "  flex: 1;",
        "  min-width: 0;",
        "  overflow: hidden;",
        "  text-overflow: ellipsis;",
        "  white-space: nowrap;",
        "}",
        "",
        ".stream.now {",
        "  color: var(--tt);",
        "  font-weight: 650;",
        "}",
        "",
        ".hint {",
        "  font-size: 12.5px;",
        "  color: var(--muted);",
        "  line-height: 1.45;",
        "  margin-top: 10px;",
        "}",
        "",
        "a {",
        "  color: var(--tt);",
        "}",
        "",
        "a:hover {",
        "  text-decoration: underline;",
        "}",
        "",
        "code {",
        "  background: rgba(127, 127, 127, .15);",
        "  padding: 1px 5px;",
        "  border-radius: 4px;",
        "  font-size: 12.5px;",
        "  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;",
        "}",
    ])
    
    return "\n".join(rules)


def main():
    if len(sys.argv) != 2:
        print("Usage: generate_viewer_css.py <output_file>", file=sys.stderr)
        sys.exit(1)
    
    output_path = Path(sys.argv[1])
    
    # Generate CSS content
    css_content = generate_css()
    
    # Write to file
    output_path.write_text(css_content, encoding="utf-8")
    print(f"CSS written to {output_path}")


if __name__ == "__main__":
    main()
