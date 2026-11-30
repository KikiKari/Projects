// abstraction-provenance: {"artifact_sha256": "b6f38dc232bdd691447c26c40ce555a6cb4a80c0f0235510b6596108492ba99a", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "c"}
// 3d_b9a6d1.css — portiert nach c
// Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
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

    fprintf(file,
        "/* abstraction-provenance: {\"artifact_sha256\": \"44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a\", \"source_sha256\": \"b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3\", \"target_language\": \"css\"} */\n"
        "/* 3d.html — portiert nach css */\n"
        "/* Quelle: html, Projects@clawhub:public/3d.html */\n"
        "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"

        ":root{\n"
        "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n"
        "  --ac:#f5654a; --buehne:#0e1420; --buehne-line:#1d2739;\n"
        "  color-scheme: light;\n"
        "}\n\n"

        "@media (prefers-color-scheme: dark){\n"
        "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n"
        "         color-scheme: dark; }\n"
        "}\n\n"

        "*{box-sizing:border-box}\n\n"

        "body{margin:0;background:var(--bg);color:var(--text);\n"
        "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n\n"

        ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n\n"

        ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n"
        "         color:var(--ac);margin:0 0 10px}\n\n"

        "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n\n"

        ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n\n"

        ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n\n"

        "@media (max-width:880px){ \n"
        "  .raster{grid-template-columns:1fr} \n"
        "}\n\n"

        ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n"
        "        min-height:520px;aspect-ratio:16/11}\n\n"

        ".buehne canvas{display:block;width:100%%;height:100%%}\n\n"

        ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n\n"

        "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n"
        "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n\n"

        "button:hover{border-color:var(--ac)}\n\n"

        "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n\n"

        ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n\n"

        ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n"
        "          color:var(--muted);margin:0 0 12px}\n\n"

        ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n\n"

        ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n\n"

        ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n\n"

        ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n"
        "         color:var(--muted);margin:0 0 3px}\n\n"

        ".feld dd{margin:0;font-weight:650}\n\n"

        ".blaettern{display:flex;gap:8px;margin-top:16px}\n\n"

        ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n\n"

        ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n\n"

        ".legende span{display:inline-flex;align-items:center;gap:9px}\n\n"

        ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n\n"

        ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n\n"

        ".fehler{padding:40px;text-align:center;color:var(--muted)}\n\n"

        "a{color:var(--ac)}\n");

    fclose(file);
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <ausgabedatei.css>\n", argv[0]);
        return EXIT_FAILURE;
    }

    write_css_file(argv[1]);
    return EXIT_SUCCESS;
}
