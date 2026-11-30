// abstraction-provenance: {"artifact_sha256": "10cfa968612edda197fffc76b42260263709d747d33c6286f32eca37c3bca9bf", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "c"}
// tiktok-embed-viewer.css — portiert nach c
// Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

void write_css_to_file(FILE *file) {
    fprintf(file, "/* abstraction-provenance: {\"artifact_sha256\": \"bfde9f0eb82297708981cc80ed4b76c79832035e1a0b424619cf99b89f43d7a3\", \"source_sha256\": \"acf0fac539f0a8aaf291ce2cdb6ca15cda4a6a1087f02b8e0c2854bd81fa82b3\", \"target_language\": \"css\"} */\n");
    fprintf(file, "/* tiktok-embed-viewer.html — portiert nach css */\n");
    fprintf(file, "/* Quelle: html, Projects@Telegram-Monitor:plugin/tiktok-embed-viewer.html */\n");
    fprintf(file, "/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */\n\n");

    fprintf(file, ":root{\n");
    fprintf(file, "  --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n");
    fprintf(file, "  --accent:#25f4ee; --accent2:#fe2c55; --ok:#22c55e; --off:#6b7280;\n");
    fprintf(file, "  color-scheme: dark;\n");
    fprintf(file, "}\n");
    
    fprintf(file, "@media (prefers-color-scheme: light){\n");
    fprintf(file, "  :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }\n");
    fprintf(file, "}\n");
    
    fprintf(file, "*{box-sizing:border-box}\n");
    
    fprintf(file, "body{margin:0;background:var(--bg);color:var(--text);\n");
    fprintf(file, "     font:15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
    
    fprintf(file, ".wrap{max-width:1120px;margin:0 auto;padding:16px}\n");
    
    fprintf(file, "header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:14px}\n");
    
    fprintf(file, "h1{font-size:17px;margin:0;font-weight:650}\n");
    
    fprintf(file, ".badge{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:700;\n");
    fprintf(file, "       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}\n");
    
    fprintf(file, ".badge.live{background:var(--accent2);color:#fff}\n");
    
    fprintf(file, ".badge .dot{width:7px;height:7px;border-radius:50%%;background:currentColor}\n");
    
    fprintf(file, ".badge.live .dot{animation:pulse 1.6s infinite}\n");
    
    fprintf(file, "@keyframes pulse{0%%,100%%{opacity:1}50%%{opacity:.25}}\n");
    
    fprintf(file, "input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);\n");
    fprintf(file, "                    background:var(--card);color:var(--text);padding:8px 11px}\n");
    
    fprintf(file, "button{cursor:pointer;font-weight:600}\n");
    
    fprintf(file, "button.primary{background:var(--accent2);border-color:var(--accent2);color:#fff}\n");
    
    fprintf(file, ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:12px}\n");
    
    fprintf(file, ".grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(260px,1fr);gap:14px}\n");
    
    fprintf(file, "@media (max-width:860px){ .grid{grid-template-columns:1fr} }\n");
    
    fprintf(file, ".card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}\n");
    
    fprintf(file, ".player{position:relative;width:100%%;aspect-ratio:9/16;max-height:78vh;background:#000;\n");
    fprintf(file, "        border-radius:12px;overflow:hidden;border:1px solid var(--line)}\n");
    
    fprintf(file, ".player iframe{position:absolute;inset:0;width:100%%;height:100%%;border:0}\n");
    
    fprintf(file, ".placeholder{position:absolute;inset:0;display:flex;flex-direction:column;gap:8px;\n");
    fprintf(file, "             align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:24px}\n");
    
    fprintf(file, "h2{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);\n");
    fprintf(file, "   margin:0 0 8px;font-weight:600}\n");
    
    fprintf(file, ".meta{color:var(--muted);font-size:13px}\n");
    
    fprintf(file, ".stream{display:flex;gap:10px;padding:7px 0;border-bottom:1px solid var(--line);font-size:13.5px}\n");
    
    fprintf(file, ".stream:last-child{border-bottom:0}\n");
    
    fprintf(file, ".stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}\n");
    
    fprintf(file, ".stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\n");
    
    fprintf(file, ".stream.now{color:var(--accent2);font-weight:600}\n");
    
    fprintf(file, ".note{font-size:12.5px;color:var(--muted);margin-top:10px;line-height:1.45}\n");
    
    fprintf(file, "a{color:var(--accent2)} a:hover{text-decoration:underline}\n");
    
    fprintf(file, ".err{background:#3a1d22;border:1px solid #5c2a33;color:#ffb4c0;padding:9px 12px;\n");
    fprintf(file, "     border-radius:8px;font-size:13px;margin-bottom:10px}\n");
    
    fprintf(file, "@media (prefers-color-scheme: light){ .err{background:#fdeceb;border-color:#f5c6c2;color:#b91c1c} }\n");
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <ausgabedatei>\n", argv[0]);
        return 1;
    }

    FILE *output_file = fopen(argv[1], "w");
    if (!output_file) {
        perror("Fehler beim Öffnen der Ausgabedatei");
        return 1;
    }

    write_css_to_file(output_file);
    fclose(output_file);

    return 0;
}
