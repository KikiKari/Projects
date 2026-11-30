// abstraction-provenance: {"artifact_sha256": "af6366e3120108edace1f6cdccd23800b5d5a3a36f16e147a5fee53c129bec12", "source_sha256": "77f32f8d00a7c0f8387135a3233e4f5f03342f3470c47ea503d8081f71b8c9fd", "target_language": "java"}
// 3d.css — portiert nach java
// Quelle: css, Projects@abstractions:css/3d.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.FileWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Paths;

public class CSSGenerator {

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Bitte geben Sie den Pfad zur Ausgabedatei an.");
            System.exit(1);
        }

        String outputPath = args[0];
        try {
            generateCSS(outputPath);
            System.out.println("CSS erfolgreich generiert: " + outputPath);
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der CSS-Datei: " + e.getMessage());
            System.exit(1);
        }
    }

    private static void generateCSS(String outputPath) throws IOException {
        StringBuilder css = new StringBuilder();

        // Kommentare
        css.append("/* abstraction-provenance: {\"artifact_sha256\": \"b19f0892bbfb0737bd3f85b00419d84851499531edc000a1d931d93703697507\", \"source_sha256\": \"1af3533731f49a592a9bf1403bd2219e023d0d8fc974ae8ed0223565071239ed\", \"target_language\": \"css\"} */\n");
        css.append("/* 3d.html — portiert nach css */\n");
        css.append("/* Quelle: html, Projects@MCP-Server-Monitor:public/3d.html */\n");
        css.append("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n");

        // Root-Variablen
        css.append(":root{\n");
        css.append("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n");
        css.append("  --ac:#6d5bd0; --buehne:#0e1420; --buehne-line:#1d2739;\n");
        css.append("  color-scheme: light;\n");
        css.append("}\n");

        // Dark Mode
        css.append("@media (prefers-color-scheme: dark){\n");
        css.append("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n");
        css.append("         color-scheme: dark; }\n");
        css.append("}\n");

        // Allgemeine Styles
        css.append("*{box-sizing:border-box}\n");
        css.append("body{margin:0;background:var(--bg);color:var(--text);\n");
        css.append("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
        css.append(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n");

        // Technik
        css.append(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n");
        css.append("         color:var(--ac);margin:0 0 10px}\n");

        // Überschriften
        css.append("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n");
        css.append(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n");

        // Raster
        css.append(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n");
        css.append("@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n");

        // Bühne
        css.append(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n");
        css.append("        min-height:520px;aspect-ratio:16/11}\n");
        css.append(".buehne canvas{display:block;width:100%;height:100%}\n");

        // Knöpfe
        css.append(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n");
        css.append("button{font:inherit;font-size:14px;font-weight:600;padding:9px 14px;border-radius:9px;\n");
        css.append("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n");
        css.append("button:hover{border-color:var(--ac)}\n");
        css.append("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n");

        // Karte
        css.append(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n");
        css.append(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n");
        css.append("          color:var(--muted);margin:0 0 12px}\n");
        css.append(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n");
        css.append(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n");

        // Felder
        css.append(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n");
        css.append(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n");
        css.append("         color:var(--muted);margin:0 0 3px}\n");
        css.append(".feld dd{margin:0;font-weight:600}\n");

        // Blättern
        css.append(".blaettern{display:flex;gap:8px;margin-top:16px}\n");
        css.append(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n");

        // Legende
        css.append(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n");
        css.append(".legende span{display:inline-flex;align-items:center;gap:9px}\n");
        css.append(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n");

        // Fuß
        css.append(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n");
        css.append(".fehler{padding:40px;text-align:center;color:var(--muted)}\n");
        css.append("a{color:var(--ac)}\n");

        // Schreiben in Datei
        try (FileWriter writer = new FileWriter(outputPath)) {
            writer.write(css.toString());
        }
    }
}
