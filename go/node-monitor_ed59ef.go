// abstraction-provenance: {"artifact_sha256": "893182f58f3b6a9a770b79fc1d40877dd93e1dcc522a8d8adcfb60e829e38398", "source_sha256": "ed59efd19fa280b88488d50ce98f4213a84c5f833eacd98c7cb448f570c805fe", "target_language": "go"}
// node-monitor.html — portiert nach go
// Quelle: html, OpenClaw@main:examples/node-monitor.html
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"html"
	"os"
	"strings"
)

type Attribute struct {
	Name  string
	Value string
}

type Node struct {
	Tag      string
	Text     string
	Raw      bool
	Attrs    []Attribute
	Children []*Node
}

func element(tag string, attrs []Attribute, children ...*Node) *Node {
	return &Node{Tag: tag, Attrs: attrs, Children: children}
}

func text(value string) *Node {
	return &Node{Text: value}
}

func raw(value string) *Node {
	return &Node{Text: value, Raw: true}
}

func renderNode(builder *strings.Builder, node *Node, depth int) {
	indent := strings.Repeat("  ", depth)

	if node.Tag == "" {
		if node.Raw {
			lines := strings.Split(node.Text, "\n")
			for _, line := range lines {
				builder.WriteString(indent)
				builder.WriteString(line)
				builder.WriteByte('\n')
			}
		} else {
			builder.WriteString(indent)
			builder.WriteString(html.EscapeString(node.Text))
			builder.WriteByte('\n')
		}
		return
	}

	builder.WriteString(indent)
	builder.WriteByte('<')
	builder.WriteString(node.Tag)
	for _, attr := range node.Attrs {
		builder.WriteByte(' ')
		builder.WriteString(attr.Name)
		builder.WriteString(`="`)
		builder.WriteString(html.EscapeString(attr.Value))
		builder.WriteByte('"')
	}
	builder.WriteByte('>')

	if isVoidElement(node.Tag) {
		builder.WriteByte('\n')
		return
	}

	builder.WriteByte('\n')
	for _, child := range node.Children {
		renderNode(builder, child, depth+1)
	}
	builder.WriteString(indent)
	builder.WriteString("</")
	builder.WriteString(node.Tag)
	builder.WriteString(">\n")
}

func isVoidElement(tag string) bool {
	switch tag {
	case "area", "base", "br", "col", "embed", "hr", "img", "input",
		"link", "meta", "param", "source", "track", "wbr":
		return true
	default:
		return false
	}
}

