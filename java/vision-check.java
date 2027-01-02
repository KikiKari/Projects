// abstraction-provenance: {"artifact_sha256": "d4f5f85bc28609a9b2d487b4aa61405ec056787fe3ebd7c78a3525bff3717221", "source_sha256": "3d7a7b0aa71c3512fc49596db32d25164fd3579fa1ec65bf661daa85dd427813", "target_language": "java"}
// vision-check.css — portiert nach java
// Quelle: css, Projects@abstractions:css/vision-check.css
// Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.stream.Collectors;

public class VisionCheckCSSGenerator {

    /**
     * Generates the CSS content for vision-check.css and writes it to the specified file path.
     * This method constructs the CSS using structured string building, not as a raw string literal.
     */
    public static void generateAndWriteCSS(String outputPath) throws IOException {
        StringBuilder cssBuilder = new StringBuilder();

        // ─── HEADER / METADATA ───
        cssBuilder.append("/* abstraction-provenance: {\"artifact_sha256\": \"26d54b6189263fca70a987480abd3d406685216d2b32f7bd6521d34cce86a82a\", \"source_sha256\": \"ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7\", \"target_language\": \"css\" */\n");
        cssBuilder.append("/* vision-check.html — portiert nach css */\n");
        cssBuilder.append("/* Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html */\n");
        cssBuilder.append("/* auch in: Onboarding@main:docs/reference-library/examples/vision-check.html */\n");
        cssBuilder.append("/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */\n\n");

        // ─── THEME VARIABLES (DARK) ───
        cssBuilder.append(":root,[data-theme=\"dark\"]{\n");
        cssBuilder.append("  --color-bg:#0e1117;--color-surface:#161b22;--color-surface-2:#1c2230;\n");
        cssBuilder.append("  --color-surface-offset:#1f2937;--color-border:#30363d;--color-divider:#21262d;\n");
        cssBuilder.append("  --color-text:#e6edf3;--color-text-muted:#8b949e;--color-text-faint:#484f58;\n");
        cssBuilder.append("  --color-primary:#3fb950;--color-primary-hover:#2ea043;--color-primary-highlight:#0d2c14;\n");
        cssBuilder.append("  --color-accent:#58a6ff;--color-accent-hover:#388bfd;--color-warning:#d29922;\n");
        cssBuilder.append("  --color-error:#f85149;--color-purple:#bc8cff;\n");
        cssBuilder.append("  --font-body:'Inter',system-ui,sans-serif;\n");
        cssBuilder.append("  --font-mono:'JetBrains Mono',monospace;\n");
        cssBuilder.append("  --text-xs:clamp(0.75rem,0.7rem + 0.25vw,0.875rem);\n");
        cssBuilder.append("  --text-sm:clamp(0.875rem,0.8rem + 0.35vw,1rem);\n");
        cssBuilder.append("  --text-base:clamp(1rem,0.95rem + 0.25vw,1.125rem);\n");
        cssBuilder.append("  --text-lg:clamp(1.125rem,1rem + 0.75vw,1.5rem);\n");
        cssBuilder.append("  --text-xl:clamp(1.5rem,1.2rem + 1.25vw,2.25rem);\n");
        cssBuilder.append("  --space-1:0.25rem;--space-2:0.5rem;--space-3:0.75rem;--space-4:1rem;\n");
        cssBuilder.append("  --space-5:1.25rem;--space-6:1.5rem;--space-8:2rem;--space-10:2.5rem;\n");
        cssBuilder.append("  --space-12:3rem;--space-16:4rem;\n");
        cssBuilder.append("  --radius-sm:0.375rem;--radius-md:0.5rem;--radius-lg:0.75rem;--radius-xl:1rem;\n");
        cssBuilder.append("  --radius-full:9999px;\n");
        cssBuilder.append("  --transition:180ms cubic-bezier(0.16,1,0.3,1);\n");
        cssBuilder.append("  --shadow-md:0 4px 12px rgba(0,0,0,0.4);--shadow-lg:0 12px 32px rgba(0,0,0,0.5);\n");
        cssBuilder.append("}\n\n");

        // ─── THEME VARIABLES (LIGHT) ───
        cssBuilder.append("[data-theme=\"light\"]{\n");
        cssBuilder.append("  --color-bg:#f0f6ff;--color-surface:#ffffff;--color-surface-2:#f6f8fa;\n");
        cssBuilder.append("  --color-surface-offset:#eaeef2;--color-border:#d0d7de;--color-divider:#e1e4e8;\n");
        cssBuilder.append("  --color-text:#1f2328;--color-text-muted:#57606a;--color-text-faint:#8c959f;\n");
        cssBuilder.append("  --color-primary:#1a7f37;--color-primary-hover:#116329;--color-primary-highlight:#d4efdb;\n");
        cssBuilder.append("  --color-accent:#0969da;--color-accent-hover:#0550ae;--color-warning:#9a6700;\n");
        cssBuilder.append("  --color-error:#cf222e;--color-purple:#8250df;\n");
        cssBuilder.append("  --shadow-md:0 4px 12px rgba(0,0,0,0.1);--shadow-lg:0 12px 32px rgba(0,0,0,0.15);\n");
        cssBuilder.append("}\n\n");

        // ─── BASE STYLES ───
        cssBuilder.append("*,*::before,*::after{box-sizing:border-box;margin:0;padding:0}\n");
        cssBuilder.append("html{-webkit-font-smoothing:antialiased;scroll-behavior:smooth}\n");
        cssBuilder.append("body{min-height:100dvh;font-family:var(--font-body);font-size:var(--text-base);\n");
        cssBuilder.append("  color:var(--color-text);background:var(--color-bg);line-height:1.6}\n");
        cssBuilder.append("img,canvas,video{display:block;max-width:100%;height:auto}\n");
        cssBuilder.append("button{cursor:pointer;background:none;border:none;font:inherit;color:inherit;\n");
        cssBuilder.append("  transition:color var(--transition),background var(--transition),border-color var(--transition),box-shadow var(--transition)}\n");
        cssBuilder.append("a{color:var(--color-accent);text-decoration:none}\n");
        cssBuilder.append("a:hover{text-decoration:underline}\n\n");

        // ─── LAYOUT ───
        cssBuilder.append("/* ─── LAYOUT ─── */\n");
        cssBuilder.append(".app{display:flex;flex-direction:column;min-height:100dvh}\n");
        cssBuilder.append("header{background:var(--color-surface);border-bottom:1px solid var(--color-border);\n");
        cssBuilder.append("  padding:var(--space-3) var(--space-6);display:flex;align-items:center;\n");
        cssBuilder.append("  gap:var(--space-4);position:sticky;top:0;z-index:100;box-shadow:var(--shadow-md)}\n");
        cssBuilder.append(".logo{display:flex;align-items:center;gap:var(--space-3);flex:1}\n");
        cssBuilder.append(".logo-svg{width:36px;height:36px;flex-shrink:0}\n");
        cssBuilder.append(".logo-title{font-size:var(--text-lg);font-weight:700;letter-spacing:-0.02em;line-height:1}\n");
        cssBuilder.append(".logo-sub{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono)}\n");
        cssBuilder.append(".header-actions{display:flex;align-items:center;gap:var(--space-2)}\n");
        cssBuilder.append(".btn-icon{width:36px;height:36px;border-radius:var(--radius-md);display:flex;\n");
        cssBuilder.append("  align-items:center;justify-content:center;color:var(--color-text-muted);\n");
        cssBuilder.append("  border:1px solid transparent}\n");
        cssBuilder.append(".btn-icon:hover{background:var(--color-surface-offset);color:var(--color-text);\n");
        cssBuilder.append("  border-color:var(--color-border)}\n");
        cssBuilder.append("main{flex:1;padding:var(--space-6);max-width:1400px;margin:0 auto;width:100%}\n");
        cssBuilder.append(".status-bar{background:var(--color-surface);border:1px solid var(--color-border);\n");
        cssBuilder.append("  border-radius:var(--radius-lg);padding:var(--space-3) var(--space-5);\n");
        cssBuilder.append("  margin-bottom:var(--space-6);display:flex;align-items:center;gap:var(--space-3);\n");
        cssBuilder.append("  font-size:var(--text-sm);font-family:var(--font-mono)}\n");
        cssBuilder.append(".status-dot{width:8px;height:8px;border-radius:50%;background:var(--color-warning);\n");
        cssBuilder.append("  flex-shrink:0;animation:pulse 2s ease-in-out infinite}\n");
        cssBuilder.append(".status-dot.ready{background:var(--color-primary);animation:none}\n");
        cssBuilder.append(".status-dot.analyzing{background:var(--color-accent);animation:pulse 1s ease-in-out infinite}\n");
        cssBuilder.append(".status-dot.error{background:var(--color-error);animation:none}\n");
        cssBuilder.append("@keyframes pulse{0%,100%{opacity:1}50%{opacity:0.4}}\n");
        cssBuilder.append(".grid{display:grid;grid-template-columns:1fr 380px;gap:var(--space-6);align-items:start}\n");
        cssBuilder.append("@media(max-width:900px){.grid{grid-template-columns:1fr}}\n\n");

        // ─── PANELS ───
        cssBuilder.append("/* ─── PANELS ─── */\n");
        cssBuilder.append(".panel{background:var(--color-surface);border:1px solid var(--color-border);\n");
        cssBuilder.append("  border-radius:var(--radius-xl);overflow:hidden}\n");
        cssBuilder.append(".panel-header{padding:var(--space-4) var(--space-5);border-bottom:1px solid var(--color-divider);\n");
        cssBuilder.append("  display:flex;align-items:center;justify-content:space-between}\n");
        cssBuilder.append(".panel-title{font-size:var(--text-sm);font-weight:600;color:var(--color-text-muted);\n");
        cssBuilder.append("  text-transform:uppercase;letter-spacing:0.08em;font-family:var(--font-mono)}\n");
        cssBuilder.append(".panel-body{padding:var(--space-5)}\n\n");

        // ─── CAMERA / CANVAS ───
        cssBuilder.append("/* ─── CAMERA / CANVAS ─── */\n");
        cssBuilder.append(".capture-area{position:relative;background:var(--color-bg);border-radius:var(--radius-lg);\n");
        cssBuilder.append("  overflow:hidden;aspect-ratio:16/9;display:flex;align-items:center;justify-content:center}\n");
        cssBuilder.append("#videoEl{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}\n");
        cssBuilder.append("#annotationCanvas{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}\n");
        cssBuilder.append(".capture-placeholder{display:flex;flex-direction:column;align-items:center;gap:var(--space-3);\n");
        cssBuilder.append("  color:var(--color-text-faint);text-align:center;padding:var(--space-8)}\n");
        cssBuilder.append(".capture-placeholder svg{opacity:0.4}\n");
        cssBuilder.append(".capture-placeholder p{font-size:var(--text-sm);max-width:30ch}\n");
        cssBuilder.append(".upload-drop-zone{border:2px dashed var(--color-border);border-radius:var(--radius-lg);\n");
        cssBuilder.append("  padding:var(--space-8);text-align:center;cursor:pointer;transition:border-color var(--transition),background var(--transition)}\n");
        cssBuilder.append(".upload-drop-zone:hover{border-color:var(--color-accent);background:rgba(88,166,255,0.05)}\n");
        cssBuilder.append(".upload-drop-zone.dragover{border-color:var(--color-primary);background:rgba(63,185,80,0.05)}\n");
        cssBuilder.append("#uploadedCanvas{border-radius:var(--radius-lg);width:100%;height:auto;display:none}\n");
        cssBuilder.append(".upscale-controls{margin-top:var(--space-4);display:flex;align-items:center;gap:var(--space-3);flex-wrap:wrap}\n");
        cssBuilder.append(".slider-wrap{flex:1;min-width:200px}\n");
        cssBuilder.append("label.field-label{display:block;font-size:var(--text-xs);color:var(--color-text-muted);\n");
        cssBuilder.append("  margin-bottom:var(--space-1);font-family:var(--font-mono)}\n");
        cssBuilder.append("input[type=range]{width:100%;accent-color:var(--color-accent);cursor:pointer}\n");
        cssBuilder.append(".badge{display:inline-flex;align-items:center;gap:4px;padding:2px 8px;\n");
        cssBuilder.append("  border-radius:var(--radius-full);font-size:var(--text-xs);font-weight:600;\n");
        cssBuilder.append("  font-family:var(--font-mono)}\n");
        cssBuilder.append(".badge-green{background:var(--color-primary-highlight);color:var(--color-primary)}\n");
        cssBuilder.append(".badge-blue{background:rgba(88,166,255,0.15);color:var(--color-accent)}\n");
        cssBuilder.append(".badge-yellow{background:rgba(210,153,34,0.15);color:var(--color-warning)}\n");
        cssBuilder.append(".badge-red{background:rgba(248,81,73,0.15);color:var(--color-error)}\n");
        cssBuilder.append(".badge-purple{background:rgba(188,140,255,0.15);color:var(--color-purple)}\n\n");

        // ─── BUTTONS ───
        cssBuilder.append("/* ─── BUTTONS ─── */\n");
        cssBuilder.append(".btn{display:inline-flex;align-items:center;justify-content:center;gap:var(--space-2);\n");
        cssBuilder.append("  padding:var(--space-2) var(--space-5);border-radius:var(--radius-md);\n");
        cssBuilder.append("  font-size:var(--text-sm);font-weight:600;border:1px solid transparent;\n");
        cssBuilder.append("  transition:background var(--transition),border-color var(--transition),box-shadow var(--transition)}\n");
        cssBuilder.append(".btn:disabled{opacity:0.4;cursor:not-allowed}\n");
        cssBuilder.append(".btn-primary{background:var(--color-primary);color:#fff;border-color:var(--color-primary)}\n");
        cssBuilder.append(".btn-primary:hover:not(:disabled){background:var(--color-primary-hover)}\n");
        cssBuilder.append(".btn-secondary{background:var(--color-surface-offset);color:var(--color-text);\n");
        cssBuilder.append("  border-color:var(--color-border)}\n");
        cssBuilder.append(".btn-secondary:hover:not(:disabled){border-color:var(--color-accent);color:var(--color-accent)}\n");
        cssBuilder.append(".btn-danger{background:rgba(248,81,73,0.1);color:var(--color-error);border-color:var(--color-error)}\n");
        cssBuilder.append(".btn-danger:hover:not(:disabled){background:rgba(248,81,73,0.2)}\n");
        cssBuilder.append(".btn-group{display:flex;gap:var(--space-2);flex-wrap:wrap;margin-top:var(--space-4)}\n\n");

        // ─── TABS ───
        cssBuilder.append("/* ─── TABS ─── */\n");
        cssBuilder.append(".tabs{display:flex;gap:2px;background:var(--color-surface-offset);padding:3px;\n");
        cssBuilder.append("  border-radius:var(--radius-md);margin-bottom:var(--space-5)}\n");
        cssBuilder.append(".tab{flex:1;padding:var(--space-2) var(--space-3);border-radius:calc(var(--radius-md) - 2px);\n");
        cssBuilder.append("  font-size:var(--text-xs);font-weight:600;color:var(--color-text-muted);\n");
        cssBuilder.append("  transition:background var(--transition),color var(--transition)}\n");
        cssBuilder.append(".tab.active{background:var(--color-surface);color:var(--color-text);box-shadow:var(--shadow-md)}\n");
        cssBuilder.append(".tab:hover:not(.active){color:var(--color-text)}\n");
        cssBuilder.append(".tab-content{display:none}.tab-content.active{display:block}\n\n");

        // ─── RESULTS ───
        cssBuilder.append("/* ─── RESULTS ─── */\n");
        cssBuilder.append(".result-list{display:flex;flex-direction:column;gap:var(--space-2)}\n");
        cssBuilder.append(".result-item{background:var(--color-surface-2);border:1px solid var(--color-border);\n");
        cssBuilder.append("  border-radius:var(--radius-md);padding:var(--space-3) var(--space-4);\n");
        cssBuilder.append("  display:flex;align-items:flex-start;gap:var(--space-3)}\n");
        cssBuilder.append(".result-item.highlight{border-color:var(--color-primary);background:var(--color-primary-highlight)}\n");
        cssBuilder.append(".result-icon{font-size:1.4em;flex-shrink:0;line-height:1}\n");
        cssBuilder.append(".result-info{flex:1;min-width:0}\n");
        cssBuilder.append(".result-name{font-weight:600;font-size:var(--text-sm)}\n");
        cssBuilder.append(".result-meta{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono);margin-top:2px}\n");
        cssBuilder.append(".result-conf{font-size:var(--text-xs);font-family:var(--font-mono);font-weight:700;color:var(--color-primary)}\n");
        cssBuilder.append(".conf-bar-wrap{margin-top:var(--space-1);height:3px;background:var(--color-surface-offset);\n");
        cssBuilder.append("  border-radius:var(--radius-full);overflow:hidden}\n");
        cssBuilder.append(".conf-bar{height:100%;background:var(--color-primary);border-radius:var(--radius-full);\n");
        cssBuilder.append("  transition:width 0.5s ease}\n");
        cssBuilder.append(".empty-state{display:flex;flex-direction:column;align-items:center;gap:var(--space-3);\n");
        cssBuilder.append("  padding:var(--space-10) var(--space-6);color:var(--color-text-faint);text-align:center}\n");
        cssBuilder.append(".empty-state svg{opacity:0.3}\n");
        cssBuilder.append(".empty-state p{font-size:var(--text-sm);max-width:28ch}\n\n");

        // ─── AI PROMPT AREA ───
        cssBuilder.append("/* ─── AI PROMPT AREA ─── */\n");
        cssBuilder.append(".ai-result{background:var(--color-surface-2);border:1px solid var(--color-border);\n");
        cssBuilder.append("  border-radius:var(--radius-md);padding:var(--space-4);margin-top:var(--space-3);\n");
        cssBuilder.append("  font-size:var(--text-sm);line-height:1.7;max-height:400px;overflow-y:auto;\n");
        cssBuilder.append("  white-space:pre-wrap;font-family:var(--font-mono)}\n");
        cssBuilder.append(".ai-result.loading{color:var(--color-text-muted)}\n");
        cssBuilder.append("textarea.prompt-input{width:100%;background:var(--color-surface-offset);\n");
        cssBuilder.append("  border:1px solid var(--color-border);border-radius:var(--radius-md);\n");
        cssBuilder.append("  padding:var(--space-3);color:var(--color-text);font-size:var(--text-sm);\n");
        cssBuilder.append("  font-family:var(--font-body);resize:vertical;min-height:80px;\n");
        cssBuilder.append("  transition:border-color var(--transition)}\n");
        cssBuilder.append("textarea.prompt-input:focus{outline:none;border-color:var(--color-accent)}\n");
        cssBuilder.append("select.select-input{width:100%;background:var(--color-surface-offset);\n");
        cssBuilder.append("  border:1px solid var(--color-border);border-radius:var(--radius-md);\n");
        cssBuilder.append("  padding:var(--space-2) var(--space-3);color:var(--color-text);\n");
        cssBuilder.append("  font-size:var(--text-sm);appearance:none;cursor:pointer;\n");
        cssBuilder.append("  transition:border-color var(--transition)}\n");
        cssBuilder.append("select.select-input:focus{outline:none;border-color:var(--color-accent)}\n");
        cssBuilder.append(".form-row{margin-bottom:var(--space-4)}\n");
        cssBuilder.append(".api-key-wrap{position:relative}\n");
        cssBuilder.append("input.text-input{width:100%;background:var(--color-surface-offset);\n");
        cssBuilder.append("  border:1px solid var(--color-border);border-radius:var(--radius-md);\n");
        cssBuilder.append("  padding:var(--space-2) var(--space-3);color:var(--color-text);font-size:var(--text-sm);\n");
        cssBuilder.append("  transition:border-color var(--transition)}\n");
        cssBuilder.append("input.text-input:focus{outline:none;border-color:var(--color-accent)}\n\n");

        // ─── PIXEL INSPECTOR ───
        cssBuilder.append("/* ─── PIXEL INSPECTOR ─── */\n");
        cssBuilder.append(".pixel-inspector{display:flex;flex-direction:column;gap:var(--space-3)}\n");
        cssBuilder.append(".magnifier-wrap{position:relative;cursor:crosshair}\n");
        cssBuilder.append("#magnifierCanvas{width:100%;border-radius:var(--radius-md);border:1px solid var(--color-border);\n");
        cssBuilder.append("  background:var(--color-bg)}\n");
        cssBuilder.append(".pixel-info{background:var(--color-surface-2);border:1px solid var(--color-border);\n");
        cssBuilder.append("  border-radius:var(--radius-md);padding:var(--space-3);font-family:var(--font-mono);\n");
        cssBuilder.append("  font-size:var(--text-xs);display:grid;grid-template-columns:1fr 1fr;gap:var(--space-2)}\n");
        cssBuilder.append(".pixel-info-item span:first-child{color:var(--color-text-muted)}\n");
        cssBuilder.append(".pixel-info-item span:last-child{color:var(--color-text);font-weight:600}\n");
        cssBuilder.append(".color-swatch{width:24px;height:24px;border-radius:var(--radius-sm);\n");
        cssBuilder.append("  border:1px solid var(--color-border);display:inline-block;vertical-align:middle;margin-right:6px}\n\n");

        // ─── PROGRESS ───
        cssBuilder.append("/* ─── PROGRESS ─── */\n");
        cssBuilder.append(".progress-wrap{margin-top:var(--space-3)}\n");
        cssBuilder.append(".progress-label{font-size:var(--text-xs);color:var(--color-text-muted);font-family:var(--font-mono);\n");
        cssBuilder.append("  margin-bottom:var(--space-1);display:flex;justify-content:space-between}\n");
        cssBuilder.append(".progress-bar-bg{height:4px;background:var(--color-surface-offset);border-radius:var(--radius-full);overflow:hidden}\n");
        cssBuilder.append(".progress-bar-fill{height:100%;background:linear-gradient(90deg,var(--color-accent),var(--color-primary));\n");
        cssBuilder.append("  border-radius:var(--radius-full);transition:width 0.3s ease;width:0%}\n");
        cssBuilder.append(".shimmer{background:linear-gradient(90deg,var(--color-surface-offset) 25%,var(--color-surface-2) 50%,var(--color-surface-offset) 75%);\n");
        cssBuilder.append("  background-size:200% 100%;animation:shimmer 1.5s ease-in-out infinite;border-radius:var(--radius-sm)}\n");
        cssBuilder.append("@keyframes shimmer{0%{background-position:-200% 0}100%{background-position:200% 0}}\n");
        cssBuilder.append(".skeleton-line{height:1em;margin-bottom:var(--space-2)}\n");
        cssBuilder.append(".model-badge{display:inline-flex;align-items:center;gap:4px;padding:1px 6px;\n");
        cssBuilder.append("  border-radius:3px;font-size:10px;font-weight:700;font-family:var(--font-mono);\n");
        cssBuilder.append("  background:rgba(88,166,255,0.15);color:var(--color-accent);margin-left:6px}\n");
        cssBuilder.append(".divider{height:1px;background:var(--color-divider);margin:var(--space-4) 0}\n");
        cssBuilder.append(".help-text{font-size:var(--text-xs);color:var(--color-text-faint);margin-top:var(--space-1);line-height:1.5}\n");
        cssBuilder.append(".chip-row{display:flex;flex-wrap:wrap;gap:var(--space-2);margin-top:var(--space-3)}\n");
        cssBuilder.append(".chip{padding:3px 10px;background:var(--color-surface-offset);border:1px solid var(--color-border);\n");
        cssBuilder.append("  border-radius:var(--radius-full);font-size:var(--text-xs);cursor:pointer;\n");
        cssBuilder.append("  transition:background var(--transition),border-color var(--transition)}\n");
        cssBuilder.append(".chip:hover{border-color:var(--color-accent);color:var(--color-accent)}\n");
        cssBuilder.append(".chip.active{background:rgba(88,166,255,0.15);border-color:var(--color-accent);color:var(--color-accent)}\n");

        // ─── FOOTER ───
        cssBuilder.append("footer{padding:var(--space-4) var(--space-6);border-top:1px solid var(--color-border);\n");
        cssBuilder.append("  display:flex;align-items:center;justify-content:space-between;font-size:var(--text-xs);\n");
        cssBuilder.append("  color:var(--color-text-faint);font-family:var(--font-mono);background:var(--color-surface)}\n");

        // Write to file
        Files.writeString(Path.of(outputPath), cssBuilder.toString());
    }

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Usage: java VisionCheckCSSGenerator <output-file-path>");
            System.exit(1);
        }

        String outputPath = args[0];
        try {
            generateAndWriteCSS(outputPath);
            System.out.println("CSS file generated successfully at: " + outputPath);
        } catch (IOException e) {
            System.err.println("Error writing CSS file: " + e.getMessage());
            System.exit(2);
        }
    }
}
