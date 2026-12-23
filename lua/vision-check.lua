#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e903b8deebfd5b1baf7f881af02f1587079f64688868006cc28b5ee52894f246", "source_sha256": "3d7a7b0aa71c3512fc49596db32d25164fd3579fa1ec65bf661daa85dd427813", "target_language": "lua"}
-- vision-check.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/vision-check.css
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- vision-check.css generator in Lua
-- Generates the CSS file structurally from data definitions

local function write_css(filename)
    local out = io.open(filename, "w")
    if not out then
        error("Cannot open " .. filename .. " for writing")
    end

    local function w(s) out:write(s) end
    local function wl(s) out:write(s .. "\n") end

    -- Header comment
    wl("/* abstraction-provenance: {\"artifact_sha256\": \"26d54b6189263fca70a987480abd3d406685216d2b32f7bd6521d34cce86a82a\", \"source_sha256\": \"ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7\", \"target_language\": \"css\"} */")
    wl("/* vision-check.html — portiert nach css */")
    wl("/* Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html */")
    wl("/* auch in: Onboarding@main:docs/reference-library/examples/vision-check.html */")
    wl("/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */")
    wl("")

    -- Root variables (dark theme default)
    local dark_vars = {
        ["--color-bg"] = "#0e1117",
        ["--color-surface"] = "#161b22",
        ["--color-surface-2"] = "#1c2230",
        ["--color-surface-offset"] = "#1f2937",
        ["--color-border"] = "#30363d",
        ["--color-divider"] = "#21262d",
        ["--color-text"] = "#e6edf3",
        ["--color-text-muted"] = "#8b949e",
        ["--color-text-faint"] = "#484f58",
        ["--color-primary"] = "#3fb950",
        ["--color-primary-hover"] = "#2ea043",
        ["--color-primary-highlight"] = "#0d2c14",
        ["--color-accent"] = "#58a6ff",
        ["--color-accent-hover"] = "#388bfd",
        ["--color-warning"] = "#d29922",
        ["--color-error"] = "#f85149",
        ["--color-purple"] = "#bc8cff",
        ["--font-body"] = "'Inter',system-ui,sans-serif",
        ["--font-mono"] = "'JetBrains Mono',monospace",
        ["--text-xs"] = "clamp(0.75rem,0.7rem + 0.25vw,0.875rem)",
        ["--text-sm"] = "clamp(0.875rem,0.8rem + 0.35vw,1rem)",
        ["--text-base"] = "clamp(1rem,0.95rem + 0.25vw,1.125rem)",
        ["--text-lg"] = "clamp(1.125rem,1rem + 0.75vw,1.5rem)",
        ["--text-xl"] = "clamp(1.5rem,1.2rem + 1.25vw,2.25rem)",
        ["--space-1"] = "0.25rem",
        ["--space-2"] = "0.5rem",
        ["--space-3"] = "0.75rem",
        ["--space-4"] = "1rem",
        ["--space-5"] = "1.25rem",
        ["--space-6"] = "1.5rem",
        ["--space-8"] = "2rem",
        ["--space-10"] = "2.5rem",
        ["--space-12"] = "3rem",
        ["--space-16"] = "4rem",
        ["--radius-sm"] = "0.375rem",
        ["--radius-md"] = "0.5rem",
        ["--radius-lg"] = "0.75rem",
        ["--radius-xl"] = "1rem",
        ["--radius-full"] = "9999px",
        ["--transition"] = "180ms cubic-bezier(0.16,1,0.3,1)",
        ["--shadow-md"] = "0 4px 12px rgba(0,0,0,0.4)",
        ["--shadow-lg"] = "0 12px 32px rgba(0,0,0,0.5)",
    }

    local light_vars = {
        ["--color-bg"] = "#f0f6ff",
        ["--color-surface"] = "#ffffff",
        ["--color-surface-2"] = "#f6f8fa",
        ["--color-surface-offset"] = "#eaeef2",
        ["--color-border"] = "#d0d7de",
        ["--color-divider"] = "#e1e4e8",
        ["--color-text"] = "#1f2328",
        ["--color-text-muted"] = "#57606a",
        ["--color-text-faint"] = "#8c959f",
        ["--color-primary"] = "#1a7f37",
        ["--color-primary-hover"] = "#116329",
        ["--color-primary-highlight"] = "#d4efdb",
        ["--color-accent"] = "#0969da",
        ["--color-accent-hover"] = "#0550ae",
        ["--color-warning"] = "#9a6700",
        ["--color-error"] = "#cf222e",
        ["--color-purple"] = "#8250df",
        ["--shadow-md"] = "0 4px 12px rgba(0,0,0,0.1)",
        ["--shadow-lg"] = "0 12px 32px rgba(0,0,0,0.15)",
    }

    local function write_vars(selector, vars)
        wl(selector .. "{")
        for k, v in pairs(vars) do
            wl("  " .. k .. ":" .. v .. ";")
        end
        wl("}")
        wl("")
    end

    write_vars(":root,[data-theme=\"dark\"]", dark_vars)
    write_vars("[data-theme=\"light\"]", light_vars)

    -- Reset & base
    wl("*,*::before,*::after{box-sizing:border-box;margin:0;padding:0}")
    wl("html{-webkit-font-smoothing:antialiased;scroll-behavior:smooth}")
    wl("body{min-height:100dvh;font-family:var(--font-body);font-size:var(--text-base);")
    wl("  color:var(--color-text);background:var(--color-bg);line-height:1.6}")
    wl("img,canvas,video{display:block;max-width:100%;height:auto}")
    wl("button{cursor:pointer;background:none;border:none;font:inherit;color:inherit;")
    wl("  transition:color var(--transition),background var(--transition),border-color var(--transition),box-shadow var(--transition)}")
    wl("a{color:var(--color-accent);text-decoration:none}")
    wl("a:hover{text-decoration:underline}")
    wl("")

    -- Layout
    wl("/* ─── LAYOUT ─── */")
    wl(".app{display:flex;flex-direction:column;min-height:100dvh}")
    wl("header{background:var(--color-surface);border-bottom:1px solid var(--color-border);")
    wl("  padding:var(--space-3) var(--space-6);display:flex;align-items:center;")
    wl("  gap:var(--space-4);position:sticky;top:0;z-index:100;box-shadow:var(--shadow-md)}")
    wl(".logo{display:flex;align-items:center;gap:var(--space-3);flex:1}")
    wl(".logo-svg{width:36px;height:36px;flex-shrink:0}")
    wl(".logo-title{font-size:var(--text-lg);font-weight:700;letter-spacing:-0.02em;line-height:1}")
    wl(".logo-sub{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono)}")
    wl(".header-actions{display:flex;align-items:center;gap:var(--space-2)}")
    wl(".btn-icon{width:36px;height:36px;border-radius:var(--radius-md);display:flex;")
    wl("  align-items:center;justify-content:center;color:var(--color-text-muted);")
    wl("  border:1px solid transparent}")
    wl(".btn-icon:hover{background:var(--color-surface-offset);color:var(--color-text);")
    wl("  border-color:var(--color-border)}")
    wl("main{flex:1;padding:var(--space-6);max-width:1400px;margin:0 auto;width:100%}")
    wl(".status-bar{background:var(--color-surface);border:1px solid var(--color-border);")
    wl("  border-radius:var(--radius-lg);padding:var(--space-3) var(--space-5);")
    wl("  margin-bottom:var(--space-6);display:flex;align-items:center;gap:var(--space-3);")
    wl("  font-size:var(--text-sm);font-family:var(--font-mono)}")
    wl(".status-dot{width:8px;height:8px;border-radius:50%;background:var(--color-warning);")
    wl("  flex-shrink:0;animation:pulse 2s ease-in-out infinite}")
    wl(".status-dot.ready{background:var(--color-primary);animation:none}")
    wl(".status-dot.analyzing{background:var(--color-accent);animation:pulse 1s ease-in-out infinite}")
    wl(".status-dot.error{background:var(--color-error);animation:none}")
    wl("@keyframes pulse{0%,100%{opacity:1}50%{opacity:0.4}}")
    wl(".grid{display:grid;grid-template-columns:1fr 380px;gap:var(--space-6);align-items:start}")
    wl("@media(max-width:900px){.grid{grid-template-columns:1fr}}")
    wl("")

    -- Panels
    wl("/* ─── PANELS ─── */")
    wl(".panel{background:var(--color-surface);border:1px solid var(--color-border);")
    wl("  border-radius:var(--radius-xl);overflow:hidden}")
    wl(".panel-header{padding:var(--space-4) var(--space-5);border-bottom:1px solid var(--color-divider);")
    wl("  display:flex;align-items:center;justify-content:space-between}")
    wl(".panel-title{font-size:var(--text-sm);font-weight:600;color:var(--color-text-muted);")
    wl("  text-transform:uppercase;letter-spacing:0.08em;font-family:var(--font-mono)}")
    wl(".panel-body{padding:var(--space-5)}")
    wl("")

    -- Camera / Canvas
    wl("/* ─── CAMERA / CANVAS ─── */")
    wl(".capture-area{position:relative;background:var(--color-bg);border-radius:var(--radius-lg);")
    wl("  overflow:hidden;aspect-ratio:16/9;display:flex;align-items:center;justify-content:center}")
    wl("#videoEl{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}")
    wl("#annotationCanvas{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}")
    wl(".capture-placeholder{display:flex;flex-direction:column;align-items:center;gap:var(--space-3);")
    wl("  color:var(--color-text-faint);text-align:center;padding:var(--space-8)}")
    wl(".capture-placeholder svg{opacity:0.4}")
    wl(".capture-placeholder p{font-size:var(--text-sm);max-width:30ch}")
    wl(".upload-drop-zone{border:2px dashed var(--color-border);border-radius:var(--radius-lg);")
    wl("  padding:var(--space-8);text-align:center;cursor:pointer;transition:border-color var(--transition),background var(--transition)}")
    wl(".upload-drop-zone:hover{border-color:var(--color-accent);background:rgba(88,166,255,0.05)}")
    wl(".upload-drop-zone.dragover{border-color:var(--color-primary);background:rgba(63,185,80,0.05)}")
    wl("#uploadedCanvas{border-radius:var(--radius-lg);width:100%;height:auto;display:none}")
    wl(".upscale-controls{margin-top:var(--space-4);display:flex;align-items:center;gap:var(--space-3);flex-wrap:wrap}")
    wl(".slider-wrap{flex:1;min-width:200px}")
    wl("label.field-label{display:block;font-size:var(--text-xs);color:var(--color-text-muted);")
    wl("  margin-bottom:var(--space-1);font-family:var(--font-mono)}")
    wl("input[type=range]{width:100%;accent-color:var(--color-accent);cursor:pointer}")
    wl(".badge{display:inline-flex;align-items:center;gap:4px;padding:2px 8px;")
    wl("  border-radius:var(--radius-full);font-size:var(--text-xs);font-weight:600;")
    wl("  font-family:var(--font-mono)}")
    wl(".badge-green{background:var(--color-primary-highlight);color:var(--color-primary)}")
    wl(".badge-blue{background:rgba(88,166,255,0.15);color:var(--color-accent)}")
    wl(".badge-yellow{background:rgba(210,153,34,0.15);color:var(--color-warning)}")
    wl(".badge-red{background:rgba(248,81,73,0.15);color:var(--color-error)}")
    wl(".badge-purple{background:rgba(188,140,255,0.15);color:var(--color-purple)}")
    wl("")

    -- Buttons
    wl("/* ─── BUTTONS ─── */")
    wl(".btn{display:inline-flex;align-items:center;justify-content:center;gap:var(--space-2);")
    wl("  padding:var(--space-2) var(--space-5);border-radius:var(--radius-md);")
    wl("  font-size:var(--text-sm);font-weight:600;border:1px solid transparent;")
    wl("  transition:background var(--transition),border-color var(--transition),box-shadow var(--transition)}")
    wl(".btn:disabled{opacity:0.4;cursor:not-allowed}")
    wl(".btn-primary{background:var(--color-primary);color:#fff;border-color:var(--color-primary)}")
    wl(".btn-primary:hover:not(:disabled){background:var(--color-primary-hover)}")
    wl(".btn-secondary{background:var(--color-surface-offset);color:var(--color-text);")
    wl("  border-color:var(--color-border)}")
    wl(".btn-secondary:hover:not(:disabled){border-color:var(--color-accent);color:var(--color-accent)}")
    wl(".btn-danger{background:rgba(248,81,73,0.1);color:var(--color-error);border-color:var(--color-error)}")
    wl(".btn-danger:hover:not(:disabled){background:rgba(248,81,73,0.2)}")
    wl(".btn-group{display:flex;gap:var(--space-2);flex-wrap:wrap;margin-top:var(--space-4)}")
    wl("")

    -- Tabs
    wl("/* ─── TABS ─── */")
    wl(".tabs{display:flex;gap:2px;background:var(--color-surface-offset);padding:3px;")
    wl("  border-radius:var(--radius-md);margin-bottom:var(--space-5)}")
    wl(".tab{flex:1;padding:var(--space-2) var(--space-3);border-radius:calc(var(--radius-md) - 2px);")
    wl("  font-size:var(--text-xs);font-weight:600;color:var(--color-text-muted);")
    wl("  transition:background var(--transition),color var(--transition)}")
    wl(".tab.active{background:var(--color-surface);color:var(--color-text);box-shadow:var(--shadow-md)}")
    wl(".tab:hover:not(.active){color:var(--color-text)}")
    wl(".tab-content{display:none}.tab-content.active{display:block}")
    wl("")

    -- Results
    wl("/* ─── RESULTS ─── */")
    wl(".result-list{display:flex;flex-direction:column;gap:var(--space-2)}")
    wl(".result-item{background:var(--color-surface-2);border:1px solid var(--color-border);")
    wl("  border-radius:var(--radius-md);padding:var(--space-3) var(--space-4);")
    wl("  display:flex;align-items:flex-start;gap:var(--space-3)}")
    wl(".result-item.highlight{border-color:var(--color-primary);background:var(--color-primary-highlight)}")
    wl(".result-icon{font-size:1.4em;flex-shrink:0;line-height:1}")
    wl(".result-info{flex:1;min-width:0}")
    wl(".result-name{font-weight:600;font-size:var(--text-sm)}")
    wl(".result-meta{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono);margin-top:2px}")
    wl(".result-conf{font-size:var(--text-xs);font-family:var(--font-mono);font-weight:700;color:var(--color-primary)}")
    wl(".conf-bar-wrap{margin-top:var(--space-1);height:3px;background:var(--color-surface-offset);")
    wl("  border-radius:var(--radius-full);overflow:hidden}")
    wl(".conf-bar{height:100%;background:var(--color-primary);border-radius:var(--radius-full);")
    wl("  transition:width 0.5s ease}")
    wl(".empty-state{display:flex;flex-direction:column;align-items:center;gap:var(--space-3);")
    wl("  padding:var(--space-10) var(--space-6);color:var(--color-text-faint);text-align:center}")
    wl(".empty-state svg{opacity:0.3}")
    wl(".empty-state p{font-size:var(--text-sm);max-width:28ch}")
    wl("")

    -- AI Prompt Area
    wl("/* ─── AI PROMPT AREA ─── */")
    wl(".ai-result{background:var(--color-surface-2);border:1px solid var(--color-border);")
    wl("  border-radius:var(--radius-md);padding:var(--space-4);margin-top:var(--space-3);")
    wl("  font-size:var(--text-sm);line-height:1.7;max-height:400px;overflow-y:auto;")
    wl("  white-space:pre-wrap;font-family:var(--font-mono)}")
    wl(".ai-result.loading{color:var(--color-text-muted)}")
    wl("textarea.prompt-input{width:100%;background:var(--color-surface-offset);")
    wl("  border:1px solid var(--color-border);border-radius:var(--radius-md);")
    wl("  padding:var(--space-3);color:var(--color-text);font-size:var(--text-sm);")
    wl("  font-family:var(--font-body);resize:vertical;min-height:80px;")
    wl("  transition:border-color var(--transition)}")
    wl("textarea.prompt-input:focus{outline:none;border-color:var(--color-accent)}")
    wl("select.select-input{width:100%;background:var(--color-surface-offset);")
    wl("  border:1px solid var(--color-border);border-radius:var(--radius-md);")
    wl("  padding:var(--space-2) var(--space-3);color:var(--color-text);")
    wl("  font-size:var(--text-sm);appearance:none;cursor:pointer;")
    wl("  transition:border-color var(--transition)}")
    wl("select.select-input:focus{outline:none;border-color:var(--color-accent)}")
    wl(".form-row{margin-bottom:var(--space-4)}")
    wl(".api-key-wrap{position:relative}")
    wl("input.text-input{width:100%;background:var(--color-surface-offset);")
    wl("  border:1px solid var(--color-border);border-radius:var(--radius-md);")
    wl("  padding:var(--space-2) var(--space-3);color:var(--color-text);font-size:var(--text-sm);")
    wl("  transition:border-color var(--transition)}")
    wl("input.text-input:focus{outline:none;border-color:var(--color-accent)}")
    wl("")

    -- Pixel Inspector
    wl("/* ─── PIXEL INSPECTOR ─── */")
    wl(".pixel-inspector{display:flex;flex-direction:column;gap:var(--space-3)}")
    wl(".magnifier-wrap{position:relative;cursor:crosshair}")
    wl("#magnifierCanvas{width:100%;border-radius:var(--radius-md);border:1px solid var(--color-border);")
    wl("  background:var(--color-bg)}")
    wl(".pixel-info{background:var(--color-surface-2);border:1px solid var(--color-border);")
    wl("  border-radius:var(--radius-md);padding:var(--space-3);font-family:var(--font-mono);")
    wl("  font-size:var(--text-xs);display:grid;grid-template-columns:1fr 1fr;gap:var(--space-2)}")
    wl(".pixel-info-item span:first-child{color:var(--color-text-muted)}")
    wl(".pixel-info-item span:last-child{color:var(--color-text);font-weight:600}")
    wl(".color-swatch{width:24px;height:24px;border-radius:var(--radius-sm);")
    wl("  border:1px solid var(--color-border);display:inline-block;vertical-align:middle;margin-right:6px}")
    wl("")

    -- Progress
    wl("/* ─── PROGRESS ─── */")
    wl(".progress-wrap{margin-top:var(--space-3)}")
    wl(".progress-label{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono);")
    wl("  margin-bottom:var(--space-1);display:flex;justify-content:space-between}")
    wl(".progress-bar-bg{height:4px;background:var(--color-surface-offset);border-radius:var(--radius-full);overflow:hidden}")
    wl(".progress-bar-fill{height:100%;background:linear-gradient(90deg,var(--color-accent),var(--color-primary));")
    wl("  border-radius:var(--radius-full);transition:width 0.3s ease;width:0%}")
    wl(".shimmer{background:linear-gradient(90deg,var(--color-surface-offset) 25%,var(--color-surface-2) 50%,var(--color-surface-offset) 75%);")
    wl("  background-size:200% 100%;animation:shimmer 1.5s ease-in-out infinite;border-radius:var(--radius-sm)}")
    wl("@keyframes shimmer{0%{background-position:-200% 0}100%{background-position:200% 0}}")
    wl(".skeleton-line{height:1em;margin-bottom:var(--space-2)}")
    wl(".model-badge{display:inline-flex;align-items:center;gap:4px;padding:1px 6px;")
    wl("  border-radius:3px;font-size:10px;font-weight:700;font-family:var(--font-mono);")
    wl("  background:rgba(88,166,255,0.15);color:var(--color-accent);margin-left:6px}")
    wl(".divider{height:1px;background:var(--color-divider);margin:var(--space-4) 0}")
    wl(".help-text{font-size:var(--text-xs);color:var(--color-text-faint);margin-top:var(--space-1);line-height:1.5}")
    wl(".chip-row{display:flex;flex-wrap:wrap;gap:var(--space-2);margin-top:var(--space-3)}")
    wl(".chip{padding:3px 10px;background:var(--color-surface-offset);border:1px solid var(--color-border);")
    wl("  border-radius:var(--radius-full);font-size:var(--text-xs);cursor:pointer;")
    wl("  transition:background var(--transition),border-color var(--transition)}")
    wl(".chip:hover{border-color:var(--color-accent);color:var(--color-accent)}")
    wl(".chip.active{background:rgba(88,166,255,0.15);border-color:var(--color-accent);color:var(--color-accent)}")
    wl("footer{padding:var(--space-4) var(--space-6);border-top:1px solid var(--color-border);")
    wl("  display:flex;align-items:center;justify-content:space-between;font-size:var(--text-xs);")
    wl("  color:var(--color-text-faint);font-family:var(--font-mono);background:var(--color-surface)}")

    out:close()
end

local filename = arg[1] or "vision-check.css"
write_css(filename)
print("Generated " .. filename)
