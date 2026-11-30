// abstraction-provenance: {"artifact_sha256": "35e1bbf99b7fc5437b783312460d6a5e12b0e008811239d605d6c2e4aa157672", "source_sha256": "d814b5fa581b3080572e19531ba742ecaaed31a441357b0bd0b5136aaeffef55", "target_language": "java"}
// 3d_053a4a.css — portiert nach java
// Quelle: css, Projects@abstractions:css/3d_053a4a.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.FileWriter;
import java.io.IOException;
import java.util.Formatter;

public class CSSGenerator {
    
    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Bitte geben Sie einen Dateinamen als Parameter an.");
            System.exit(1);
        }
        
        String filename = args[0];
        generateCSS(filename);
    }
    
    private static void generateCSS(String filename) {
        try (FileWriter writer = new FileWriter(filename)) {
            Formatter formatter = new Formatter(writer);
            
            // Kommentare
            formatter.format("/* abstraction-provenance: {\"artifact_sha256\": \"39cdf1facfd3e19cbdc0a91042ca5c2d9248515a0591722e7c3e16b8d47a2712\", \"source_sha256\": \"053a4a25365c46b29ec10a81cfe903f6e9ea862724535da32839a93d5c3823f8\", \"target_language\": \"css\"} */\n");
            formatter.format("/* 3d.html — portiert nach css */\n");
            formatter.format("/* Quelle: html, Projects@python-hardener:public/3d.html */\n");
            formatter.format("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n");
            
            // Root Variablen
            formatter.format(":root{\n");
            formatter.format("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n");
            formatter.format("  --ac:#b45309; --buehne:#0e1420; --buehne-line:#1d2739;\n");
            formatter.format("  color-scheme: light;\n");
            formatter.format("}\n");
            
            // Dark Mode
            formatter.format("@media (prefers-color-scheme: dark){\n");
            formatter.format("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n");
            formatter.format("         color-scheme: dark; }\n");
            formatter.format("}\n");
            
            // Allgemeine Styles
            formatter.format("*{box-sizing:border-box}\n");
            formatter.format("body{margin:0;background:var(--bg);color:var(--text);\n");
            formatter.format("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
            formatter.format(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n");
            
            // Technik
            formatter.format(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n");
            formatter.format("         color:var(--ac);margin:0 0 10px}\n");
            
            // Überschriften
            formatter.format("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n");
            formatter.format(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n");
            
            // Raster
            formatter.format(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n");
            formatter.format("@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n");
            
            // Bühne
            formatter.format(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n");
            formatter.format("        min-height:520px;aspect-ratio:16/11}\n");
            formatter.format(".buehne canvas{display:block;width:100%;height:100%}\n");
            
            // Knöpfe
            formatter.format(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n");
            formatter.format("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n");
            formatter.format("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n");
            formatter.format("button:hover{border-color:var(--ac)}\n");
            formatter.format("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n");
            
            // Karte
            formatter.format(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n");
            formatter.format(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n");
            formatter.format("          color:var(--muted);margin:0 0 12px}\n");
            formatter.format(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n");
            formatter.format(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n");
            
            // Feld
            formatter.format(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n");
            formatter.format(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n");
            formatter.format("         color:var(--muted);margin:0 0 3px}\n");
            formatter.format(".feld dd{margin:0;font-weight:650}\n");
            
            // Blättern
            formatter.format(".blaettern{display:flex;gap:8px;margin-top:16px}\n");
            formatter.format(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n");
            
            // Legende
            formatter.format(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n");
            formatter.format(".legende span{display:inline-flex;align-items:center;gap:9px}\n");
            formatter.format(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n");
            
            // Fuß und Fehler
            formatter.format(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n");
            formatter.format(".fehler{padding:40px;text-align:center;color:var(--muted)}\n");
            
            // Link
            formatter.format("a{color:var(--ac)}\n");
            
            formatter.close();
            System.out.println("CSS-Datei erfolgreich erstellt: " + filename);
            
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der CSS-Datei: " + e.getMessage());
            System.exit(1);
        }
    }
}
