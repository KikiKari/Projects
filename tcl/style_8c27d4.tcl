#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "804858fed068d65b93a0a2c600537f4ce4849968b7067e53297a9af28f63aca8", "source_sha256": "8c27d4100abf548d397238253c635c8516dc1bf3a1f72639a0d8228e949fcbbd", "target_language": "tcl"}
# style.css — portiert nach tcl
# Quelle: css, Projects@Vision-Check:Vision-Check/app/css/style.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# ═══════════════════════════════════════════════════════════
# Vision-Check — Design System
# Dark-Tech Theme | Analyse-Board Layout
# ═══════════════════════════════════════════════════════════

proc generate_css {} {
    set css ""

    # :root variables
    append css ":root {\n"
    append css "  /* Farben */\n"
    append css "  --bg-deep:      #0a0f1e;\n"
    append css "  --bg-surface:   #111827;\n"
    append css "  --bg-card:      #1a2235;\n"
    append css "  --bg-hover:     #1f2d45;\n"
    append css "  --border:       rgba(99, 179, 237, 0.15);\n"
    append css "  --border-glow:  rgba(99, 179, 237, 0.4);\n\n"
    
    append css "  --accent:       #63b3ed;\n"
    append css "  --accent-2:     #4fd1c5;\n"
    append css "  --accent-warn:  #fbd38d;\n"
    append css "  --accent-ok:    #68d391;\n"
    append css "  --accent-err:   #fc8181;\n\n"
    
    append css "  --text-primary: #e2e8f0;\n"
    append css "  --text-muted:   #718096;\n"
    append css "  --text-dim:     #4a5568;\n\n"
    
    append css "  /* Schicht-Farben */\n"
    append css "  --layer-0: #805ad5; /* iNaturalist */\n"
    append css "  --layer-1: #4fd1c5; /* TensorFlow lokal */\n"
    append css "  --layer-2: #fbd38d; /* Canvas Filter */\n"
    append css "  --layer-3-gpt:    #68d391;\n"
    append css "  --layer-3-gemini: #63b3ed;\n"
    append css "  --layer-3-claude: #fc8181;\n\n"
    
    append css "  /* Spacing */\n"
    append css "  --radius:  8px;\n"
    append css "  --radius-l: 14px;\n"
    append css "  --gap:     12px;\n"
    append css "}\n\n"

    # Reset & Basis
    append css "/* ── Reset & Basis ── */\n"
    append css "* { box-sizing: border-box; margin: 0; padding: 0; }\n"
    append css "*::before { box-sizing: border-box; margin: 0; padding: 0; }\n"
    append css "*::after { box-sizing: border-box; margin: 0; padding: 0; }\n\n"
    
    append css "html { height: 100%; background: var(--bg-deep); color: var(--text-primary); font-family: 'Inter', system-ui, -apple-system, sans-serif; font-size: 14px; line-height: 1.5; overflow: hidden; }\n"
    append css "body { height: 100%; background: var(--bg-deep); color: var(--text-primary); font-family: 'Inter', system-ui, -apple-system, sans-serif; font-size: 14px; line-height: 1.5; overflow: hidden; }\n\n"

    # Header
    append css "/* ── Header ── */\n"
    append css "#app-header { display: flex; align-items: center; justify-content: space-between; padding: 10px 16px; background: var(--bg-surface); border-bottom: 1px solid var(--border); height: 52px; flex-shrink: 0; z-index: 100; }\n\n"
    
    append css ".header-brand { display: flex; align-items: center; gap: 8px; }\n\n"
    
    append css ".header-brand svg { width: 28px; height: 28px; color: var(--accent); }\n\n"
    
    append css ".header-brand h1 { font-size: 16px; font-weight: 700; background: linear-gradient(90deg, var(--accent), var(--accent-2)); -webkit-background-clip: text; -webkit-text-fill-color: transparent; background-clip: text; }\n\n"
    
    append css ".header-controls { display: flex; align-items: center; gap: 8px; }\n\n"

    # App Layout
    append css "/* ── App Layout (Board) ── */\n"
    append css "#app { display: flex; flex-direction: column; height: 100vh; }\n\n"
    
    append css "#board { display: grid; grid-template-columns: 1fr 320px; grid-template-rows: 1fr auto; gap: var(--gap); padding: var(--gap); flex: 1; overflow: hidden; }\n\n"

    # Kamera-Panel
    append css "/* ── Kamera-Panel (links, groß) ── */\n"
    append css "#camera-panel { grid-column: 1; grid-row: 1; background: var(--bg-card); border: 1px solid var(--border); border-radius: var(--radius-l); display: flex; flex-direction: column; overflow: hidden; position: relative; }\n\n"
    
    append css ".panel-header { display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; border-bottom: 1px solid var(--border); background: var(--bg-surface); flex-shrink: 0; }\n\n"
    
    append css ".panel-title { font-size: 12px; font-weight: 600; text-transform: uppercase; letter-spacing: 0.08em; color: var(--text-muted); }\n\n"
    
    append css ".badge { display: inline-flex; align-items: center; gap: 4px; padding: 2px 8px; border-radius: 20px; font-size: 10px; font-weight: 600; text-transform: uppercase; }\n\n"
    
    append css ".badge-live { background: rgba(104, 211, 145, 0.15); color: var(--accent-ok); }\n"
    append css ".badge-idle { background: rgba(113, 128, 150, 0.15); color: var(--text-muted); }\n"
    append css ".badge-loading { background: rgba(251, 211, 141, 0.15); color: var(--accent-warn); }\n\n"

    # Kamera-Viewport
    append css "/* Kamera-Viewport */\n"
    append css "#camera-viewport { flex: 1; display: flex; align-items: center; justify-content: center; position: relative; background: #000; overflow: hidden; }\n\n"
    
    append css "#video { width: 100%; height: 100%; object-fit: contain; display: block; }\n\n"
    
    append css "#canvas-overlay { position: absolute; top: 0; left: 0; width: 100%; height: 100%; pointer-events: none; }\n\n"
    
    append css "#snap-canvas { display: none; }\n\n"

    # Zoom-Lupe
    append css "/* Zoom-Lupe */\n"
    append css "#pixel-loupe { position: absolute; bottom: 16px; right: 16px; width: 160px; height: 160px; border: 2px solid var(--accent); border-radius: var(--radius); overflow: hidden; background: #000; display: none; box-shadow: 0 0 20px rgba(99, 179, 237, 0.3); }\n\n"
    
    append css "#loupe-canvas { width: 100%; height: 100%; }\n\n"
    
    append css "#loupe-info { position: absolute; bottom: 0; left: 0; right: 0; background: rgba(0,0,0,0.8); padding: 4px 6px; font-size: 10px; font-family: 'JetBrains Mono', monospace; color: var(--accent); text-align: center; }\n\n"

    # Kamera-Steuerleiste
    append css "/* Kamera-Steuerleiste */\n"
    append css "#camera-controls { padding: 10px 14px; border-top: 1px solid var(--border); display: flex; align-items: center; gap: 8px; flex-wrap: wrap; background: var(--bg-surface); flex-shrink: 0; }\n\n"

    # Rechtes Panel
    append css "/* ── Rechtes Panel ── */\n"
    append css "#right-panel { grid-column: 2; grid-row: 1 / 3; display: flex; flex-direction: column; gap: var(--gap); overflow-y: auto; padding-right: 2px; }\n\n"
    
    append css "#right-panel::-webkit-scrollbar { width: 4px; }\n"
    append css "#right-panel::-webkit-scrollbar-track { background: transparent; }\n"
    append css "#right-panel::-webkit-scrollbar-thumb { background: var(--border); border-radius: 2px; }\n\n"

    # Cards
    append css "/* ── Cards ── */\n"
    append css ".card { background: var(--bg-card); border: 1px solid var(--border); border-radius: var(--radius-l); overflow: hidden; }\n\n"
    
    append css ".card-body { padding: 12px 14px; }\n\n"

    # Filter-Panel
    append css "/* ── Filter-Panel ── */\n"
    append css ".slider-row { display: flex; align-items: center; gap: 8px; margin-bottom: 10px; }\n\n"
    
    append css ".slider-row:last-child { margin-bottom: 0; }\n\n"
    
    append css ".slider-label { width: 90px; font-size: 11px; color: var(--text-muted); flex-shrink: 0; }\n\n"
    
    append css ".slider-row input[type=\"range\"] { flex: 1; -webkit-appearance: none; height: 4px; border-radius: 2px; background: var(--bg-deep); outline: none; cursor: pointer; }\n\n"
    
    append css ".slider-row input[type=\"range\"]::-webkit-slider-thumb { -webkit-appearance: none; width: 14px; height: 14px; border-radius: 50%; background: var(--accent); border: 2px solid var(--bg-card); cursor: pointer; transition: transform 0.15s; }\n\n"
    
    append css ".slider-row input[type=\"range\"]::-webkit-slider-thumb:hover { transform: scale(1.2); }\n\n"
    
    append css ".slider-value { width: 32px; font-size: 11px; color: var(--accent); font-family: monospace; text-align: right; flex-shrink: 0; }\n\n"

    # Analyse-Results
    append css "/* ── Analyse-Results ── */\n"
    append css ".result-block { margin-bottom: 12px; padding: 10px; background: var(--bg-surface); border: 1px solid var(--border); border-radius: var(--radius); }\n\n"
    
    append css ".result-block:last-child { margin-bottom: 0; }\n\n"
    
    append css ".result-header { display: flex; align-items: center; justify-content: space-between; margin-bottom: 6px; }\n\n"
    
    append css ".layer-tag { display: inline-flex; align-items: center; gap: 5px; font-size: 10px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.06em; }\n\n"
    
    append css ".result-text { font-size: 12px; color: var(--text-primary); line-height: 1.6; white-space: pre-wrap; }\n\n"
    
    append css ".detection-item { display: flex; align-items: center; justify-content: space-between; padding: 4px 0; border-bottom: 1px solid var(--border); font-size: 12px; }\n\n"
    
    append css ".detection-item:last-child { border-bottom: none; }\n\n"
    
    append css ".detection-class { font-weight: 600; color: var(--layer-1); }\n\n"
    
    append css ".confidence-bar { display: flex; align-items: center; gap: 6px; }\n\n"
    
    append css ".confidence-track { width: 60px; height: 4px; background: var(--bg-deep); border-radius: 2px; overflow: hidden; }\n\n"
    
    append css ".confidence-fill { height: 100%; background: var(--accent-ok); border-radius: 2px; transition: width 0.3s; }\n\n"
    
    append css ".confidence-pct { font-size: 10px; color: var(--text-muted); width: 32px; text-align: right; }\n\n"

    # Pixel-Inspector
    append css "/* ── Pixel-Inspector ── */\n"
    append css "#pixel-info { display: flex; gap: 8px; align-items: center; }\n\n"
    
    append css ".pixel-swatch { width: 36px; height: 36px; border-radius: var(--radius); border: 2px solid var(--border); flex-shrink: 0; }\n\n"
    
    append css ".pixel-values { display: flex; flex-direction: column; gap: 2px; }\n\n"
    
    append css ".pixel-values span { font-size: 11px; font-family: 'JetBrains Mono', monospace; color: var(--text-primary); }\n\n"

    # Buttons
    append css "/* ── Buttons ── */\n"
    append css ".btn { display: inline-flex; align-items: center; gap: 6px; padding: 7px 14px; border: 1px solid var(--border); border-radius: var(--radius); background: var(--bg-surface); color: var(--text-primary); font-size: 12px; font-weight: 500; cursor: pointer; transition: all 0.2s; white-space: nowrap; }\n\n"
    
    append css ".btn:hover { background: var(--bg-hover); border-color: var(--border-glow); }\n\n"
    
    append css ".btn:disabled { opacity: 0.4; cursor: not-allowed; }\n\n"
    
    append css ".btn-primary { background: rgba(99, 179, 237, 0.15); border-color: var(--accent); color: var(--accent); }\n\n"
    
    append css ".btn-primary:hover { background: rgba(99, 179, 237, 0.25); }\n\n"
    
    append css ".btn-snap { background: rgba(104, 211, 145, 0.15); border-color: var(--accent-ok); color: var(--accent-ok); padding: 9px 20px; font-size: 13px; font-weight: 600; }\n\n"
    
    append css ".btn-snap:hover { background: rgba(104, 211, 145, 0.25); }\n\n"
    
    append css ".btn-danger { background: rgba(252, 129, 129, 0.1); border-color: var(--accent-err); color: var(--accent-err); }\n\n"
    
    append css ".btn-sm { padding: 4px 10px; font-size: 11px; }\n\n"
    
    append css ".btn-icon { padding: 7px; border-radius: var(--radius); }\n\n"

    # Select
    append css "/* ── Select ── */\n"
    append css "select { background: var(--bg-surface); border: 1px solid var(--border); color: var(--text-primary); border-radius: var(--radius); padding: 6px 10px; font-size: 12px; cursor: pointer; outline: none; transition: border-color 0.2s; }\n\n"
    
    append css "select:hover { border-color: var(--border-glow); }\n"
    append css "select:focus { border-color: var(--border-glow); }\n\n"

    # Spinner
    append css "/* ── Spinner ── */\n"
    append css ".spinner { width: 16px; height: 16px; border: 2px solid var(--border); border-top-color: var(--accent); border-radius: 50%; animation: spin 0.7s linear infinite; flex-shrink: 0; }\n\n"
    
    append css "@keyframes spin { to { transform: rotate(360deg); } }\n\n"

    # Settings Modal
    append css "/* ── Settings Modal ── */\n"
    append css "#settings-modal { display: none; position: fixed; inset: 0; background: rgba(0,0,0,0.7); z-index: 200; align-items: center; justify-content: center; backdrop-filter: blur(4px); }\n\n"
    
    append css "#settings-modal.open { display: flex; }\n\n"
    
    append css ".modal-box { background: var(--bg-card); border: 1px solid var(--border-glow); border-radius: var(--radius-l); padding: 24px; width: 480px; max-width: calc(100vw - 32px); max-height: 80vh; overflow-y: auto; }\n\n"
    
    append css ".modal-title { font-size: 16px; font-weight: 700; color: var(--accent); margin-bottom: 20px; }\n\n"
    
    append css ".settings-section { margin-bottom: 20px; }\n\n"
    
    append css ".settings-label { display: block; font-size: 11px; font-weight: 600; text-transform: uppercase; letter-spacing: 0.08em; color: var(--text-muted); margin-bottom: 6px; }\n\n"
    
    append css ".settings-input { width: 100%; background: var(--bg-deep); border: 1px solid var(--border); color: var(--text-primary); border-radius: var(--radius); padding: 8px 12px; font-size: 12px; font-family: 'JetBrains Mono', monospace; outline: none; transition: border-color 0.2s; }\n\n"
    
    append css ".settings-input:focus { border-color: var(--accent); }\n\n"
    
    append css ".settings-hint { font-size: 10px; color: var(--text-dim); margin-top: 4px; }\n\n"
    
    append css ".settings-section-title { font-size: 13px; font-weight: 600; color: var(--text-primary); margin-bottom: 12px; padding-bottom: 8px; border-bottom: 1px solid var(--border); }\n\n"

    # Snapshot Preview
    append css "/* ── Snapshot Preview ── */\n"
    append css "#snapshot-area { display: none; }\n\n"
    
    append css "#snapshot-preview { width: 100%; border-radius: var(--radius); border: 1px solid var(--border); }\n\n"

    # Bottom-Statusleiste
    append css "/* ── Bottom-Statusleiste ── */\n"
    append css "#status-bar { grid-column: 1; grid-row: 2; background: var(--bg-surface); border: 1px solid var(--border); border-radius: var(--radius); padding: 6px 12px; display: flex; align-items: center; gap: 12px; font-size: 11px; color: var(--text-muted); flex-shrink: 0; }\n\n"
    
    append css ".status-dot { width: 6px; height: 6px; border-radius: 50%; background: var(--text-dim); flex-shrink: 0; }\n\n"
    
    append css ".status-dot.ok { background: var(--accent-ok); box-shadow: 0 0 6px var(--accent-ok); }\n"
    append css ".status-dot.warn { background: var(--accent-warn); }\n"
    append css ".status-dot.err { background: var(--accent-err); }\n\n"
    
    append css "#status-text { flex: 1; }\n\n"

    # Layer-Indicator
    append css "/* ── Layer-Indicator ── */\n"
    append css ".layer-indicator { display: flex; gap: 4px; align-items: center; }\n\n"
    
    append css ".layer-dot { width: 8px; height: 8px; border-radius: 50%; opacity: 0.3; transition: opacity 0.3s, box-shadow 0.3s; }\n\n"
    
    append css ".layer-dot.active { opacity: 1; box-shadow: 0 0 6px currentColor; }\n\n"

    # Analyse-Tabs
    append css "/* ── Analyse-Tabs ── */\n"
    append css ".tab-bar { display: flex; gap: 2px; padding: 8px 14px; border-bottom: 1px solid var(--border); background: var(--bg-surface); }\n\n"
    
    append css ".tab { padding: 5px 12px; border-radius: var(--radius); font-size: 11px; font-weight: 600; cursor: pointer; color: var(--text-muted); transition: all 0.2s; border: 1px solid transparent; background: transparent; }\n\n"
    
    append css ".tab.active { background: var(--bg-hover); border-color: var(--border-glow); color: var(--accent); }\n\n"
    
    append css ".tab-content { display: none; }\n"
    append css ".tab-content.active { display: block; }\n\n"

    # iNaturalist Karte
    append css "/* ── iNaturalist Karte ── */\n"
    append css ".species-card { display: flex; gap: 10px; padding: 8px; background: var(--bg-deep); border-radius: var(--radius); margin-bottom: 8px; border: 1px solid var(--border); }\n\n"
    
    append css ".species-img { width: 48px; height: 48px; border-radius: var(--radius); object-fit: cover; flex-shrink: 0; background: var(--bg-surface); }\n\n"
    
    append css ".species-info { flex: 1; min-width: 0; }\n\n"
    
    append css ".species-name { font-size: 12px; font-weight: 600; color: var(--layer-0); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }\n\n"
    
    append css ".species-latin { font-size: 10px; color: var(--text-muted); font-style: italic; }\n\n"
    
    append css ".species-score { font-size: 10px; color: var(--text-dim); margin-top: 2px; }\n\n"

    # Responsive: Mobile
    append css "/* ── Responsive: Mobile ── */\n"
    append css "@media (max-width: 768px) {\n"
    append css "  #board { grid-template-columns: 1fr; grid-template-rows: 1fr auto auto; overflow-y: auto; }\n\n"
    append css "  #camera-panel { grid-column: 1; grid-row: 1; min-height: 55vw; }\n\n"
    append css "  #right-panel { grid-column: 1; grid-row: 2; overflow-y: visible; max-height: none; }\n\n"
    append css "  #status-bar { grid-column: 1; grid-row: 3; }\n\n"
    append css "  html { overflow: auto; }\n"
    append css "  body { overflow: auto; }\n"
    append css "}\n\n"

    # Animationen
    append css "/* ── Animationen ── */\n"
    append css "@keyframes pulse-glow { 0%, 100% { box-shadow: 0 0 4px var(--accent); } 50% { box-shadow: 0 0 16px var(--accent); } }\n\n"
    
    append css ".glow-pulse { animation: pulse-glow 2s ease-in-out infinite; }\n\n"
    
    append css ".fade-in { animation: fadeIn 0.3s ease; }\n\n"
    
    append css "@keyframes fadeIn { from { opacity: 0; transform: translateY(4px); } to { opacity: 1; transform: translateY(0); } }\n\n"

    # Upload-Zone
    append css "/* ── Upload-Zone ── */\n"
    append css "#upload-zone { border: 2px dashed var(--border); border-radius: var(--radius); padding: 20px; text-align: center; cursor: pointer; transition: all 0.2s; color: var(--text-muted); font-size: 12px; }\n\n"
    
    append css "#upload-zone:hover { border-color: var(--accent); background: rgba(99, 179, 237, 0.05); color: var(--accent); }\n"
    append css "#upload-zone.drag-over { border-color: var(--accent); background: rgba(99, 179, 237, 0.05); color: var(--accent); }\n\n"

    # Toggle Switch
    append css "/* ── Toggle Switch ── */\n"
    append css ".toggle-switch { position: relative; width: 36px; height: 20px; flex-shrink: 0; }\n\n"
    
    append css ".toggle-switch input { display: none; }\n\n"
    
    append css ".toggle-track { position: absolute; inset: 0; border-radius: 10px; background: var(--bg-deep); border: 1px solid var(--border); cursor: pointer; transition: background 0.2s; }\n\n"
    
    append css ".toggle-thumb { position: absolute; top: 3px; left: 3px; width: 12px; height: 12px; border-radius: 50%; background: var(--text-dim); transition: transform 0.2s, background 0.2s; }\n\n"
    
    append css ".toggle-switch input:checked + .toggle-track { background: rgba(99, 179, 237, 0.2); border-color: var(--accent); }\n"
    append css ".toggle-switch input:checked ~ .toggle-thumb { background: var(--accent); transform: translateX(16px); }\n"
    append css ".toggle-switch input:checked + .toggle-track + .toggle-thumb { background: var(--accent); transform: translateX(16px); }\n"
    
    return $css
}

# Hauptprogramm
if {$argc != 1} {
    puts stderr "Verwendung: [info script] <ausgabedatei>"
    exit 1
}

set output_file [lindex $argv 0]
set css_content [generate_css]

if {[catch {open $output_file w} file_handle]} {
    puts stderr "Fehler beim Öffnen der Datei '$output_file': $file_handle"
    exit 1
}

puts $file_handle $css_content
close $file_handle

puts "CSS erfolgreich in '$output_file' geschrieben."
