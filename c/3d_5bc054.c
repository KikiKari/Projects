// abstraction-provenance: {"artifact_sha256": "1db1f21798e63f2b39afb8e41d2b071301ed1a1f4d6f10552a9a91514c28dd1c", "source_sha256": "95227f9e2ba2e2e41094409499e5b03a4109244c9be8a8c229adb9da8e8d8b95", "target_language": "c"}
// 3d_5bc054.css — portiert nach c
// Quelle: css, Projects@abstractions:css/3d_5bc054.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

void write_css_file(const char* filename) {
    FILE* file = fopen(filename, "w");
    if (!file) {
        perror("Fehler beim Öffnen der Datei");
        exit(EXIT_FAILURE);
    }

    // Schreiben des CSS-Inhalts
    fprintf(file, "/* abstraction-provenance: {\"artifact_sha256\": \"806a7f648acc5639f9e94bb0b8f19f97f1b94965abcc01a4c7381ea591616f48\", \"source_sha256\": \"5bc0543222393c29f2fc00ec7f76c45b3a68ffa6cf0bb3850c18dd51a0a99b13\", \"target_language\": \"css\"} */\n");
    fprintf(file, "/* 3d.html — portiert nach css */\n");
    fprintf(file, "/* Quelle: html, Projects@tagesstatus-live-public:public/3d.html */\n");
    fprintf(file, "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n");

    fprintf(file, ":root{\n");
    fprintf(file, "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n");
    fprintf(file, "  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;\n");
    fprintf(file, "  color-scheme: light;\n");
    fprintf(file, "}\n");
    
    fprintf(file, "@media (prefers-color-scheme: dark){\n");
    fprintf(file, "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n");
    fprintf(file, "         color-scheme: dark; }\n");
    fprintf(file, "}\n");
    
    fprintf(file, "*{box-sizing:border-box}\n");
    
    fprintf(file, "body{margin:0;background:var(--bg);color:var(--text);\n");
    fprintf(file, "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
    
    fprintf(file, ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n");
    
    fprintf(file, ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n");
    fprintf(file, "         color:var(--ac);margin:0 0 10px}\n");
    
    fprintf(file, "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n");
    
    fprintf(file, ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n");
    
    fprintf(file, ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n");
    
    fprintf(file, "@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n");
    
    fprintf(file, ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n");
    fprintf(file, "        min-height:520px;aspect-ratio:16/11}\n");
    
    fprintf(file, ".buehne canvas{display:block;width:100%%;height:100%%}\n");
    
    fprintf(file, ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n");
    
    fprintf(file, "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n");
    fprintf(file, "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n");
    
    fprintf(file, "button:hover{border-color:var(--ac)}\n");
    
    fprintf(file, "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n");
    
    fprintf(file, ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n");
    
    fprintf(file, ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n");
    fprintf(file, "          color:var(--muted);margin:0 0 12px}\n");
    
    fprintf(file, ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n");
    
    fprintf(file, ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n");
    
    fprintf(file, ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n");
    
    fprintf(file, ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n");
    fprintf(file, "         color:var(--muted);margin:0 0 3px}\n");
    
    fprintf(file, ".feld dd{margin:0;font-weight:650}\n");
    
    fprintf(file, ".blaettern{display:flex;gap:8px;margin-top:16px}\n");
    
    fprintf(file, ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n");
    
    fprintf(file, ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n");
    
    fprintf(file, ".legende span{display:inline-flex;align-items:center;gap:9px}\n");
    
    fprintf(file, ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n");
    
    fprintf(file, ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n");
    
    fprintf(file, ".fehler{padding:40px;text-align:center;color:var(--muted)}\n");
    
    fprintf(file, "a{color:var(--ac)}\n");

    fclose(file);
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <dateiname>\n", argv[0]);
        exit(EXIT_FAILURE);
    }

    write_css_file(argv[1]);
    printf("CSS-Datei '%s' erfolgreich erstellt.\n", argv[1]);

    return EXIT_SUCCESS;
}
