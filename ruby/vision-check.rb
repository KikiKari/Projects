#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "4dc7e2d397370d2575e0a7afe823947977ac2d418ef0425795aee859c45033d6", "source_sha256": "3d7a7b0aa71c3512fc49596db32d25164fd3579fa1ec65bf661daa85dd427813", "target_language": "ruby"}
# vision-check.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/vision-check.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "26d54b6189263fca70a987480abd3d406685216d2b32f7bd6521d34cce86a82a", "source_sha256": "ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7", "target_language": "css"}
# vision-check.html — portiert nach css
# Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html
# auch in: Onboarding@main:docs/reference-library/examples/vision-check.html
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

require 'optparse'

def generate_css
  <<~CSS
    :root,[data-theme="dark"]{
      --color-bg:#0e1117;--color-surface:#161b22;--color-surface-2:#1c2230;
      --color-surface-offset:#1f2937;--color-border:#30363d;--color-divider:#21262d;
      --color-text:#e6edf3;--color-text-muted:#8b949e;--color-text-faint:#484f58;
      --color-primary:#3fb950;--color-primary-hover:#2ea043;--color-primary-highlight:#0d2c14;
      --color-accent:#58a6ff;--color-accent-hover:#388bfd;--color-warning:#d29922;
      --color-error:#f85149;--color-purple:#bc8cff;
      --font-body:'Inter',system-ui,sans-serif;
      --font-mono:'JetBrains Mono',monospace;
      --text-xs:clamp(0.75rem,0.7rem + 0.25vw,0.875rem);
      --text-sm:clamp(0.875rem,0.8rem + 0.35vw,1rem);
      --text-base:clamp(1rem,0.95rem + 0.25vw,1.125rem);
      --text-lg:clamp(1.125rem,1rem + 0.75vw,1.5rem);
      --text-xl:clamp(1.5rem,1.2rem + 1.25vw,2.25rem);
      --space-1:0.25rem;--space-2:0.5rem;--space-3:0.75rem;--space-4:1rem;
      --space-5:1.25rem;--space-6:1.5rem;--space-8:2rem;--space-10:2.5rem;
      --space-12:3rem;--space-16:4rem;
      --radius-sm:0.375rem;--radius-md:0.5rem;--radius-lg:0.75rem;--radius-xl:1rem;
      --radius-full:9999px;
      --transition:180ms cubic-bezier(0.16,1,0.3,1);
      --shadow-md:0 4px 12px rgba(0,0,0,0.4);--shadow-lg:0 12px 32px rgba(0,0,0,0.5);
    }
    [data-theme="light"]{
      --color-bg:#f0f6ff;--color-surface:#ffffff;--color-surface-2:#f6f8fa;
      --color-surface-offset:#eaeef2;--color-border:#d0d7de;--color-divider:#e1e4e8;
      --color-text:#1f2328;--color-text-muted:#57606a;--color-text-faint:#8c959f;
      --color-primary:#1a7f37;--color-primary-hover:#116329;--color-primary-highlight:#d4efdb;
      --color-accent:#0969da;--color-accent-hover:#0550ae;--color-warning:#9a6700;
      --color-error:#cf222e;--color-purple:#8250df;
      --shadow-md:0 4px 12px rgba(0,0,0,0.1);--shadow-lg:0 12px 32px rgba(0,0,0,0.15);
    }
    *,*::before,*::after{box-sizing:border-box;margin:0;padding:0}
    html{-webkit-font-smoothing:antialiased;scroll-behavior:smooth}
    body{min-height:100dvh;font-family:var(--font-body);font-size:var(--text-base);
      color:var(--color-text);background:var(--color-bg);line-height:1.6}
    img,canvas,video{display:block;max-width:100%;height:auto}
    button{cursor:pointer;background:none;border:none;font:inherit;color:inherit;
      transition:color var(--transition),background var(--transition),border-color var(--transition),box-shadow var(--transition)}
    a{color:var(--color-accent);text-decoration:none}
    a:hover{text-decoration:underline}

    /* ─── LAYOUT ─── */
    .app{display:flex;flex-direction:column;min-height:100dvh}
    header{background:var(--color-surface);border-bottom:1px solid var(--color-border);
      padding:var(--space-3) var(--space-6);display:flex;align-items:center;
      gap:var(--space-4);position:sticky;top:0;z-index:100;box-shadow:var(--shadow-md)}
    .logo{display:flex;align-items:center;gap:var(--space-3);flex:1}
    .logo-svg{width:36px;height:36px;flex-shrink:0}
    .logo-title{font-size:var(--text-lg);font-weight:700;letter-spacing:-0.02em;line-height:1}
    .logo-sub{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono)}
    .header-actions{display:flex;align-items:center;gap:var(--space-2)}
    .btn-icon{width:36px;height:36px;border-radius:var(--radius-md);display:flex;
      align-items:center;justify-content:center;color:var(--color-text-muted);
      border:1px solid transparent}
    .btn-icon:hover{background:var(--color-surface-offset);color:var(--color-text);
      border-color:var(--color-border)}
    main{flex:1;padding:var(--space-6);max-width:1400px;margin:0 auto;width:100%}
    .status-bar{background:var(--color-surface);border:1px solid var(--color-border);
      border-radius:var(--radius-lg);padding:var(--space-3) var(--space-5);
      margin-bottom:var(--space-6);display:flex;align-items:center;gap:var(--space-3);
      font-size:var(--text-sm);font-family:var(--font-mono)}
    .status-dot{width:8px;height:8px;border-radius:50%;background:var(--color-warning);
      flex-shrink:0;animation:pulse 2s ease-in-out infinite}
    .status-dot.ready{background:var(--color-primary);animation:none}
    .status-dot.analyzing{background:var(--color-accent);animation:pulse 1s ease-in-out infinite}
    .status-dot.error{background:var(--color-error);animation:none}
    @keyframes pulse{0%,100%{opacity:1}50%{opacity:0.4}}
    .grid{display:grid;grid-template-columns:1fr 380px;gap:var(--space-6);align-items:start}
    @media(max-width:900px){.grid{grid-template-columns:1fr}}

    /* ─── PANELS ─── */
    .panel{background:var(--color-surface);border:1px solid var(--color-border);
      border-radius:var(--radius-xl);overflow:hidden}
    .panel-header{padding:var(--space-4) var(--space-5);border-bottom:1px solid var(--color-divider);
      display:flex;align-items:center;justify-content:space-between}
    .panel-title{font-size:var(--text-sm);font-weight:600;color:var(--color-text-muted);
      text-transform:uppercase;letter-spacing:0.08em;font-family:var(--font-mono)}
    .panel-body{padding:var(--space-5)}

    /* ─── CAMERA / CANVAS ─── */
    .capture-area{position:relative;background:var(--color-bg);border-radius:var(--radius-lg);
      overflow:hidden;aspect-ratio:16/9;display:flex;align-items:center;justify-content:center}
    #videoEl{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
    #annotationCanvas{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}
    .capture-placeholder{display:flex;flex-direction:column;align-items:center;gap:var(--space-3);
      color:var(--color-text-faint);text-align:center;padding:var(--space-8)}
    .capture-placeholder svg{opacity:0.4}
    .capture-placeholder p{font-size:var(--text-sm);max-width:30ch}
    .upload-drop-zone{border:2px dashed var(--color-border);border-radius:var(--radius-lg);
      padding:var(--space-8);text-align:center;cursor:pointer;transition:border-color var(--transition),background var(--transition)}
    .upload-drop-zone:hover{border-color:var(--color-accent);background:rgba(88,166,255,0.05)}
    .upload-drop-zone.dragover{border-color:var(--color-primary);background:rgba(63,185,80,0.05)}
    #uploadedCanvas{border-radius:var(--radius-lg);width:100%;height:auto;display:none}
    .upscale-controls{margin-top:var(--space-4);display:flex;align-items:center;gap:var(--space-3);flex-wrap:wrap}
    .slider-wrap{flex:1;min-width:200px}
    label.field-label{display:block;font-size:var(--text-xs);color:var(--color-text-muted);
      margin-bottom:var(--space-1);font-family:var(--font-mono)}
    input[type=range]{width:100%;accent-color:var(--color-accent);cursor:pointer}
    .badge{display:inline-flex;align-items:center;gap:4px;padding:2px 8px;
      border-radius:var(--radius-full);font-size:var(--text-xs);font-weight:600;
      font-family:var(--font-mono)}
    .badge-green{background:var(--color-primary-highlight);color:var(--color-primary)}
    .badge-blue{background:rgba(88,166,255,0.15);color:var(--color-accent)}
    .badge-yellow{background:rgba(210,153,34,0.15);color:var(--color-warning)}
    .badge-red{background:rgba(248,81,73,0.15);color:var(--color-error)}
    .badge-purple{background:rgba(188,140,255,0.15);color:var(--color-purple)}

    /* ─── BUTTONS ─── */
    .btn{display:inline-flex;align-items:center;justify-content:center;gap:var(--space-2);
      padding:var(--space-2) var(--space-5);border-radius:var(--radius-md);
      font-size:var(--text-sm);font-weight:600;border:1px solid transparent;
      transition:background var(--transition),border-color var(--transition),box-shadow var(--transition)}
    .btn:disabled{opacity:0.4;cursor:not-allowed}
    .btn-primary{background:var(--color-primary);color:#fff;border-color:var(--color-primary)}
    .btn-primary:hover:not(:disabled){background:var(--color-primary-hover)}
    .btn-secondary{background:var(--color-surface-offset);color:var(--color-text);
      border-color:var(--color-border)}
    .btn-secondary:hover:not(:disabled){border-color:var(--color-accent);color:var(--color-accent)}
    .btn-danger{background:rgba(248,81,73,0.1);color:var(--color-error);border-color:var(--color-error)}
    .btn-danger:hover:not(:disabled){background:rgba(248,81,73,0.2)}
    .btn-group{display:flex;gap:var(--space-2);flex-wrap:wrap;margin-top:var(--space-4)}

    /* ─── TABS ─── */
    .tabs{display:flex;gap:2px;background:var(--color-surface-offset);padding:3px;
      border-radius:var(--radius-md);margin-bottom:var(--space-5)}
    .tab{flex:1;padding:var(--space-2) var(--space-3);border-radius:calc(var(--radius-md) - 2px);
      font-size:var(--text-xs);font-weight:600;color:var(--color-text-muted);
      transition:background var(--transition),color var(--transition)}
    .tab.active{background:var(--color-surface);color:var(--color-text);box-shadow:var(--shadow-md)}
    .tab:hover:not(.active){color:var(--color-text)}
    .tab-content{display:none}.tab-content.active{display:block}

    /* ─── RESULTS ─── */
    .result-list{display:flex;flex-direction:column;gap:var(--space-2)}
    .result-item{background:var(--color-surface-2);border:1px solid var(--color-border);
      border-radius:var(--radius-md);padding:var(--space-3) var(--space-4);
      display:flex;align-items:flex-start;gap:var(--space-3)}
    .result-item.highlight{border-color:var(--color-primary);background:var(--color-primary-highlight)}
    .result-icon{font-size:1.4em;flex-shrink:0;line-height:1}
    .result-info{flex:1;min-width:0}
    .result-name{font-weight:600;font-size:var(--text-sm)}
    .result-meta{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono);margin-top:2px}
    .result-conf{font-size:var(--text-xs);font-family:var(--font-mono);font-weight:700;color:var(--color-primary)}
    .conf-bar-wrap{margin-top:var(--space-1);height:3px;background:var(--color-surface-offset);
      border-radius:var(--radius-full);overflow:hidden}
    .conf-bar{height:100%;background:var(--color-primary);border-radius:var(--radius-full);
      transition:width 0.5s ease}
    .empty-state{display:flex;flex-direction:column;align-items:center;gap:var(--space-3);
      padding:var(--space-10) var(--space-6);color:var(--color-text-faint);text-align:center}
    .empty-state svg{opacity:0.3}
    .empty-state p{font-size:var(--text-sm);max-width:28ch}

    /* ─── AI PROMPT AREA ─── */
    .ai-result{background:var(--color-surface-2);border:1px solid var(--color-border);
      border-radius:var(--radius-md);padding:var(--space-4);margin-top:var(--space-3);
      font-size:var(--text-sm);line-height:1.7;max-height:400px;overflow-y:auto;
      white-space:pre-wrap;font-family:var(--font-mono)}
    .ai-result.loading{color:var(--color-text-muted)}
    textarea.prompt-input{width:100%;background:var(--color-surface-offset);
      border:1px solid var(--color-border);border-radius:var(--radius-md);
      padding:var(--space-3);color:var(--color-text);font-size:var(--text-sm);
      font-family:var(--font-body);resize:vertical;min-height:80px;
      transition:border-color var(--transition)}
    textarea.prompt-input:focus{outline:none;border-color:var(--color-accent)}
    select.select-input{width:100%;background:var(--color-surface-offset);
      border:1px solid var(--color-border);border-radius:var(--radius-md);
      padding:var(--space-2) var(--space-3);color:var(--color-text);
      font-size:var(--text-sm);appearance:none;cursor:pointer;
      transition:border-color var(--transition)}
    select.select-input:focus{outline:none;border-color:var(--color-accent)}
    .form-row{margin-bottom:var(--space-4)}
    .api-key-wrap{position:relative}
    input.text-input{width:100%;background:var(--color-surface-offset);
      border:1px solid var(--color-border);border-radius:var(--radius-md);
      padding:var(--space-2) var(--space-3);color:var(--color-text);font-size:var(--text-sm);
      transition:border-color var(--transition)}
    input.text-input:focus{outline:none;border-color:var(--color-accent)}

    /* ─── PIXEL INSPECTOR ─── */
    .pixel-inspector{display:flex;flex-direction:column;gap:var(--space-3)}
    .magnifier-wrap{position:relative;cursor:crosshair}
    #magnifierCanvas{width:100%;border-radius:var(--radius-md);border:1px solid var(--color-border);
      background:var(--color-bg)}
    .pixel-info{background:var(--color-surface-2);border:1px solid var(--color-border);
      border-radius:var(--radius-md);padding:var(--space-3);font-family:var(--font-mono);
      font-size:var(--text-xs);display:grid;grid-template-columns:1fr 1fr;gap:var(--space-2)}
    .pixel-info-item span:first-child{color:var(--color-text-muted)}
    .pixel-info-item span:last-child{color:var(--color-text);font-weight:600}
    .color-swatch{width:24px;height:24px;border-radius:var(--radius-sm);
      border:1px solid var(--color-border);display:inline-block;vertical-align:middle;margin-right:6px}

    /* ─── PROGRESS ─── */
    .progress-wrap{margin-top:var(--space-3)}
    .progress-label{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono);
      margin-bottom:var(--space-1);display:flex;justify-content:space-between}
    .progress-bar-bg{height:4px;background:var(--color-surface-offset);border-radius:var(--radius-full);overflow:hidden}
    .progress-bar-fill{height:100%;background:linear-gradient(90deg,var(--color-accent),var(--color-primary));
      border-radius:var(--radius-full);transition:width 0.3s ease;width:0%}
    .shimmer{background:linear-gradient(90deg,var(--color-surface-offset) 25%,var(--color-surface-2) 50%,var(--color-surface-offset) 75%);
      background-size:200% 100%;animation:shimmer 1.5s ease-in-out infinite;border-radius:var(--radius-sm)}
    @keyframes shimmer{0%{background-position:-200% 0}100%{background-position:200% 0}}
    .skeleton-line{height:1em;margin-bottom:var(--space-2)}
    .model-badge{display:inline-flex;align-items:center;gap:4px;padding:1px 6px;
      border-radius:3px;font-size:10px;font-weight:700;font-family:var(--font-mono);
      background:rgba(88,166,255,0.15);color:var(--color-accent);margin-left:6px}
    .divider{height:1px;background:var(--color-divider);margin:var(--space-4) 0}
    .help-text{font-size:var(--text-xs);color:var(--color-text-faint);margin-top:var(--space-1);line-height:1.5}
    .chip-row{display:flex;flex-wrap:wrap;gap:var(--space-2);margin-top:var(--space-3)}
    .chip{padding:3px 10px;background:var(--color-surface-offset);border:1px solid var(--color-border);
      border-radius:var(--radius-full);font-size:var(--text-xs);cursor:pointer;
      transition:background var(--transition),border-color var(--transition)}
    .chip:hover{border-color:var(--color-accent);color:var(--color-accent)}
    .chip.active{background:rgba(88,166,255,0.15);border-color:var(--color-accent);color:var(--color-accent)}
    footer{padding:var(--space-4) var(--space-6);border-top:1px solid var(--color-border);
      display:flex;align-items:center;justify-content:space-between;font-size:var(--text-xs);
      color:var(--color-text-faint);font-family:var(--font-mono);background:var(--color-surface)}
  CSS
end

def write_css_to_file(css_content, output_path)
  File.write(output_path, css_content)
end

# Main execution
output_file = nil

OptionParser.new do |opts|
  opts.banner = "Usage: generate_vision_check_css.rb -o output.css"

  opts.on('-o', '--output FILE', 'Output CSS file path') do |file|
    output_file = file
  end

  opts.on('-h', '--help', 'Prints this help') do
    puts opts
    exit
  end
end.parse!

if output_file.nil?
  puts "Error: Output file must be specified with -o option."
  exit 1
end

css_content = generate_css
write_css_to_file(css_content, output_file)
