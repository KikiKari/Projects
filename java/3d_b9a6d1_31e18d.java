// abstraction-provenance: {"artifact_sha256": "615c89c57f7e0e3dc33bdd4a62fddb8d7f03fe0eaf6b0bd1649a74d8d82f271d", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "java"}
// 3d_b9a6d1.css — portiert nach java
// Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.FileWriter;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

public class CSSGenerator {
    
    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Bitte geben Sie den Dateipfad als Parameter an.");
            System.exit(1);
        }
        
        String filePath = args[0];
        List<String> cssLines = generateCSS();
        
        try (FileWriter writer = new FileWriter(filePath)) {
            for (String line : cssLines) {
                writer.write(line + "\n");
            }
            System.out.println("CSS erfolgreich in " + filePath + " geschrieben.");
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei: " + e.getMessage());
            System.exit(1);
        }
    }
    
    private static List<String> generateCSS() {
        List<String> lines = new ArrayList<>();
        
        // Kommentare
        lines.add("/* abstraction-provenance: {\"artifact_sha256\": \"44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a\", \"source_sha256\": \"b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3\", \"target_language\": \"css\"} */");
        lines.add("/* 3d.html — portiert nach css */");
        lines.add("/* Quelle: html, Projects@clawhub:public/3d.html */");
        lines.add("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */");
        lines.add("");
        
        // Root-Variablen
        lines.add(":root{");
        lines.add("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;");
        lines.add("  --ac:#f5654a; --buehne:#0e1420; --buehne-line:#1d2739;");
        lines.add("  color-scheme: light;");
        lines.add("}");
        lines.add("");
        
        // Dark Mode Media Query
        lines.add("@media (prefers-color-scheme: dark){");
        lines.add("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;");
        lines.add("         color-scheme: dark; }");
        lines.add("}");
        lines.add("");
        
        // Globale Styles
        lines.add("*{box-sizing:border-box}");
        lines.add("");
        lines.add("body{margin:0;background:var(--bg);color:var(--text);");
        lines.add("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}");
        lines.add("");
        lines.add(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}");
        lines.add("");
        
        // Technik-Klasse
        lines.add(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;");
        lines.add("         color:var(--ac);margin:0 0 10px}");
        lines.add("");
        
        // Überschrift h1
        lines.add("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}");
        lines.add("");
        
        // Lede-Klasse
        lines.add(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}");
        lines.add("");
        
        // Raster-Layout
        lines.add(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}");
        lines.add("");
        
        // Responsive Raster
        lines.add("@media (max-width:880px){ ");
        lines.add("  .raster{grid-template-columns:1fr} ");
        lines.add("}");
        lines.add("");
        
        // Bühne
        lines.add(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;");
        lines.add("        min-height:520px;aspect-ratio:16/11}");
        lines.add("");
        lines.add(".buehne canvas{display:block;width:100%;height:100%}");
        lines.add("");
        
        // Knöpfe
        lines.add(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}");
        lines.add("");
        
        // Button-Styling
        lines.add("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;");
        lines.add("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}");
        lines.add("");
        lines.add("button:hover{border-color:var(--ac)}");
        lines.add("");
        lines.add("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}");
        lines.add("");
        
        // Karte
        lines.add(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}");
        lines.add("");
        lines.add(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;");
        lines.add("          color:var(--muted);margin:0 0 12px}");
        lines.add("");
        lines.add(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}");
        lines.add("");
        lines.add(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}");
        lines.add("");
        
        // Felder (Description Lists)
        lines.add(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}");
        lines.add("");
        lines.add(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;");
        lines.add("         color:var(--muted);margin:0 0 3px}");
        lines.add("");
        lines.add(".feld dd{margin:0;font-weight:650}");
        lines.add("");
        
        // Blättern-Navigation
        lines.add(".blaettern{display:flex;gap:8px;margin-top:16px}");
        lines.add("");
        lines.add(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}");
        lines.add("");
        
        // Legende
        lines.add(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}");
        lines.add("");
        lines.add(".legende span{display:inline-flex;align-items:center;gap:9px}");
        lines.add("");
        lines.add(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}");
        lines.add("");
        
        // Fußzeile
        lines.add(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}");
        lines.add("");
        
        // Fehlermeldung
        lines.add(".fehler{padding:40px;text-align:center;color:var(--muted)}");
        lines.add("");
        
        // Links
        lines.add("a{color:var(--ac)}");
        
        return lines;
    }
}
