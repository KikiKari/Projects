// abstraction-provenance: {"artifact_sha256": "e718ec89a8f92a297065a27e73bfd411819bf88e2271a93994e11d9380a1b41c", "source_sha256": "85c10749ac4985dfb3dc810211a5e3ccc7a7f2467f05476cc255a24ddf0989a8", "target_language": "java"}
// telegram-monitor-uebersicht.css — portiert nach java
// Quelle: css, Projects@abstractions:css/telegram-monitor-uebersicht.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.FileWriter;
import java.io.IOException;
import java.nio.file.Path;

public class TelegramMonitorUebersichtCSS {

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Bitte geben Sie den Pfad zur Ausgabedatei an.");
            System.exit(1);
        }

        String outputPath = args[0];

        try (FileWriter writer = new FileWriter(Path.of(outputPath).toFile())) {
            writer.write(generateCSS());
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der CSS-Datei: " + e.getMessage());
            System.exit(1);
        }
    }

    private static String generateCSS() {
        StringBuilder css = new StringBuilder();

        // Kommentare
        css.append("/* abstraction-provenance: {\"artifact_sha256\": \"5b8cfaaba77e653e13e5534372bd3b6fd0149728a758265aafaff7c082e0de88\", \"source_sha256\": \"bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4\", \"target_language\": \"css\"} */\n");
        css.append("/* telegram-monitor-uebersicht.html — portiert nach css */\n");
        css.append("/* Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html */\n");
        css.append("/* Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py */\n\n");

        // Root-Variablen
        css.append(":root{\n");
        css.append("  --bg:#ffffff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#6b7280;\n");
        css.append("  --accent:#2481cc; --accent-soft:#e8f2fb; --discord:#5865f2; --discord-soft:#eceefe;\n");
        css.append("  --ok:#15803d; --ok-soft:#e7f6ec; --err:#b91c1c; --err-soft:#fdeceb;\n");
        css.append("  --warn:#b45309; --warn-soft:#fdf3e3;\n");
        css.append("  color-scheme: light;\n");
        css.append("}\n\n");

        // Globale Styles
        css.append("*{box-sizing:border-box}\n");
        css.append("body{margin:0;background:var(--bg);color:var(--text);\n");
        css.append("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n\n");

        // Wrap
        css.append(".wrap{max-width:940px;margin:0 auto;padding:4px 2px 40px}\n\n");

        // Überschriften
        css.append("h1{font-size:20px;margin:0 0 4px}\n");
        css.append("h2{font-size:14px;margin:26px 0 10px;text-transform:uppercase;letter-spacing:.05em;\n");
        css.append("   color:var(--muted);font-weight:650}\n\n");

        // Subtitle
        css.append(".sub{color:var(--muted);font-size:13px;margin:0 0 12px}\n\n");

        // Bar
        css.append(".bar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin:12px 0 6px}\n\n");

        // Formularelemente
        css.append("select,input{font:inherit;border:1px solid var(--line);border-radius:8px;padding:7px 10px;\n");
        css.append("             background:var(--bg);color:var(--text)}\n");
        css.append("button{font:inherit;font-weight:600;border:1px solid var(--line);background:var(--bg);\n");
        css.append("       color:var(--text);border-radius:8px;padding:7px 13px;cursor:pointer}\n");
        css.append("button.primary{background:var(--accent);border-color:var(--accent);color:#fff}\n");
        css.append("button:disabled{opacity:.55;cursor:default}\n\n");

        // Live-Anzeige
        css.append(".live{display:inline-flex;align-items:center;gap:7px;font-size:12.5px;color:var(--muted);\n");
        css.append("      font-weight:600}\n");
        css.append(".dot{width:9px;height:9px;border-radius:50%;background:var(--ok);\n");
        css.append("     animation:pulse 1.8s infinite}\n");
        css.append(".dot.paused{background:var(--muted);animation:none}\n");
        css.append(".dot.err{background:var(--err);animation:none}\n");
        css.append("@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}\n\n");

        // Chips
        css.append(".chips{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 4px}\n");
        css.append(".chip{font-size:11.5px;padding:3px 9px;border-radius:99px;background:var(--ok-soft);\n");
        css.append("      color:var(--ok);font-weight:650}\n");
        css.append(".chip.off{background:var(--soft);color:var(--muted)}\n");
        css.append(".chip.mode{background:var(--accent-soft);color:var(--accent)}\n");
        css.append(".chip.warn{background:var(--warn-soft);color:var(--warn)}\n\n");

        // Cards
        css.append(".card{border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin-bottom:10px}\n");
        css.append(".head{display:flex;gap:11px;align-items:flex-start}\n");
        css.append(".avatar{width:38px;height:38px;border-radius:50%;object-fit:cover;background:var(--soft);flex:none}\n");
        css.append(".title{font-weight:650;font-size:15px;display:flex;gap:7px;align-items:center;flex-wrap:wrap}\n");
        css.append(".meta{color:var(--muted);font-size:12.5px;margin-top:2px}\n");
        css.append(".desc{font-size:13.5px;margin-top:7px;white-space:pre-wrap}\n\n");

        // Tags
        css.append(".tag{font-size:11px;padding:2px 7px;border-radius:5px;background:var(--soft);\n");
        css.append("     color:var(--muted);font-weight:650}\n");
        css.append(".tag.tg{background:var(--accent-soft);color:var(--accent)}\n");
        css.append(".tag.dc{background:var(--discord-soft);color:var(--discord)}\n");
        css.append(".tag.ok{background:var(--ok-soft);color:var(--ok)}\n");
        css.append(".tag.no{background:var(--err-soft);color:var(--err)}\n\n");

        // Score
        css.append(".score{font-variant-numeric:tabular-nums;font-size:11.5px;color:var(--muted);\n");
        css.append("       border:1px solid var(--line);border-radius:5px;padding:1px 6px}\n\n");

        // Stream
        css.append(".stream{max-height:430px;overflow:auto;border:1px solid var(--line);border-radius:10px;\n");
        css.append("        padding:4px 12px;margin-top:11px;background:var(--soft)}\n");
        css.append(".post{border-left:3px solid var(--accent-soft);padding:6px 0 6px 11px;margin:9px 0;\n");
        css.append("      background:var(--bg);border-radius:0 6px 6px 0;padding-right:8px}\n");
        css.append(".post.fresh{border-left-color:var(--ok);background:#f3fbf5}\n");
        css.append(".when{color:var(--muted);font-size:12px}\n");
        css.append(".txt{font-size:13.5px;white-space:pre-wrap;margin-top:3px;word-break:break-word}\n");
        css.append(".reac{font-size:12px;color:var(--muted);margin-top:4px}\n\n");

        // Badges
        css.append(".new-badge{background:var(--ok);color:#fff;font-size:10.5px;font-weight:700;\n");
        css.append("           padding:1px 6px;border-radius:4px;margin-left:6px}\n\n");

        // Empty State
        css.append(".empty{color:var(--muted);border:1px dashed var(--line);border-radius:10px;\n");
        css.append("       padding:16px;text-align:center;font-size:13.5px}\n\n");

        // Error Box
        css.append(".errbox{background:var(--err-soft);border:1px solid #f5c6c2;color:var(--err);\n");
        css.append("        padding:9px 12px;border-radius:8px;font-size:13px;margin-top:8px}\n\n");

        // Note
        css.append(".note{background:var(--soft);border:1px solid var(--line);border-radius:10px;\n");
        css.append("      padding:12px 14px;font-size:13.5px;color:var(--muted);margin-top:18px}\n");
        css.append(".note b{color:var(--text)}\n\n");

        // Code
        css.append("code{background:var(--soft);padding:1px 5px;border-radius:4px;font-size:12.5px;\n");
        css.append("     font-family:ui-monospace,SFMono-Regular,Menlo,monospace}\n\n");

        // Links
        css.append("a{color:var(--accent);text-decoration:none} a:hover{text-decoration:underline}\n\n");

        // Details/Summary
        css.append("details{margin-top:20px;border:1px solid var(--line);border-radius:12px;padding:12px 14px}\n");
        css.append("summary{cursor:pointer;font-weight:650;font-size:14px}\n");

        return css.toString();
    }
}
