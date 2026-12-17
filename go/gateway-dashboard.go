// abstraction-provenance: {"artifact_sha256": "f8f9e6adb712965ec56658b7596efc08bd0b0d90f420c7ce9aec4e8786ed5b8c", "source_sha256": "ea0eb33b2baa2fe609d171d70b4b6f712df52229f647c3ac02833fc01d629d35", "target_language": "go"}
// gateway-dashboard.html — portiert nach go
// Quelle: html, OpenClaw@main:examples/gateway-dashboard.html
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"fmt"
	"os"
)

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintf(os.Stderr, "Usage: %s <output-file>\n", os.Args[0])
		os.Exit(1)
	}
	outPath := os.Args[1]
	f, err := os.Create(outPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating file: %v\n", err)
		os.Exit(1)
	}
	defer f.Close()
	w := bufio.NewWriter(f)
	defer w.Flush()

	writeDocument(w)
}

func writeDocument(w *bufio.Writer) {
	w.WriteString("<!DOCTYPE html>\n")
	w.WriteString("<html lang=\"en\">\n")
	writeHead(w)
	w.WriteString("<body>\n")
	writeHeader(w)
	w.WriteString("<main>\n")
	writeGrid(w)
	writeMetrics(w)
	w.WriteString("</main>\n")
	writeScript(w)
	w.WriteString("</body>\n")
	w.WriteString("</html>\n")
}

func writeHead(w *bufio.Writer) {
	w.WriteString("<head>\n")
	w.WriteString("  <meta charset=\"UTF-8\">\n")
	w.WriteString("  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n")
	w.WriteString("  <title>OpenClaw — Gateway Dashboard</title>\n")
	w.WriteString("  <link rel=\"stylesheet\" href=\"gateway-styles.css\">\n")
	w.WriteString("</head>\n")
}

func writeHeader(w *bufio.Writer) {
	w.WriteString("  <header>\n")
	w.WriteString("    <h1>OpenClaw Cluster</h1>\n")
	w.WriteString("    <span id=\"cluster-status\" class=\"badge\">Checking...</span>\n")
	w.WriteString("  </header>\n")
}

func writeGrid(w *bufio.Writer) {
	w.WriteString("    <section class=\"grid\">\n")
	writeCard(w, "gw1", "Gateway 1", "gateway1.openclaw.internal")
	writeCard(w, "gw2", "Gateway 2", "gateway2.openclaw.internal")
	w.WriteString("    </section>\n")
}

func writeCard(w *bufio.Writer, id, title, endpoint string) {
	fmt.Fprintf(w, "      <div class=\"card\" id=\"%s\">\n", id)
	fmt.Fprintf(w, "        <h2>%s</h2>\n", title)
	fmt.Fprintf(w, "        <p class=\"endpoint\">%s</p>\n", endpoint)
	w.WriteString("        <div class=\"status-dot\"></div>\n")
	w.WriteString("      </div>\n")
}

func writeMetrics(w *bufio.Writer) {
	w.WriteString("    <section class=\"metrics\">\n")
	w.WriteString("      <h2>Node Metrics</h2>\n")
	w.WriteString("      <table>\n")
	w.WriteString("        <thead>\n")
	w.WriteString("          <tr><th>Node</th><th>Latency</th><th>Requests</th><th>Status</th></tr>\n")
	w.WriteString("        </thead>\n")
	w.WriteString("        <tbody id=\"metrics-body\">\n")
	w.WriteString("          <tr><td colspan=\"4\">Loading...</td></tr>\n")
	w.WriteString("        </tbody>\n")
	w.WriteString("      </table>\n")
	w.WriteString("    </section>\n")
}

func writeScript(w *bufio.Writer) {
	w.WriteString("  <script>\n")
	w.WriteString("    const GATEWAY_URL = window.OPENCLAW_URL || \"http://localhost:8080\";\n")
	w.WriteString("\n")
	w.WriteString("    async function pollStatus() {\n")
	w.WriteString("      try {\n")
	w.WriteString("        const res = await fetch(`${GATEWAY_URL}/health`);\n")
	w.WriteString("        const ok = res.ok;\n")
	w.WriteString("        document.getElementById(\"cluster-status\").textContent = ok ? \"Online\" : \"Degraded\";\n")
	w.WriteString("        document.getElementById(\"cluster-status\").className = `badge ${ok ? \"ok\" : \"warn\"}`;\n")
	w.WriteString("        document.querySelectorAll(\".status-dot\").forEach(d => d.className = `status-dot ${ok ? \"green\" : \"red\"}`);\n")
	w.WriteString("      } catch {\n")
	w.WriteString("        document.getElementById(\"cluster-status\").textContent = \"Offline\";\n")
	w.WriteString("        document.getElementById(\"cluster-status\").className = \"badge error\";\n")
	w.WriteString("      }\n")
	w.WriteString("    }\n")
	w.WriteString("\n")
	w.WriteString("    pollStatus();\n")
	w.WriteString("    setInterval(pollStatus, 5000);\n")
	w.WriteString("  </script>\n")
}
