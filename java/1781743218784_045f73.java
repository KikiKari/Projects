// abstraction-provenance: {"artifact_sha256": "020e886c6c2f1f210e4e1df0a41b26e69e8971be6ea1e8a5ccd69558fd8f7321", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "java"}
// 1781743218784.css — portiert nach java
// Quelle: css, Projects@abstractions:css/1781743218784.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.FileWriter;
import java.io.IOException;
import java.nio.file.Path;

public class CssGenerator {

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Usage: java CssGenerator <output-file>");
            System.exit(1);
        }
        
        String outputFile = args[0];
        try {
            generateCss(outputFile);
            System.out.println("CSS file generated successfully: " + outputFile);
        } catch (IOException e) {
            System.err.println("Error generating CSS file: " + e.getMessage());
            System.exit(1);
        }
    }

    private static void generateCss(String outputFile) throws IOException {
        StringBuilder css = new StringBuilder();
        
        // Add comments
        css.append("/* abstraction-provenance: {\"artifact_sha256\": \"0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64\", \"source_sha256\": \"2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641\", \"target_language\": \"css\"} */\n");
        css.append("/* 1781743218784.html — portiert nach css */\n");
        css.append("/* Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html */\n");
        css.append("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n");
        
        // Root variables
        css.append(":root {\n");
        css.append("  color-scheme: light;\n");
        css.append("  --ink: #1b1c1f;\n");
        css.append("  --muted: #6c6e75;\n");
        css.append("  --faint: #9a9ca3;\n");
        css.append("  --card: #fff;\n");
        css.append("  --line: #e9eaee;\n");
        css.append("  --accent: #5b5bd6;\n");
        css.append("  --accent2: #7c5cff;\n");
        css.append("  --ok: #22a06b;\n");
        css.append("  --err: #e0533d;\n");
        css.append("  --radius: 16px;\n");
        css.append("  --shadow: 0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);\n");
        css.append("}\n\n");
        
        // Universal selector
        css.append("* {\n");
        css.append("  box-sizing: border-box;\n");
        css.append("}\n\n");
        
        // Body styles
        css.append("body {\n");
        css.append("  margin: 0;\n");
        css.append("  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;\n");
        css.append("  color: var(--ink);\n");
        css.append("  min-height: 100vh;\n");
        css.append("  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);\n");
        css.append("  background-attachment: fixed;\n");
        css.append("}\n\n");
        
        // Wrap styles
        css.append(".wrap {\n");
        css.append("  max-width: 820px;\n");
        css.append("  margin: 0 auto;\n");
        css.append("  padding: 24px 18px 70px;\n");
        css.append("}\n\n");
        
        // Brand styles
        css.append(".brand {\n");
        css.append("  display: flex;\n");
        css.append("  align-items: center;\n");
        css.append("  gap: 12px;\n");
        css.append("  margin-bottom: 4px;\n");
        css.append("}\n\n");
        
        // Mark styles
        css.append(".mark {\n");
        css.append("  width: 32px;\n");
        css.append("  height: 32px;\n");
        css.append("  border-radius: 9px;\n");
        css.append("  background: linear-gradient(135deg,var(--accent),var(--accent2));\n");
        css.append("  box-shadow: 0 4px 12px rgba(91,91,214,.35);\n");
        css.append("  position: relative;\n");
        css.append("  flex: 0 0 auto;\n");
        css.append("}\n\n");
        
        css.append(".mark:after {\n");
        css.append("  content: \"\";\n");
        css.append("  position: absolute;\n");
        css.append("  inset: 8px;\n");
        css.append("  border-radius: 4px;\n");
        css.append("  border: 2px solid rgba(255,255,255,.92);\n");
        css.append("}\n\n");
        
        // H1 styles
        css.append("h1 {\n");
        css.append("  font-size: 21px;\n");
        css.append("  margin: 0;\n");
        css.append("  font-weight: 700;\n");
        css.append("}\n\n");
        
        // Sub styles
        css.append(".sub {\n");
        css.append("  color: var(--muted);\n");
        css.append("  font-size: 13px;\n");
        css.append("  margin: 2px 0 16px;\n");
        css.append("}\n\n");
        
        // Card styles
        css.append(".card {\n");
        css.append("  background: var(--card);\n");
        css.append("  border: 1px solid var(--line);\n");
        css.append("  border-radius: var(--radius);\n");
        css.append("  box-shadow: var(--shadow);\n");
        css.append("  padding: 16px;\n");
        css.append("  margin-bottom: 14px;\n");
        css.append("}\n\n");
        
        css.append(".card h2 {\n");
        css.append("  font-size: 14px;\n");
        css.append("  margin: 0 0 10px;\n");
        css.append("}\n\n");
        
        // Label styles
        css.append("label.lab {\n");
        css.append("  display: block;\n");
        css.append("  font-size: 12px;\n");
        css.append("  font-weight: 600;\n");
        css.append("  color: var(--muted);\n");
        css.append("  margin: 8px 0 3px;\n");
        css.append("}\n\n");
        
        // Input and textarea styles
        css.append("input, textarea {\n");
        css.append("  width: 100%;\n");
        css.append("  font-size: 13px;\n");
        css.append("  padding: 8px 10px;\n");
        css.append("  border: 1px solid var(--line);\n");
        css.append("  border-radius: 9px;\n");
        css.append("  font-family: ui-monospace,Menlo,Consolas,monospace;\n");
        css.append("  background: #fff;\n");
        css.append("}\n\n");
        
        css.append("textarea {\n");
        css.append("  min-height: 90px;\n");
        css.append("  white-space: pre;\n");
        css.append("  overflow: auto;\n");
        css.append("}\n\n");
        
        // Row styles
        css.append(".row {\n");
        css.append("  display: flex;\n");
        css.append("  gap: 8px;\n");
        css.append("  flex-wrap: wrap;\n");
        css.append("  align-items: center;\n");
        css.append("}\n\n");
        
        // Button styles
        css.append(".btn {\n");
        css.append("  font-size: 13px;\n");
        css.append("  font-weight: 600;\n");
        css.append("  padding: 8px 14px;\n");
        css.append("  border: 1px solid var(--line);\n");
        css.append("  border-radius: 10px;\n");
        css.append("  background: #fff;\n");
        css.append("  cursor: pointer;\n");
        css.append("  box-shadow: var(--shadow);\n");
        css.append("  transition: transform .1s;\n");
        css.append("}\n\n");
        
        css.append(".btn:hover {\n");
        css.append("  transform: translateY(-1px);\n");
        css.append("}\n\n");
        
        css.append(".btn.primary {\n");
        css.append("  background: linear-gradient(135deg,var(--accent),var(--accent2));\n");
        css.append("  color: #fff;\n");
        css.append("  border-color: transparent;\n");
        css.append("}\n\n");
        
        css.append(".btn.sm {\n");
        css.append("  padding: 5px 9px;\n");
        css.append("  font-size: 12px;\n");
        css.append("}\n\n");
        
        // Message styles
        css.append(".msg {\n");
        css.append("  font-size: 12px;\n");
        css.append("  margin-left: 6px;\n");
        css.append("}\n\n");
        
        css.append(".msg.ok {\n");
        css.append("  color: var(--ok);\n");
        css.append("}\n\n");
        
        css.append(".msg.err {\n");
        css.append("  color: var(--err);\n");
        css.append("}\n\n");
        
        // Prov styles
        css.append(".prov {\n");
        css.append("  border: 1px solid var(--line);\n");
        css.append("  border-radius: 12px;\n");
        css.append("  padding: 10px 12px;\n");
        css.append("  margin-bottom: 10px;\n");
        css.append("}\n\n");
        
        css.append(".prov h3 {\n");
        css.append("  margin: 0 0 6px;\n");
        css.append("  font-size: 13.5px;\n");
        css.append("  display: flex;\n");
        css.append("  align-items: center;\n");
        css.append("  gap: 8px;\n");
        css.append("}\n\n");
        
        // KV styles
        css.append(".kv {\n");
        css.append("  display: grid;\n");
        css.append("  grid-template-columns: 180px 1fr auto;\n");
        css.append("  gap: 6px;\n");
        css.append("  margin: 4px 0;\n");
        css.append("  align-items: center;\n");
        css.append("}\n\n");
        
        css.append(".kv input {\n");
        css.append("  font-size: 12px;\n");
        css.append("  padding: 5px 7px;\n");
        css.append("}\n\n");
        
        css.append(".kv .k {\n");
        css.append("  color: var(--muted);\n");
        css.append("  font-weight: 600;\n");
        css.append("}\n\n");
        
        // Muted styles
        css.append(".muted {\n");
        css.append("  color: var(--faint);\n");
        css.append("  font-size: 13px;\n");
        css.append("}\n\n");
        
        // Hide styles
        css.append(".hide {\n");
        css.append("  display: none;\n");
        css.append("}\n\n");
        
        // Foot styles
        css.append(".foot {\n");
        css.append("  color: var(--faint);\n");
        css.append("  font-size: 11.5px;\n");
        css.append("  text-align: center;\n");
        css.append("  margin-top: 18px;\n");
        css.append("  line-height: 1.5;\n");
        css.append("}\n\n");
        
        // Anchor styles
        css.append("a {\n");
        css.append("  color: var(--accent);\n");
        css.append("}\n");
        
        // Write to file
        try (FileWriter writer = new FileWriter(outputFile)) {
            writer.write(css.toString());
        }
    }
}
