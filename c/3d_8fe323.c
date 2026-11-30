// abstraction-provenance: {"artifact_sha256": "b998dff509960fc27eb1b27982bd2e81a7745be76be8bab591ae8d1d399c1d82", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "c"}
// 3d_8fe323.css — portiert nach c
// Quelle: css, Projects@abstractions:css/3d_8fe323.css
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
    fprintf(file,
        "/* abstraction-provenance: {\"artifact_sha256\": \"e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee\", \"source_sha256\": \"8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097\", \"target_language\": \"css\"} */\n"
        "/* 3d.html — portiert nach css */\n"
        "/* Quelle: html, Projects@abstractions:public/3d.html */\n"
        "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"
        
        ":root{\n"
        "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n"
        "  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;\n"
        "  color-scheme: light;\n"
        "}\n"
        "@media (prefers-color-scheme: dark){\n"
        "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n"
        "         color-scheme: dark; }\n"
        "}\n"
        "*{box-sizing:border-box}\n"
        "body{margin:0;background:var(--bg);color:var(--text);\n"
        "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n"
        ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n"
        ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n"
        "         color:var(--ac);margin:0 0 10px}\n"
        "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n"
        ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n"
        ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n"
        "@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n"
        ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n"
        "        min-height:520px;aspect-ratio:16/11}\n"
        ".buehne canvas{display:block;width:100%%;height:100%%}\n"
        ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n"
        "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n"
        "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n"
        "button:hover{border-color:var(--ac)}\n"
        "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n"
        ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n"
        ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n"
        "          color:var(--muted);margin:0 0 12px}\n"
        ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n"
        ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n"
        ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n"
        ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n"
        "         color:var(--muted);margin:0 0 3px}\n"
        ".feld dd{margin:0;font-weight:650}\n"
        ".blaettern{display:flex;gap:8px;margin-top:16px}\n"
        ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n"
        ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n"
        ".legende span{display:inline-flex;align-items:center;gap:9px}\n"
        ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n"
        ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n"
        ".fehler{padding:40px;text-align:center;color:var(--muted)}\n"
        "a{color:var(--ac)}\n"
    );

    fclose(file);
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <dateiname>\n", argv[0]);
        return EXIT_FAILURE;
    }

    write_css_file(argv[1]);
    
    printf("CSS-Datei '%s' erfolgreich erstellt.\n", argv[1]);
    return EXIT_SUCCESS;
}
