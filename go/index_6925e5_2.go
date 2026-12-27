// abstraction-provenance: {"artifact_sha256": "2346320e8b500f8cf611551ed8fe9a4bff91705e4877f953e2f656c47682777f", "source_sha256": "6925e5ed34d3344b10c23ce3442546a31631cc8434f3b7df4bdc003d32218523", "target_language": "go"}
// index.html — portiert nach go
// Quelle: html, Projects@MCP-Server-Monitor:public/index.html
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"html"
	"os"
	"sort"
	"strings"
)

type Attr struct {
	Name  string
	Value string
}

type Node struct {
	Tag      string
	Text     string
	Raw      bool
	Attrs    []Attr
	Children []*Node
}

func text(s string) *Node {
	return &Node{Text: s}
}

func raw(s string) *Node {
	return &Node{Text: s, Raw: true}
}

func attr(name, value string) Attr {
	return Attr{Name: name, Value: value}
}

func elem(tag string, attrs []Attr, children ...*Node) *Node {
	return &Node{Tag: tag, Attrs: attrs, Children: children}
}

func e(tag string, children ...*Node) *Node {
	return elem(tag, nil, children...)
}

func a(tag string, name, value string, children ...*Node) *Node {
	return elem(tag, []Attr{attr(name, value)}, children...)
}

func void(tag string, attrs ...Attr) *Node {
	return elem(tag, attrs)
}

func render(b *strings.Builder, n *Node) {
	if n.Tag == "" {
		if n.Raw {
			b.WriteString(n.Text)
		} else {
			b.WriteString(html.EscapeString(n.Text))
		}
		return
	}

	b.WriteByte('<')
	b.WriteString(n.Tag)

	attrs := append([]Attr(nil), n.Attrs...)
	sort.SliceStable(attrs, func(i, j int) bool {
		return attrs[i].Name < attrs[j].Name
	})
	for _, at := range attrs {
		b.WriteByte(' ')
		b.WriteString(at.Name)
		b.WriteString(`="`)
		b.WriteString(html.EscapeString(at.Value))
		b.WriteByte('"')
	}
	b.WriteByte('>')

	switch n.Tag {
	case "area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr":
		return
	}

	for _, child := range n.Children {
		render(b, child)
	}

	b.WriteString("</")
	b.WriteString(n.Tag)
	b.WriteByte('>')
}