func buildDocument() string {
	style := `:root { --bg: #0d1117; --surface: #161b22; --border: #30363d;
        --text: #e6edf3; --green: #3fb950; --red: #f85149; --accent: #58a6ff; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { background: var(--bg); color: var(--text);
       font-family: -apple-system, sans-serif; padding: 1.5rem; }
h1   { color: var(--accent); margin-bottom: 1rem; font-size: 1.2rem; }
canvas { display: block; border: 1px solid var(--border);
         border-radius: 8px; background: var(--surface); }
#log { margin-top: 1rem; height: 140px; overflow-y: auto;
       background: var(--surface); border: 1px solid var(--border);
       border-radius: 8px; padding: .75rem; font-size: .78rem;
       font-family: monospace; color: #8b949e; }
#log .err { color: var(--red); }
#log .ok  { color: var(--green); }`

	script := `/* HTML5 Canvas — animated node topology */
const canvas = document.getElementById("canvas");
const ctx    = canvas.getContext("2d");
const log    = document.getElementById("log");
const GATEWAY_URL = window.OPENCLAW_WS || "ws://localhost:8080/ws";

const nodes = [
  { id: "GW1", x: 160, y: 110, status: "unknown" },
  { id: "GW2", x: 480, y: 110, status: "unknown" },
  { id: "HUB", x: 320, y:  55, status: "ok"      },
];
const edges = [[0,2],[1,2]];

let pulse = 0;

function drawNode(n) {
  const color = n.status === "ok" ? "#3fb950" : n.status === "error" ? "#f85149" : "#8b949e";
  ctx.beginPath();
  ctx.arc(n.x, n.y, 22 + (n.status === "ok" ? Math.sin(pulse) * 3 : 0), 0, Math.PI * 2);
  ctx.strokeStyle = color;
  ctx.lineWidth = 2;
  ctx.stroke();
  ctx.fillStyle = "#161b22";
  ctx.fill();
  ctx.fillStyle = color;
  ctx.font = "bold 11px monospace";
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillText(n.id, n.x, n.y);
}

function drawEdge(a, b, active) {
  ctx.beginPath();
  ctx.moveTo(nodes[a].x, nodes[a].y);
  ctx.lineTo(nodes[b].x, nodes[b].y);
  ctx.strokeStyle = active ? "#3fb95066" : "#30363d";
  ctx.lineWidth = active ? 2 : 1;
  ctx.setLineDash(active ? [] : [4, 4]);
  ctx.stroke();
  ctx.setLineDash([]);
}

function render() {
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  edges.forEach(([a, b]) => drawEdge(a, b, nodes[a].status === "ok" && nodes[b].status === "ok"));
  nodes.forEach(drawNode);
  pulse += 0.07;
  requestAnimationFrame(render);
}
render();

function addLog(msg, type = "") {
  const el = document.createElement("div");
  el.className = type;
  el.textContent = "[" + new Date().toLocaleTimeString() + "] " + msg;
  log.prepend(el);
  if (log.children.length > 60) log.lastChild.remove();
}

/* HTML5 WebSocket — real-time gateway events */
function connectWS() {
  const ws = new WebSocket(GATEWAY_URL);
  ws.onopen  = () => { addLog("WebSocket connected", "ok"); nodes[2].status = "ok"; };
  ws.onclose = () => { addLog("WebSocket closed — retrying in 3s", "err");
                       nodes.forEach(n => n.status = "error");
                       setTimeout(connectWS, 3000); };
  ws.onerror = () => addLog("WebSocket error", "err");
  ws.onmessage = ({ data }) => {
    try {
      const { node, status, latency } = JSON.parse(data);
      const n = nodes.find(n => n.id === node);
      if (n) n.status = status;
      addLog(node + " — " + status + " (" + latency + "ms)", status === "ok" ? "ok" : "err");
    } catch { addLog(data); }
  };
}

/* HTML5 Server-Sent Events — fallback */
function connectSSE() {
  const es = new EventSource(GATEWAY_URL.replace("ws","http").replace("/ws","/events"));
  es.onmessage = ({ data }) => addLog("SSE: " + data, "ok");
  es.onerror   = () => addLog("SSE stream error", "err");
}

/* HTML5 localStorage — persist last known state */
window.addEventListener("beforeunload", () =>
  localStorage.setItem("openclaw-nodes", JSON.stringify(nodes)));
const saved = localStorage.getItem("openclaw-nodes");
if (saved) JSON.parse(saved).forEach((s, i) => nodes[i].status = s.status);

"WebSocket" in window ? connectWS() : connectSSE();`

	document := &strings.Builder{}
	document.WriteString("<!DOCTYPE html>\n")
	renderNode(document, element("html", []Attribute{{Name: "lang", Value: "en"}},
		element("head", nil,
			element("meta", []Attribute{{Name: "charset", Value: "UTF-8"}}),
			element("meta", []Attribute{
				{Name: "name", Value: "viewport"},
				{Name: "content", Value: "width=device-width, initial-scale=1.0"},
			}),
			element("title", nil, text("OpenClaw — Live Node Monitor")),
			element("style", nil, raw(style)),
		),
		element("body", nil,
			element("h1", nil, text("OpenClaw — Live Node Monitor")),
			element("canvas", []Attribute{
				{Name: "id", Value: "canvas"},
				{Name: "width", Value: "640"},
				{Name: "height", Value: "220"},
			}),
			element("div", []Attribute{{Name: "id", Value: "log"}}),
			element("script", nil, raw(script)),
		),
	), 0)

	return document.String()
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintf(os.Stderr, "Usage: %s <output-file>\n", os.Args[0])
		os.Exit(2)
	}

	if err := os.WriteFile(os.Args[1], []byte(buildDocument()), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "Unable to write %s: %v\n", os.Args[1], err)
		os.Exit(1)
	}
}
