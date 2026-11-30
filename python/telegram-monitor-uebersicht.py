#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "8c62473d4bff33ba0190c39098fc0d2bdeac7100010c3e3e9c8728e8749e9975", "source_sha256": "85c10749ac4985dfb3dc810211a5e3ccc7a7f2467f05476cc255a24ddf0989a8", "target_language": "python"}
# telegram-monitor-uebersicht.css — portiert nach python
# Quelle: css, Projects@abstractions:css/telegram-monitor-uebersicht.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# telegram-monitor-uebersicht.css.py

import sys
import os

def generate_css():
    """Generates the CSS content for telegram-monitor-uebersicht"""
    
    # Define CSS variables and rules as data structures
    css_variables = {
        'bg': '#ffffff',
        'soft': '#f6f7f9', 
        'line': '#e3e6ea',
        'text': '#16191d',
        'muted': '#6b7280',
        'accent': '#2481cc',
        'accent-soft': '#e8f2fb',
        'discord': '#5865f2',
        'discord-soft': '#eceefe',
        'ok': '#15803d',
        'ok-soft': '#e7f6ec',
        'err': '#b91c1c',
        'err-soft': '#fdeceb',
        'warn': '#b45309',
        'warn-soft': '#fdf3e3'
    }
    
    # Build the :root rule
    root_rule = ":root {\n"
    for var_name, var_value in css_variables.items():
        root_rule += f"  --{var_name}: {var_value};\n"
    root_rule += "  color-scheme: light;\n}\n\n"
    
    # Build other CSS rules
    css_rules = []
    
    # Universal selector
    css_rules.append("* { box-sizing: border-box; }\n")
    
    # Body
    css_rules.append("body { margin: 0; background: var(--bg); color: var(--text);\n"
                     "     font: 15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif; }\n")
    
    # Wrap
    css_rules.append(".wrap { max-width: 940px; margin: 0 auto; padding: 4px 2px 40px; }\n")
    
    # Headings
    css_rules.append("h1 { font-size: 20px; margin: 0 0 4px; }\n")
    css_rules.append("h2 { font-size: 14px; margin: 26px 0 10px; text-transform: uppercase; letter-spacing: .05em;\n"
                     "   color: var(--muted); font-weight: 650; }\n")
    
    # Sub
    css_rules.append(".sub { color: var(--muted); font-size: 13px; margin: 0 0 12px; }\n")
    
    # Bar
    css_rules.append(".bar { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; margin: 12px 0 6px; }\n")
    
    # Form elements
    css_rules.append("select, input { font: inherit; border: 1px solid var(--line); border-radius: 8px; padding: 7px 10px;\n"
                     "             background: var(--bg); color: var(--text); }\n")
    css_rules.append("button { font: inherit; font-weight: 600; border: 1px solid var(--line); background: var(--bg);\n"
                     "       color: var(--text); border-radius: 8px; padding: 7px 13px; cursor: pointer; }\n")
    css_rules.append("button.primary { background: var(--accent); border-color: var(--accent); color: #fff; }\n")
    css_rules.append("button:disabled { opacity: .55; cursor: default; }\n")
    
    # Live
    css_rules.append(".live { display: inline-flex; align-items: center; gap: 7px; font-size: 12.5px; color: var(--muted);\n"
                     "      font-weight: 600; }\n")
    
    # Dot animations
    css_rules.append(".dot { width: 9px; height: 9px; border-radius: 50%; background: var(--ok);\n"
                     "     animation: pulse 1.8s infinite; }\n")
    css_rules.append(".dot.paused { background: var(--muted); animation: none; }\n")
    css_rules.append(".dot.err { background: var(--err); animation: none; }\n")
    css_rules.append("@keyframes pulse { 0%, 100% { opacity: 1; } 50% { opacity: .3; } }\n")
    
    # Chips
    css_rules.append(".chips { display: flex; gap: 6px; flex-wrap: wrap; margin: 8px 0 4px; }\n")
    css_rules.append(".chip { font-size: 11.5px; padding: 3px 9px; border-radius: 99px; background: var(--ok-soft);\n"
                     "      color: var(--ok); font-weight: 650; }\n")
    css_rules.append(".chip.off { background: var(--soft); color: var(--muted); }\n")
    css_rules.append(".chip.mode { background: var(--accent-soft); color: var(--accent); }\n")
    css_rules.append(".chip.warn { background: var(--warn-soft); color: var(--warn); }\n")
    
    # Card components
    css_rules.append(".card { border: 1px solid var(--line); border-radius: 12px; padding: 14px 16px; margin-bottom: 10px; }\n")
    css_rules.append(".head { display: flex; gap: 11px; align-items: flex-start; }\n")
    css_rules.append(".avatar { width: 38px; height: 38px; border-radius: 50%; object-fit: cover; background: var(--soft); flex: none; }\n")
    css_rules.append(".title { font-weight: 650; font-size: 15px; display: flex; gap: 7px; align-items: center; flex-wrap: wrap; }\n")
    css_rules.append(".meta { color: var(--muted); font-size: 12.5px; margin-top: 2px; }\n")
    css_rules.append(".desc { font-size: 13.5px; margin-top: 7px; white-space: pre-wrap; }\n")
    
    # Tags
    css_rules.append(".tag { font-size: 11px; padding: 2px 7px; border-radius: 5px; background: var(--soft);\n"
                     "     color: var(--muted); font-weight: 650; }\n")
    css_rules.append(".tag.tg { background: var(--accent-soft); color: var(--accent); }\n")
    css_rules.append(".tag.dc { background: var(--discord-soft); color: var(--discord); }\n")
    css_rules.append(".tag.ok { background: var(--ok-soft); color: var(--ok); }\n")
    css_rules.append(".tag.no { background: var(--err-soft); color: var(--err); }\n")
    
    # Score
    css_rules.append(".score { font-variant-numeric: tabular-nums; font-size: 11.5px; color: var(--muted);\n"
                     "       border: 1px solid var(--line); border-radius: 5px; padding: 1px 6px; }\n")
    
    # Stream
    css_rules.append(".stream { max-height: 430px; overflow: auto; border: 1px solid var(--line); border-radius: 10px;\n"
                     "        padding: 4px 12px; margin-top: 11px; background: var(--soft); }\n")
    
    # Post
    css_rules.append(".post { border-left: 3px solid var(--accent-soft); padding: 6px 0 6px 11px; margin: 9px 0;\n"
                     "      background: var(--bg); border-radius: 0 6px 6px 0; padding-right: 8px; }\n")
    css_rules.append(".post.fresh { border-left-color: var(--ok); background: #f3fbf5; }\n")
    
    # Post elements
    css_rules.append(".when { color: var(--muted); font-size: 12px; }\n")
    css_rules.append(".txt { font-size: 13.5px; white-space: pre-wrap; margin-top: 3px; word-break: break-word; }\n")
    css_rules.append(".reac { font-size: 12px; color: var(--muted); margin-top: 4px; }\n")
    
    # New badge
    css_rules.append(".new-badge { background: var(--ok); color: #fff; font-size: 10.5px; font-weight: 700;\n"
                     "           padding: 1px 6px; border-radius: 4px; margin-left: 6px; }\n")
    
    # Empty state
    css_rules.append(".empty { color: var(--muted); border: 1px dashed var(--line); border-radius: 10px;\n"
                     "       padding: 16px; text-align: center; font-size: 13.5px; }\n")
    
    # Error box
    css_rules.append(".errbox { background: var(--err-soft); border: 1px solid #f5c6c2; color: var(--err);\n"
                     "        padding: 9px 12px; border-radius: 8px; font-size: 13px; margin-top: 8px; }\n")
    
    # Note
    css_rules.append(".note { background: var(--soft); border: 1px solid var(--line); border-radius: 10px;\n"
                     "      padding: 12px 14px; font-size: 13.5px; color: var(--muted); margin-top: 18px; }\n")
    css_rules.append(".note b { color: var(--text); }\n")
    
    # Code
    css_rules.append("code { background: var(--soft); padding: 1px 5px; border-radius: 4px; font-size: 12.5px;\n"
                     "     font-family: ui-monospace,SFMono-Regular,Menlo,monospace; }\n")
    
    # Links
    css_rules.append("a { color: var(--accent); text-decoration: none; } a:hover { text-decoration: underline; }\n")
    
    # Details/Summary
    css_rules.append("details { margin-top: 20px; border: 1px solid var(--line); border-radius: 12px; padding: 12px 14px; }\n")
    css_rules.append("summary { cursor: pointer; font-weight: 650; font-size: 14px; }\n")
    
    # Combine all parts
    css_content = "/* abstraction-provenance: {\"artifact_sha256\": \"5b8cfaaba77e653e13e5534372bd3b6fd0149728a758265aafaff7c082e0de88\", \"source_sha256\": \"bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4\", \"target_language\": \"css\"} */\n"
    css_content += "/* telegram-monitor-uebersicht.html — portiert nach css */\n"
    css_content += "/* Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html */\n"
    css_content += "/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */\n\n"
    
    css_content += root_rule
    
    for rule in css_rules:
        css_content += rule
        
    return css_content

def write_css_to_file(filename):
    """Write the generated CSS to a file"""
    css_content = generate_css()
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(css_content)

def main():
    """Main function to handle command line arguments"""
    if len(sys.argv) != 2:
        print("Usage: python telegram-monitor-uebersicht.css.py <output-file>")
        sys.exit(1)
    
    output_file = sys.argv[1]
    write_css_to_file(output_file)
    print(f"CSS file written to {output_file}")

if __name__ == "__main__":
    main()
