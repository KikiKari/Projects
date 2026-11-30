// abstraction-provenance: {"artifact_sha256": "705d792aeac34ae9d5e4efbe8612d52026f21302efa227c0ae41d8b9044b54b6", "source_sha256": "95227f9e2ba2e2e41094409499e5b03a4109244c9be8a8c229adb9da8e8d8b95", "target_language": "cpp"}
// 3d_5bc054.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/3d_5bc054.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>

void writeCSS(const std::string& filename) {
    std::ofstream file(filename);
    if (!file.is_open()) {
        std::cerr << "Fehler beim Öffnen der Datei: " << filename << std::endl;
        return;
    }

    // Schreibe den CSS-Inhalt
    file << "/* abstraction-provenance: {\"artifact_sha256\": \"806a7f648acc5639f9e94bb0b8f19f97f1b94965abcc01a4c7381ea591616f48\", \"source_sha256\": \"5bc0543222393c29f2fc00ec7f76c45b3a68ffa6cf0bb3850c18dd51a0a99b13\", \"target_language\": \"css\"} */\n";
    file << "/* 3d.html — portiert nach css */\n";
    file << "/* Quelle: html, Projects@tagesstatus-live-public:public/3d.html */\n";
    file << "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n";

    file << ":root{\n";
    file << "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n";
    file << "  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;\n";
    file << "  color-scheme: light;\n";
    file << "}\n";
    
    file << "@media (prefers-color-scheme: dark){\n";
    file << "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n";
    file << "         color-scheme: dark; }\n";
    file << "}\n";
    
    file << "*{box-sizing:border-box}\n";
    
    file << "body{margin:0;background:var(--bg);color:var(--text);\n";
    file << "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n";
    
    file << ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n";
    
    file << ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n";
    file << "         color:var(--ac);margin:0 0 10px}\n";
    
    file << "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n";
    
    file << ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n";
    
    file << ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n";
    
    file << "@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n";
    
    file << ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n";
    file << "        min-height:520px;aspect-ratio:16/11}\n";
    
    file << ".buehne canvas{display:block;width:100%;height:100%}\n";
    
    file << ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n";
    
    file << "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n";
    file << "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n";
    
    file << "button:hover{border-color:var(--ac)}\n";
    
    file << "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n";
    
    file << ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n";
    
    file << ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n";
    file << "          color:var(--muted);margin:0 0 12px}\n";
    
    file << ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n";
    
    file << ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n";
    
    file << ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n";
    
    file << ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n";
    file << "         color:var(--muted);margin:0 0 3px}\n";
    
    file << ".feld dd{margin:0;font-weight:650}\n";
    
    file << ".blaettern{display:flex;gap:8px;margin-top:16px}\n";
    
    file << ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n";
    
    file << ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n";
    
    file << ".legende span{display:inline-flex;align-items:center;gap:9px}\n";
    
    file << ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n";
    
    file << ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n";
    
    file << ".fehler{padding:40px;text-align:center;color:var(--muted)}\n";
    
    file << "a{color:var(--ac)}\n";

    file.close();
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Verwendung: " << argv[0] << " <ausgabedatei>" << std::endl;
        return 1;
    }

    writeCSS(argv[1]);
    return 0;
}
