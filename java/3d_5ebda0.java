// abstraction-provenance: {"artifact_sha256": "340423191643fa83f6c1b7c565ae1d3e4fc22042fa288e17b71457681b093289", "source_sha256": "c68034c85ce14f18292f1162828a6ecd1766818c4fcd0a7a0db8737a45528f27", "target_language": "java"}
// 3d_5ebda0.css — portiert nach java
// Quelle: css, Projects@abstractions:css/3d_5ebda0.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.FileWriter;
import java.io.IOException;
import java.nio.file.Path;

public class CSSGenerator {

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Bitte geben Sie den Dateipfad als Argument an.");
            System.exit(1);
        }

        String filePath = args[0];

        try (FileWriter writer = new FileWriter(Path.of(filePath).toFile())) {
            writeCSS(writer);
            System.out.println("CSS erfolgreich in " + filePath + " geschrieben.");
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der CSS-Datei: " + e.getMessage());
            System.exit(1);
        }
    }

    private static void writeCSS(FileWriter writer) throws IOException {
        // Root-Variablen für helles Design
        writer.write(":root {\n");
        writer.write("  --bg: #fbfaf7;\n");
        writer.write("  --panel: #fff;\n");
        writer.write("  --line: #e6e3dc;\n");
        writer.write("  --text: #16191d;\n");
        writer.write("  --muted: #5f6773;\n");
        writer.write("  --ac: #6d5bd0;\n");
        writer.write("  --buehne: #0e1420;\n");
        writer.write("  --buehne-line: #1d2739;\n");
        writer.write("  color-scheme: light;\n");
        writer.write("}\n\n");

        // Media Query für dunkles Design
        writer.write("@media (prefers-color-scheme: dark) {\n");
        writer.write("  :root {\n");
        writer.write("    --bg: #0f1115;\n");
        writer.write("    --panel: #171a21;\n");
        writer.write("    --line: #262b36;\n");
        writer.write("    --text: #f2f4f8;\n");
        writer.write("    --muted: #9aa3b2;\n");
        writer.write("    color-scheme: dark;\n");
        writer.write("  }\n");
        writer.write("}\n\n");

        // Globale Box-Sizing Regel
        writer.write("* {\n");
        writer.write("  box-sizing: border-box;\n");
        writer.write("}\n\n");

        // Body-Stil
        writer.write("body {\n");
        writer.write("  margin: 0;\n");
        writer.write("  background: var(--bg);\n");
        writer.write("  color: var(--text);\n");
        writer.write("  font: 15px/1.55 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif;\n");
        writer.write("}\n\n");

        // Wrap-Klasse
        writer.write(".wrap {\n");
        writer.write("  max-width: 1240px;\n");
        writer.write("  margin: 0 auto;\n");
        writer.write("  padding: 34px 22px 60px;\n");
        writer.write("}\n\n");

        // Technik-Klasse
        writer.write(".technik {\n");
        writer.write("  font-size: 12px;\n");
        writer.write("  font-weight: 700;\n");
        writer.write("  letter-spacing: .1em;\n");
        writer.write("  text-transform: uppercase;\n");
        writer.write("  color: var(--ac);\n");
        writer.write("  margin: 0 0 10px;\n");
        writer.write("}\n\n");

        // Überschrift h1
        writer.write("h1 {\n");
        writer.write("  font-size: clamp(30px, 5vw, 52px);\n");
        writer.write("  line-height: 1.05;\n");
        writer.write("  margin: 0 0 14px;\n");
        writer.write("  letter-spacing: -.03em;\n");
        writer.write("}\n\n");

        // Lede-Klasse
        writer.write(".lede {\n");
        writer.write("  font-size: 16.5px;\n");
        writer.write("  color: var(--muted);\n");
        writer.write("  max-width: 62ch;\n");
        writer.write("  margin: 0 0 26px;\n");
        writer.write("}\n\n");

        // Raster-Klasse
        writer.write(".raster {\n");
        writer.write("  display: grid;\n");
        writer.write("  grid-template-columns: minmax(0, 1fr) 288px;\n");
        writer.write("  gap: 18px;\n");
        writer.write("  align-items: start;\n");
        writer.write("}\n\n");

        // Media Query für kleine Bildschirme
        writer.write("@media (max-width: 880px) {\n");
        writer.write("  .raster {\n");
        writer.write("    grid-template-columns: 1fr;\n");
        writer.write("  }\n");
        writer.write("}\n\n");

        // Bühnen-Klasse
        writer.write(".buehne {\n");
        writer.write("  position: relative;\n");
        writer.write("  background: var(--buehne);\n");
        writer.write("  border-radius: 14px;\n");
        writer.write("  overflow: hidden;\n");
        writer.write("  min-height: 520px;\n");
        writer.write("  aspect-ratio: 16/11;\n");
        writer.write("}\n\n");

        // Canvas innerhalb der Bühne
        writer.write(".buehne canvas {\n");
        writer.write("  display: block;\n");
        writer.write("  width: 100%;\n");
        writer.write("  height: 100%;\n");
        writer.write("}\n\n");

        // Knöpfe-Klasse
        writer.write(".knoepfe {\n");
        writer.write("  position: absolute;\n");
        writer.write("  top: 14px;\n");
        writer.write("  right: 14px;\n");
        writer.write("  display: flex;\n");
        writer.write("  gap: 8px;\n");
        writer.write("  z-index: 2;\n");
        writer.write("}\n\n");

        // Button-Stil
        writer.write("button {\n");
        writer.write("  font: inherit;\n");
        writer.write("  font-size: 14px;\n");
        writer.write("  font-weight: 650;\n");
        writer.write("  padding: 9px 14px;\n");
        writer.write("  border-radius: 9px;\n");
        writer.write("  border: 1px solid var(--line);\n");
        writer.write("  background: var(--panel);\n");
        writer.write("  color: var(--text);\n");
        writer.write("  cursor: pointer;\n");
        writer.write("}\n\n");

        // Hover-Effekt auf Buttons
        writer.write("button:hover {\n");
        writer.write("  border-color: var(--ac);\n");
        writer.write("}\n\n");

        // Aktiver Button-Zustand
        writer.write("button[aria-pressed=\"true\"] {\n");
        writer.write("  background: var(--ac);\n");
        writer.write("  border-color: var(--ac);\n");
        writer.write("  color: #fff;\n");
        writer.write("}\n\n");

        // Karten-Klasse
        writer.write(".karte {\n");
        writer.write("  background: var(--panel);\n");
        writer.write("  border: 1px solid var(--line);\n");
        writer.write("  border-radius: 14px;\n");
        writer.write("  padding: 20px;\n");
        writer.write("}\n\n");

        // Überschrift h2 innerhalb der Karte
        writer.write(".karte h2 {\n");
        writer.write("  font-size: 11px;\n");
        writer.write("  font-weight: 700;\n");
        writer.write("  letter-spacing: .09em;\n");
        writer.write("  text-transform: uppercase;\n");
        writer.write("  color: var(--muted);\n");
        writer.write("  margin: 0 0 12px;\n");
        writer.write("}\n\n");

        // Überschrift h3 innerhalb der Karte
        writer.write(".karte h3 {\n");
        writer.write("  font-size: 23px;\n");
        writer.write("  margin: 0 0 4px;\n");
        writer.write("  letter-spacing: -.02em;\n");
        writer.write("}\n\n");

        // Sub-Klasse innerhalb der Karte
        writer.write(".karte .sub {\n");
        writer.write("  color: var(--muted);\n");
        writer.write("  margin: 0 0 18px;\n");
        writer.write("  font-size: 14.5px;\n");
        writer.write("}\n\n");

        // Feld-Klasse
        writer.write(".feld {\n");
        writer.write("  border-top: 1px solid var(--line);\n");
        writer.write("  padding: 12px 0 0;\n");
        writer.write("  margin: 0 0 12px;\n");
        writer.write("}\n\n");

        // Definitionsterm innerhalb des Feldes
        writer.write(".feld dt {\n");
        writer.write("  font-size: 11px;\n");
        writer.write("  font-weight: 700;\n");
        writer.write("  letter-spacing: .08em;\n");
        writer.write("  text-transform: uppercase;\n");
        writer.write("  color: var(--muted);\n");
        writer.write("  margin: 0 0 3px;\n");
        writer.write("}\n\n");

        // Definitionsbeschreibung innerhalb des Feldes
        writer.write(".feld dd {\n");
        writer.write("  margin: 0;\n");
        writer.write("  font-weight: 650;\n");
        writer.write("}\n\n");

        // Blättern-Klasse
        writer.write(".blaettern {\n");
        writer.write("  display: flex;\n");
        writer.write("  gap: 8px;\n");
        writer.write("  margin-top: 16px;\n");
        writer.write("}\n\n");

        // Buttons innerhalb von Blättern
        writer.write(".blaettern button {\n");
        writer.write("  flex: 1;\n");
        writer.write("  text-align: center;\n");
        writer.write("  line-height: 1.25;\n");
        writer.write("  padding: 11px 8px;\n");
        writer.write("}\n\n");

        // Legenden-Klasse
        writer.write(".legende {\n");
        writer.write("  display: flex;\n");
        writer.write("  gap: 22px;\n");
        writer.write("  flex-wrap: wrap;\n");
        writer.write("  margin: 16px 0 0;\n");
        writer.write("  font-size: 13.5px;\n");
        writer.write("  color: var(--muted);\n");
        writer.write("}\n\n");

        // Span innerhalb der Legende
        writer.write(".legende span {\n");
        writer.write("  display: inline-flex;\n");
        writer.write("  align-items: center;\n");
        writer.write("  gap: 9px;\n");
        writer.write("}\n\n");

        // Strich-Klasse
        writer.write(".strich {\n");
        writer.write("  width: 30px;\n");
        writer.write("  height: 0;\n");
        writer.write("  border-top-width: 3px;\n");
        writer.write("  border-top-style: solid;\n");
        writer.write("  display: inline-block;\n");
        writer.write("}\n\n");

        // Fuß-Klasse
        writer.write(".fuss {\n");
        writer.write("  margin: 14px 0 0;\n");
        writer.write("  font-size: 13px;\n");
        writer.write("  color: var(--muted);\n");
        writer.write("  max-width: 80ch;\n");
        writer.write("}\n\n");

        // Fehler-Klasse
        writer.write(".fehler {\n");
        writer.write("  padding: 40px;\n");
        writer.write("  text-align: center;\n");
        writer.write("  color: var(--muted);\n");
        writer.write("}\n\n");

        // Link-Stil
        writer.write("a {\n");
        writer.write("  color: var(--ac);\n");
        writer.write("}\n");
    }
}
