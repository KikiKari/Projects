// abstraction-provenance: {"artifact_sha256": "175875a660acb5ebdf4afad82e6d687d908ebd48264b5bfb5a38bdd8b9564920", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "go"}
// 1781743218784.css — portiert nach go
// Quelle: css, Projects@abstractions:css/1781743218784.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"os"
	"strings"
)

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintf(os.Stderr, "Usage: %s <output-file>\n", os.Args[0])
		os.Exit(1)
	}

	filename := os.Args[1]
	
	css := generateCSS()
	
	err := os.WriteFile(filename, []byte(css), 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error writing to file: %v\n", err)
		os.Exit(1)
	}
}

func generateCSS() string {
	var builder strings.Builder
	
	builder.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64\", \"source_sha256\": \"2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641\", \"target_language\": \"css\"} */\n")
	builder.WriteString("/* 1781743218784.html — portiert nach css */\n")
	builder.WriteString("/* Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html */\n")
	builder.WriteString("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n")
	
	builder.WriteString(":root {\n")
	builder.WriteString("  color-scheme: light;\n")
	builder.WriteString("  --ink: #1b1c1f;\n")
	builder.WriteString("  --muted: #6c6e75;\n")
	builder.WriteString("  --faint: #9a9ca3;\n")
	builder.WriteString("  --card: #fff;\n")
	builder.WriteString("  --line: #e9eaee;\n")
	builder.WriteString("  --accent: #5b5bd6;\n")
	builder.WriteString("  --accent2: #7c5cff;\n")
	builder.WriteString("  --ok: #22a06b;\n")
	builder.WriteString("  --err: #e0533d;\n")
	builder.WriteString("  --radius: 16px;\n")
	builder.WriteString("  --shadow: 0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("* {\n")
	builder.WriteString("  box-sizing: border-box;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("body {\n")
	builder.WriteString("  margin: 0;\n")
	builder.WriteString("  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;\n")
	builder.WriteString("  color: var(--ink);\n")
	builder.WriteString("  min-height: 100vh;\n")
	builder.WriteString("  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);\n")
	builder.WriteString("  background-attachment: fixed;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".wrap {\n")
	builder.WriteString("  max-width: 820px;\n")
	builder.WriteString("  margin: 0 auto;\n")
	builder.WriteString("  padding: 24px 18px 70px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".brand {\n")
	builder.WriteString("  display: flex;\n")
	builder.WriteString("  align-items: center;\n")
	builder.WriteString("  gap: 12px;\n")
	builder.WriteString("  margin-bottom: 4px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".mark {\n")
	builder.WriteString("  width: 32px;\n")
	builder.WriteString("  height: 32px;\n")
	builder.WriteString("  border-radius: 9px;\n")
	builder.WriteString("  background: linear-gradient(135deg,var(--accent),var(--accent2));\n")
	builder.WriteString("  box-shadow: 0 4px 12px rgba(91,91,214,.35);\n")
	builder.WriteString("  position: relative;\n")
	builder.WriteString("  flex: 0 0 auto;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".mark:after {\n")
	builder.WriteString("  content: \"\";\n")
	builder.WriteString("  position: absolute;\n")
	builder.WriteString("  inset: 8px;\n")
	builder.WriteString("  border-radius: 4px;\n")
	builder.WriteString("  border: 2px solid rgba(255,255,255,.92);\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("h1 {\n")
	builder.WriteString("  font-size: 21px;\n")
	builder.WriteString("  margin: 0;\n")
	builder.WriteString("  font-weight: 700;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".sub {\n")
	builder.WriteString("  color: var(--muted);\n")
	builder.WriteString("  font-size: 13px;\n")
	builder.WriteString("  margin: 2px 0 16px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".card {\n")
	builder.WriteString("  background: var(--card);\n")
	builder.WriteString("  border: 1px solid var(--line);\n")
	builder.WriteString("  border-radius: var(--radius);\n")
	builder.WriteString("  box-shadow: var(--shadow);\n")
	builder.WriteString("  padding: 16px;\n")
	builder.WriteString("  margin-bottom: 14px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".card h2 {\n")
	builder.WriteString("  font-size: 14px;\n")
	builder.WriteString("  margin: 0 0 10px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("label.lab {\n")
	builder.WriteString("  display: block;\n")
	builder.WriteString("  font-size: 12px;\n")
	builder.WriteString("  font-weight: 600;\n")
	builder.WriteString("  color: var(--muted);\n")
	builder.WriteString("  margin: 8px 0 3px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("input, textarea {\n")
	builder.WriteString("  width: 100%;\n")
	builder.WriteString("  font-size: 13px;\n")
	builder.WriteString("  padding: 8px 10px;\n")
	builder.WriteString("  border: 1px solid var(--line);\n")
	builder.WriteString("  border-radius: 9px;\n")
	builder.WriteString("  font-family: ui-monospace,Menlo,Consolas,monospace;\n")
	builder.WriteString("  background: #fff;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("textarea {\n")
	builder.WriteString("  min-height: 90px;\n")
	builder.WriteString("  white-space: pre;\n")
	builder.WriteString("  overflow: auto;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".row {\n")
	builder.WriteString("  display: flex;\n")
	builder.WriteString("  gap: 8px;\n")
	builder.WriteString("  flex-wrap: wrap;\n")
	builder.WriteString("  align-items: center;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".btn {\n")
	builder.WriteString("  font-size: 13px;\n")
	builder.WriteString("  font-weight: 600;\n")
	builder.WriteString("  padding: 8px 14px;\n")
	builder.WriteString("  border: 1px solid var(--line);\n")
	builder.WriteString("  border-radius: 10px;\n")
	builder.WriteString("  background: #fff;\n")
	builder.WriteString("  cursor: pointer;\n")
	builder.WriteString("  box-shadow: var(--shadow);\n")
	builder.WriteString("  transition: transform .1s;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".btn:hover {\n")
	builder.WriteString("  transform: translateY(-1px);\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".btn.primary {\n")
	builder.WriteString("  background: linear-gradient(135deg,var(--accent),var(--accent2));\n")
	builder.WriteString("  color: #fff;\n")
	builder.WriteString("  border-color: transparent;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".btn.sm {\n")
	builder.WriteString("  padding: 5px 9px;\n")
	builder.WriteString("  font-size: 12px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".msg {\n")
	builder.WriteString("  font-size: 12px;\n")
	builder.WriteString("  margin-left: 6px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".msg.ok {\n")
	builder.WriteString("  color: var(--ok);\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".msg.err {\n")
	builder.WriteString("  color: var(--err);\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".prov {\n")
	builder.WriteString("  border: 1px solid var(--line);\n")
	builder.WriteString("  border-radius: 12px;\n")
	builder.WriteString("  padding: 10px 12px;\n")
	builder.WriteString("  margin-bottom: 10px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".prov h3 {\n")
	builder.WriteString("  margin: 0 0 6px;\n")
	builder.WriteString("  font-size: 13.5px;\n")
	builder.WriteString("  display: flex;\n")
	builder.WriteString("  align-items: center;\n")
	builder.WriteString("  gap: 8px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".kv {\n")
	builder.WriteString("  display: grid;\n")
	builder.WriteString("  grid-template-columns: 180px 1fr auto;\n")
	builder.WriteString("  gap: 6px;\n")
	builder.WriteString("  margin: 4px 0;\n")
	builder.WriteString("  align-items: center;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".kv input {\n")
	builder.WriteString("  font-size: 12px;\n")
	builder.WriteString("  padding: 5px 7px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".kv .k {\n")
	builder.WriteString("  color: var(--muted);\n")
	builder.WriteString("  font-weight: 600;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".muted {\n")
	builder.WriteString("  color: var(--faint);\n")
	builder.WriteString("  font-size: 13px;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".hide {\n")
	builder.WriteString("  display: none;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString(".foot {\n")
	builder.WriteString("  color: var(--faint);\n")
	builder.WriteString("  font-size: 11.5px;\n")
	builder.WriteString("  text-align: center;\n")
	builder.WriteString("  margin-top: 18px;\n")
	builder.WriteString("  line-height: 1.5;\n")
	builder.WriteString("}\n\n")
	
	builder.WriteString("a {\n")
	builder.WriteString("  color: var(--accent);\n")
	builder.WriteString("}\n")
	
	return builder.String()
}