func buildDocument() *Node {
	css := `  :root{
    --bg:#fff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#5f6773;
    --ac:#6d5bd0; --ac-soft:#efecfb;
    --ok:#15803d; --ok-soft:#e7f6ec; --warn:#b45309; --warn-soft:#fdf3e3;
    color-scheme: light;
  }
  @media (prefers-color-scheme: dark){
    :root{ --bg:#0f1115; --soft:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
           --ac-soft:#1e1a33; --ok-soft:#12261a; --warn-soft:#2c2110; color-scheme: dark; }
  }
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font:16px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
  .wrap{max-width:840px;margin:0 auto;padding:0 20px 72px}
  header{padding:64px 0 36px;border-bottom:1px solid var(--line)}
  h1{font-size:34px;line-height:1.2;margin:0 0 12px;letter-spacing:-.02em}
  .lede{font-size:18px;color:var(--muted);margin:0 0 20px;max-width:62ch}
  h2{font-size:13px;margin:48px 0 14px;text-transform:uppercase;letter-spacing:.06em;
     color:var(--muted);font-weight:650}
  h3{font-size:17px;margin:24px 0 6px}
  p{margin:0 0 14px;max-width:70ch}
  .badges{display:flex;gap:7px;flex-wrap:wrap;margin-bottom:20px}
  .badge{font-size:12px;font-weight:650;padding:4px 11px;border-radius:99px;
         background:var(--soft);color:var(--muted);border:1px solid var(--line)}
  .badge.on{background:var(--ok-soft);color:var(--ok);border-color:transparent}
  table{border-collapse:collapse;width:100%;font-size:14.5px;margin:0 0 14px}
  th,td{text-align:left;padding:9px 10px;border-bottom:1px solid var(--line);vertical-align:top}
  th{font-size:12px;text-transform:uppercase;letter-spacing:.04em;color:var(--muted)}
  code{background:var(--soft);padding:2px 7px;border-radius:5px;font-size:13.5px;
       font-family:ui-monospace,SFMono-Regular,Menlo,monospace;word-break:break-word}
  pre{background:var(--soft);border:1px solid var(--line);border-radius:10px;
      padding:13px 15px;overflow-x:auto;margin:0 0 14px}
  pre code{background:none;padding:0}
  .card{border:1px solid var(--line);border-radius:12px;padding:18px 20px;background:var(--bg)}
  .note{background:var(--warn-soft);border:1px solid transparent;border-radius:10px;
        padding:14px 16px;margin:0 0 16px;font-size:14.5px}
  .note b{color:var(--warn)}
  fieldset{border:1px solid var(--line);border-radius:10px;padding:14px 16px;margin:0 0 14px}
  legend{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);padding:0 6px}
  label.q{display:flex;gap:10px;align-items:flex-start;padding:7px 0;font-size:15px;cursor:pointer}
  label.q input{margin-top:4px;flex:none}
  label.q span small{display:block;color:var(--muted);font-size:13px}
  #ergebnis{margin-top:6px}
  .verdict{border:1px solid var(--line);border-left:4px solid var(--ac);
           border-radius:10px;padding:16px 18px;background:var(--soft)}
  .verdict h3{margin:0 0 6px;font-size:18px}
  .verdict .step{font-weight:650;margin:10px 0 0}
  .verdict .w{margin-top:12px;padding:11px 13px;background:var(--warn-soft);
              border-radius:8px;font-size:14px}
  .probe{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px}
  .probe input{flex:1 1 240px;padding:10px 12px;border:1px solid var(--line);
               border-radius:9px;background:var(--bg);color:var(--text);font-size:15px}
  .btn{font-weight:650;font-size:15px;padding:10px 18px;border-radius:9px;
       border:1px solid var(--ac);background:var(--ac);color:#fff;cursor:pointer}
  .btn.ghost{background:var(--bg);color:var(--text);border-color:var(--line)}
  footer{margin-top:56px;padding-top:22px;border-top:1px solid var(--line);
         color:var(--muted);font-size:14px}
  a{color:var(--ac)}`

	script := `(function(){
  "use strict";
  var Z = {
    offen:      ["1 — Offen","Direkt benutzen."],
    mitTools:   ["2 — Verbunden, mit Tools","Direkt benutzen."],
    ohneTools:  ["3 — Verbunden, ohne Tools","Pruefen, ob der Konnektor ueberhaupt Tools liefert; danach die erteilten Scopes. Die Tool-Liste ist scope-gefiltert — ein fehlendes Tool heisst fast immer fehlender Scope, nicht fehlende Funktion."],
    unauth:     ["4 — Installiert, unangemeldet","Anmelden. Das braucht eine interaktive Sitzung — in einer nicht-interaktiven Sitzung startet kein OAuth-Flow."],
    absent:     ["5 — Nicht vorhanden","Discovery laufen lassen (Connector-Registry, dann die fuenf Pfade unten), danach unter Anpassen → Konnektoren eintragen."]
  };
  var W_PLUGIN = "Der Name laeuft auch als <code>plugin:…</code> — das ist ein zweiter, separat anzumeldender Server. Konnektoren haengen am Konto, Plugins bringen eigene MCP-Server mit. Wer das nicht trennt, meldet sich an und sucht den Fehler an der falschen Stelle.";
  var W_Z3 = "Zustand 3 wird oft als Fehler missverstanden. Lies die Beschreibung des Konnektors im Dialog, bevor du einen Fehler vermutest.";

  var ids = ["q_tools","q_haekchen","q_auth","q_plugin","q_angemeldet"];
  var el = {}; ids.forEach(function(i){ el[i] = document.getElementById(i); });
  var out = document.getElementById("ergebnis");

  function bestimme(){
    var t=el.q_tools.checked, h=el.q_haekchen.checked, a=el.q_auth.checked,
        pl=el.q_plugin.checked, an=el.q_angemeldet.checked;
    var key, warn=[];
    if (pl) warn.push(W_PLUGIN);
    if (t)        key = (h||an) ? "mitTools" : "offen";
    else if (a)   key = "unauth";
    else if (h)   { key = "ohneTools"; warn.push(W_Z3); }
    else          key = "absent";
    var z = Z[key];
    out.innerHTML = '<div class="verdict"><h3>' + z[0] + '</h3>' +
      '<p class="step">Naechster Schritt</p><p>' + z[1] + '</p>' +
      warn.map(function(w){ return '<div class="w">' + w + '</div>'; }).join("") +
      '</div>';
  }
  ids.forEach(function(i){ el[i].addEventListener("change", bestimme); });
  bestimme();

  // Der Live-Probe-Knopf erscheint nur beim lokalen Companion. Im Browser auf
  // einer fremden Herkunft scheitert der Abruf an CORS — dann lieber gar nicht
  // anbieten, als leer laufen lassen.
  var lokal = ["127.0.0.1","localhost","[::1]"].indexOf(location.hostname) !== -1;
  if (lokal){
    document.getElementById("modus").textContent = "lokal — Proben aktiv";
    document.getElementById("modus").className = "badge on";
    document.getElementById("probe-ui").hidden = false;
    document.getElementById("cors-hinweis").hidden = true;
    var po = document.getElementById("probe-out");
    document.getElementById("go").addEventListener("click", function(){
      var d = document.getElementById("dom").value.trim();
      if (!d) return;
      po.innerHTML = "<p>pruefe " + d + " …</p>";
      fetch("/api/probe?domain=" + encodeURIComponent(d))
        .then(function(r){ return r.json(); })
        .then(function(r){
          var rows = r.proben.map(function(p){
            return "<tr><td><code>" + (p.status || "ERR") + "</code></td><td>" + p.art +
                   "</td><td style='word-break:break-all'>" + p.url + "</td></tr>";
          }).join("");
          po.innerHTML = '<div class="verdict"><h3>' + r.urteil + "</h3><p>" + r.deutung +
                         "</p><table><tr><th>HTTP</th><th>Art</th><th>URL</th></tr>" +
                         rows + "</table></div>";
        })
        .catch(function(e){ po.innerHTML = "<p>Fehlgeschlagen: " + e + "</p>"; });
    });
    document.getElementById("dom").addEventListener("keydown", function(e){
      if (e.key === "Enter") document.getElementById("go").click();
    });
  }
})();`

	labels := func(id, content string, small string) *Node {
		children := []*Node{
			void("input", attr("type", "checkbox"), attr("id", id)),
			e("span", text(content)),
		}
		if small != "" {
			children[1].Children = append(children[1].Children, e("small", text(small)))
		}
		return elem("label", []Attr{attr("class", "q")}, children...)
	}

	table := func(rows ...*Node) *Node {
		return e("table", rows...)
	}
	row := func(cells ...*Node) *Node {
		return e("tr", cells...)
	}
	th := func(s string) *Node { return e("th", text(s)) }
	td := func(children ...*Node) *Node { return e("td", children...) }

	body := e("body",
		elem("div", []Attr{attr("class", "wrap")},
			e("header",
				elem("div", []Attr{attr("class", "badges")},
					elem("span", []Attr{attr("class", "badge on")}, text("Fuenf Zustaende")),
					elem("span", []Attr{attr("class", "badge")}, text("Discovery")),
					elem("span", []Attr{attr("class", "badge")}, text("MSIX-Pfadfalle")),
					elem("span", []Attr{attr("class", "badge"), attr("id", "modus")}, text("statisch")),
				),
				e("h1", text("MCP-Server-Monitor")),
				elem("p", []Attr{attr("class", "lede")}, text("Fast jede Frage nach einem MCP-Server ist in Wahrheit eine Zustandsfrage. Wer den Zustand feststellt, hat die Antwort meist schon.")),
				elem("p", []Attr{attr("class", "lede"), attr("style", "font-size:16px")},
					text("Dieses Werkzeug traegt "),
					e("b", text("keine")),
					text(" Server ein und meldet niemanden an. Es diagnostiziert, sucht und bereitet den Klickweg exakt vor. Den Klick macht der Nutzer — das ist geprüfte Grenze, keine Bequemlichkeit."),
				),
			),

			e("h2", text("Zustand bestimmen")),
			elem("div", []Attr{attr("class", "card")},
				e("fieldset",
					e("legend", text("Was siehst du?")),
					labels("q_tools", "Es gibt Tools mit dem Namensmuster des Servers", "Das verlaesslichste Signal — Tool-Listen sind scope-gefiltert. Was da ist, ist nutzbar."),
					labels("q_haekchen", "Der Konnektor steht in der Liste, mit Haekchen", "Einstellungen → Anpassen → Konnektoren. Ferne Server haben Typ „Web\"."),
					labels("q_auth", "Es kommt die Meldung „benoetigt Authentifizierung\"", ""),
					elem("label", []Attr{attr("class", "q")},
						void("input", attr("type", "checkbox"), attr("id", "q_plugin")),
						e("span", text("Derselbe Name laeuft auch als "), e("code", text("plugin:…")),
							e("small", text("Dann sind es zwei verschiedene Server mit getrennter Anmeldung.")),
						),
					),
					labels("q_angemeldet", "Es wurde fuer diesen Dienst schon einmal etwas angemeldet", ""),
				),
				elem("div", []Attr{attr("id", "ergebnis")}),
			),

			e("h2", text("Die fuenf Zustaende")),
			table(
				row(th("Zustand"), th("Woran erkennbar"), th("Naechster Schritt")),
				row(td(e("b", text("1 — Offen"))), td(text("Tools vorhanden, nie etwas angemeldet")), td(text("Direkt benutzen"))),
				row(td(e("b", text("2 — Verbunden, mit Tools"))), td(text("Konnektor mit Haekchen, Tools vorhanden")), td(text("Direkt benutzen"))),
				row(td(e("b", text("3 — Verbunden, ohne Tools"))), td(text("Konnektor mit Haekchen, aber keine Tools")), td(text("Liefert er ueberhaupt Tools? Scope erteilt?"))),
				row(td(e("b", text("4 — Installiert, unangemeldet"))), td(text("gelistet, Tools fehlen, „benoetigt Authentifizierung\"")), td(text("Anmelden — braucht eine interaktive Sitzung"))),
				row(td(e("b", text("5 — Nicht vorhanden"))), td(text("nichts")), td(text("Suchen, dann eintragen lassen"))),
			),
			e("p", text("Zustand 3 ist der, der als Fehler missverstanden wird. Ein Konnektor kann verbunden sein und trotzdem keine Tools mitbringen, weil er gar keine liefert. Die GitHub-Integration ist so ein Fall: Sie oeffnet Repository-Zugriff, eine Tool-Sammlung ist sie nicht.")),

			e("h2", text("Discovery")),
			elem("div", []Attr{attr("class", "note"), attr("id", "cors-hinweis")},
				e("b", text("Warum hier kein Knopf steht.")),
				text(" Diese Seite ruft keine fremden Endpunkte ab. Ein "),
				e("code", text("fetch")),
				text(" aus dem Browser auf "),
				e("code", text("mcp.DOMAIN")),
				text(" scheitert an CORS — eine Seite, die es trotzdem versucht, bleibt leer und sieht dabei kaputt aus. Die echten Proben macht der lokale Companion. Start: "),
				e("code", text("python cli.py serve")),
				text(", dann diese Seite unter "),
				e("code", text("http://127.0.0.1:8787")),
				text(" oeffnen — der Knopf erscheint dort von selbst."),
			),
			elem("div", []Attr{attr("id", "probe-ui"), attr("hidden", "")},
				elem("div", []Attr{attr("class", "probe")},
					void("input", attr("id", "dom"), attr("placeholder", "domain, z. B. linear.app"), attr("autocomplete", "off")),
					elem("button", []Attr{attr("class", "btn"), attr("id", "go")}, text("Pruefen")),
				),
				elem("div", []Attr{attr("id", "probe-out")}),
			),
			e("p", text("Geprueft wird in dieser Reihenfolge:")),
			table(
				row(th("#"), th("Pfad"), th("Bedeutung")),
				row(td(text("1")), td(e("code", text("https://mcp.DOMAIN/"))), td(text("Streamable-HTTP-Endpunkt"))),
				row(td(text("2")), td(e("code", text("https://mcp.DOMAIN/mcp"))), td(text("haeufige Pfadvariante"))),
				row(td(text("3")), td(e("code", text("https://docs.DOMAIN/mcp"))), td(text("dort steht sie bei den meisten Anbietern"))),
				row(td(text("4")), td(e("code", text("/.well-known/oauth-protected-resource"))), td(text("existiert sie, gibt es einen OAuth-faehigen Server"))),
				row(td(text("5")), td(e("code", text("/.well-known/oauth-authorization-server"))), td(text("dito, mit Revocation-Endpunkt"))),
			),
			e("p",
				e("b", text("Eine leere Antwort auf ein nacktes GET beweist nichts.")),
				text(" Streamable-HTTP-Endpunkte antworten darauf oft mit gar nichts, und 400/401/405 sind regulaere Ablehnungen, keine Negativbefunde. Erst wenn auch die Discovery-Pfade fehlen, ist von Abwesenheit auszugehen."),
			),

			e("h2", text("Eintragen — der reale Weg")),
			e("p", e("b", text("Ferne Server gehoeren unter Konnektoren, nicht unter Erweiterungen.")),
				text(" "),
				e("i", text("Erweiterungen")),
				text(" liegt im Abschnitt „Desktop-App\" und meint lokale Erweiterungen. "),
				e("i", text("Konnektoren")),
				text(" liegt unter „Anpassen\" und ist der richtige Ort."),
			),
			e("h3", text("Weg 1 — Claude-App")),
			e("p", text("Einstellungen → Anpassen → Konnektoren → „Hinzufuegen\" oben rechts → URL eintragen. Danach fuehrt die Anmeldung durch den Browser.")),
			e("h3", text("Weg 2 — Claude Code")),
			e("pre", e("code", text("claude mcp add --transport http NAME https://mcp.DOMAIN/"))),
			e("p", text("Danach "), e("code", text("/mcp")), text(" aufrufen und im Browser anmelden.")),
			e("h3", text("Weg 3 — Konfigurationsdatei")),
			table(
				row(th("Installationsart"), th("Pfad")),
				row(td(text("Standard-Installer")), td(e("code", text(`%APPDATA%\Claude\claude_desktop_config.json`)))),
				row(td(text("MSIX (Store, WinGet, Enterprise)")), td(e("code", text(`%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\claude_desktop_config.json`)))),
			),
			elem("div", []Attr{attr("class", "note")},
				e("b", text("Die Falle.")),
				text(" Bei MSIX oeffnet „Edit Config\" im Entwickler-Menue die "),
				e("b", text("erste")),
				text(" Datei, gelesen wird die "),
				e("b", text("zweite")),
				text(". Wer dort eintraegt, wartet vergeblich. Und die App liest die Datei nur beim Start — nach dem Aendern vollstaendig beenden und neu oeffnen."),
			),
			e("p", text("Welche Datei bei dir wirkt, sagt "), e("code", text("python cli.py config")), text(".")),

			e("h2", text("Fehlerbilder")),
			table(
				row(th("Bild"), th("Wahrscheinliche Ursache")),
				row(td(text("Verbunden, aber keine Tools")), td(text("Konnektor liefert keine Tools, oder Scope fehlt"))),
				row(td(text("Name doppelt: verbunden "), e("b", text("und")), text(" „benoetigt Auth\"")), td(text("Konnektor und Plugin-Server verwechselt"))),
				row(td(e("code", text("invalid_scope"))), td(text("Mehr angefragt, als der Client registriert hat"))),
				row(td(text("Haengt dauerhaft in „connecting\"")), td(text("Endpunkt falsch, Netz blockiert, oder Server unten"))),
				row(td(text("401 nach Wochen problemlosen Betriebs")), td(text("Refresh-Token abgelaufen oder widerrufen — neu anmelden"))),
				row(td(text("Manuell eingetragener Server bleibt stumm")), td(text("MSIX-Pfadfalle, oder App nicht neu gestartet"))),
				row(td(text("Tools nach Update verschwunden")), td(text("Server neu verbunden, Scopes neu erteilen"))),
			),

			e("h2", text("Betriebsgrenzen")),
			e("p",
				text("Ferne Server sind bequem, aber nicht kostenlos: kein Binaer-Upload (die meisten nehmen nur URLs), ein Roundtrip pro Aufruf, und jeder Aufruf verbraucht echtes Kontingent beim Anbieter — genau wie ein direkter API-Aufruf. Daraus die Regel: "),
				e("b", text("Fuer Einzelfragen der MCP-Server. Ab mehreren Aufrufen, bei Dateien oder in Skripten die Direkt-API.")),
			),

			elem("footer", []Attr{attr("style", "")},
				text("MCP-Server-Monitor — Branch "),
				e("code", text("MCP-Server-Monitor")),
				text(" in "),
				elem("a", []Attr{attr("href", "https://github.com/KikiKari/Projects/tree/MCP-Server-Monitor")}, text("KikiKari/Projects")),
				text(". Statisch ausgeliefert aus "),
				e("code", text("public/")),
				text(", kein Build, keine Zaehlpixel."),
			),
		),
		e("script", raw(script)),
	)

	return e("html",
		elem("head",
			void("meta", attr("charset", "utf-8")),
			void("meta", attr("name", "viewport"), attr("content", "width=device-width, initial-scale=1")),
			e("title", text("MCP-Server-Monitor — Zustand feststellen statt raten")),
			void("meta", attr("name", "description"), attr("content", "Fremde, offizielle MCP-Server finden, ihren Zustand feststellen und einrichten lassen. Fuenf Zustaende, ein naechster Schritt pro Zustand.")),
			void("meta", attr("name", "theme-color"), attr("content", "#6d5bd0")),
			void("meta", attr("property", "og:title"), attr("content", "MCP-Server-Monitor")),
			void("meta", attr("property", "og:description"), attr("content", "Warum fehlen die Tools? Fuenf Zustaende, ein naechster Schritt pro Zustand.")),
			void("meta", attr("property", "og:type"), attr("content", "website")),
			e("style", raw(css)),
		),
		body,
	)
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "Verwendung: go run index.go <Ausgabedatei>")
		os.Exit(2)
	}

	var out strings.Builder
	out.WriteString("<!DOCTYPE html>")
	render(&out, elem("html", []Attr{attr("lang", "de")}, buildDocument().Children...))

	if err := os.WriteFile(os.Args[1], []byte(out.String()), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "Datei konnte nicht geschrieben werden: %v\n", err)
		os.Exit(1)
	}
}
