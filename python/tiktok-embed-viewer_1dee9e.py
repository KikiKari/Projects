#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2b952e29246235e5b2dfec5c6789be7f6b45025a76d7baa90cc63a528297d202", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "python"}
# tiktok-embed-viewer.css — portiert nach python
# Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import sys
from pathlib import Path

def generate_css():
    """Generate the TikTok embed viewer CSS as a structured string."""
    
    # Root variables for dark theme
    root_vars = {
        '--bg': '#0f1115',
        '--card': '#171a21', 
        '--line': '#262b36',
        '--text': '#f2f4f8',
        '--muted': '#9aa3b2',
        '--accent': '#25f4ee',
        '--accent2': '#fe2c55',
        '--ok': '#22c55e',
        '--off': '#6b7280'
    }
    
    # Light theme overrides
    light_vars = {
        '--bg': '#f6f7f9',
        '--card': '#fff',
        '--line': '#e3e6ea',
        '--text': '#16191d',
        '--muted': '#6b7280'
    }
    
    css_parts = []
    
    # Header comments
    css_parts.append('/* abstraction-provenance: {"artifact_sha256": "bfde9f0eb82297708981cc80ed4b76c79832035e1a0b424619cf99b89f43d7a3", "source_sha256": "acf0fac539f0a8aaf291ce2cdb6ca15cda4a6a1087f02b8e0c2854bd81fa82b3", "target_language": "css"} */')
    css_parts.append('/* tiktok-embed-viewer.html — portiert nach css */')
    css_parts.append('/* Quelle: html, Projects@Telegram-Monitor:plugin/tiktok-embed-viewer.html */')
    css_parts.append('/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */')
    css_parts.append('')
    
    # Root styles
    root_style = ':root{\n'
    for var, value in root_vars.items():
        root_style += f'  {var}:{value}; '
    root_style += '\n  color-scheme: dark;\n}'
    css_parts.append(root_style)
    
    # Light theme media query
    light_style = '@media (prefers-color-scheme: light){\n'
    light_style += '  :root{ '
    for var, value in light_vars.items():
        light_style += f'{var}:{value}; '
    light_style += '}\n}'
    css_parts.append(light_style)
    
    # Universal styles
    css_parts.append('*{box-sizing:border-box}')
    
    # Body styles
    body_style = 'body{margin:0;background:var(--bg);color:var(--text);\n'
    body_style += '     font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}'
    css_parts.append(body_style)
    
    # Layout styles
    css_parts.append('.wrap{max-width:1120px;margin:0 auto;padding:16px}')
    
    # Header styles
    header_style = 'header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:14px}'
    css_parts.append(header_style)
    
    # Typography
    css_parts.append('h1{font-size:17px;margin:0;font-weight:650}')
    
    # Badge styles
    badge_base = '.badge{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:700;\n'
    badge_base += '       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}'
    css_parts.append(badge_base)
    
    css_parts.append('.badge.live{background:var(--accent2);color:#fff}')
    
    # Dot styles
    dot_style = '.badge .dot{width:7px;height:7px;border-radius:50%;background:currentColor}'
    css_parts.append(dot_style)
    
    css_parts.append('.badge.live .dot{animation:pulse 1.6s infinite}')
    
    # Animation
    css_parts.append('@keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}')
    
    # Form elements
    form_style = 'input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);\n'
    form_style += '                    background:var(--card);color:var(--text);padding:8px 11px}'
    css_parts.append(form_style)
    
    css_parts.append('button{cursor:pointer;font-weight:600}')
    css_parts.append('button.primary{background:var(--accent2);border-color:var(--accent2);color:#fff}')
    
    # Layout helpers
    css_parts.append('.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:12px}')
    
    # Grid layout
    grid_style = '.grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(260px,1fr);gap:14px}'
    css_parts.append(grid_style)
    
    # Grid responsive
    css_parts.append('@media (max-width:860px){ .grid{grid-template-columns:1fr} }')
    
    # Card styles
    card_style = '.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}'
    css_parts.append(card_style)
    
    # Player styles
    player_style = '.player{position:relative;width:100%;aspect-ratio:9/16;max-height:78vh;background:#000;\n'
    player_style += '        border-radius:12px;overflow:hidden;border:1px solid var(--line)}'
    css_parts.append(player_style)
    
    css_parts.append('.player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}')
    
    # Placeholder styles
    placeholder_style = '.placeholder{position:absolute;inset:0;display:flex;flex-direction:column;gap:8px;\n'
    placeholder_style += '             align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:24px}'
    css_parts.append(placeholder_style)
    
    # Headings
    css_parts.append('h2{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);\n   margin:0 0 8px;font-weight:600}')
    
    # Meta styles
    css_parts.append('.meta{color:var(--muted);font-size:13px}')
    
    # Stream styles
    stream_base = '.stream{display:flex;gap:10px;padding:7px 0;border-bottom:1px solid var(--line);font-size:13.5px}'
    css_parts.append(stream_base)
    
    css_parts.append('.stream:last-child{border-bottom:0}')
    
    # Stream child elements
    stream_children = '.stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}\n'
    stream_children += '.stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\n'
    stream_children += '.stream.now{color:var(--accent2);font-weight:600}'
    css_parts.append(stream_children)
    
    # Note styles
    note_style = '.note{font-size:12.5px;color:var(--muted);margin-top:10px;line-height:1.45}'
    css_parts.append(note_style)
    
    # Links
    css_parts.append('a{color:var(--accent2)} a:hover{text-decoration:underline}')
    
    # Error styles
    err_style = '.err{background:#3a1d22;border:1px solid #5c2a33;color:#ffb4c0;padding:9px 12px;\n'
    err_style += '     border-radius:8px;font-size:13px;margin-bottom:10px}'
    css_parts.append(err_style)
    
    # Error light theme
    err_light = '@media (prefers-color-scheme: light){ .err{background:#fdeceb;border-color:#f5c6c2;color:#b91c1c} }'
    css_parts.append(err_light)
    
    return '\n'.join(css_parts)

def main():
    """Main function to write CSS to file or stdout."""
    if len(sys.argv) > 1:
        output_path = Path(sys.argv[1])
        output_path.write_text(generate_css(), encoding='utf-8')
    else:
        print(generate_css())

if __name__ == '__main__':
    main()
