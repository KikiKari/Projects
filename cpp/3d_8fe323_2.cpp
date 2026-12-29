// abstraction-provenance: {"artifact_sha256": "d7d80fbc1cea259aad12e815f00350988de52b5bee71f0b3e532ded35c3e6922", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "cpp"}
// 3d.html — portiert nach cpp
// Quelle: html, Projects@abstractions:public/3d.html
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <memory>
#include <map>
#include <sstream>
#include <cstdlib>

struct HtmlNode {
    virtual ~HtmlNode() = default;
    virtual void write(std::ostream& out, int indent = 0) const = 0;
};

struct TextNode : HtmlNode {
    std::string text;
    explicit TextNode(std::string t) : text(std::move(t)) {}
    void write(std::ostream& out, int indent) const override {
        out << std::string(indent, ' ') << text << '\n';
    }
};

struct Element : HtmlNode {
    std::string tag;
    std::map<std::string, std::string> attrs;
    std::vector<std::unique_ptr<HtmlNode>> children;
    bool self_closing = false;

    Element(std::string t) : tag(std::move(t)) {}

    Element& attr(std::string k, std::string v) {
        attrs[std::move(k)] = std::move(v);
        return *this;
    }

    Element& child(std::unique_ptr<HtmlNode> n) {
        children.push_back(std::move(n));
        return *this;
    }

    Element& text(std::string t) {
        children.push_back(std::make_unique<TextNode>(std::move(t)));
        return *this;
    }

    void write(std::ostream& out, int indent = 0) const override {
        std::string pad(indent, ' ');
        out << pad << '<' << tag;
        for (const auto& [k, v] : attrs) {
            out << ' ' << k << "=\"" << v << '"';
        }
        if (self_closing) {
            out << " />\n";
            return;
        }
        out << ">\n";
        for (const auto& c : children) {
            c->write(out, indent + 2);
        }
        out << pad << "</" << tag << ">\n";
    }
};

std::unique_ptr<Element> el(std::string tag) {
    return std::make_unique<Element>(std::move(tag));
}

std::unique_ptr<Element> script_tag(const std::string& src) {
    return el("script")->attr("src", src);
}

std::unique_ptr<Element> style_tag(const std::string& css) {
    return el("style")->text(css);
}

std::string read_file(const std::string& path) {
    std::ifstream f(path);
    if (!f) return "";
    std::ostringstream ss;
    ss << f.rdbuf();
    return ss.str();
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <output.html>\n";
        return 1;
    }

    const std::string css = R"css(
  :root{
    --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;
    --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;
    color-scheme: light;
  }
  @media (prefers-color-scheme: dark){
    :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
           color-scheme: dark; }
  }
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
  .wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}
  .technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;
           color:var(--ac);margin:0 0 10px}
  h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}
  .lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}
  .raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}
  @media (max-width:880px){ .raster{grid-template-columns:1fr} }
  .buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;
          min-height:520px;aspect-ratio:16/11}
  .buehne canvas{display:block;width:100%;height:100%}
  .knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}
  button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;
         border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}
  button:hover{border-color:var(--ac)}
  button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}
  .karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}
  .karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;
            color:var(--muted);margin:0 0 12px}
  .karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}
  .karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}
  .feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}
  .feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;
           color:var(--muted);margin:0 0 3px}
  .feld dd{margin:0;font-weight:650}
  .blaettern{display:flex;gap:8px;margin-top:16px}
  .blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}
  .legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}
  .legende span{display:inline-flex;align-items:center;gap:9px}
  .strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}
  .fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}
  .fehler{padding:40px;text-align:center;color:var(--muted)}
  a{color:var(--ac)}
)css";

    const std::string js = R"js(
(function(){
  "use strict";
  var SPEC = {"schichten": [{"name": "Eingaben", "farbe": "#5f6773", "blocks": [{"id": "openclaw-scripts", "name": "OpenClaw-Scripts", "untertitel": "Quellen"}, {"id": "env", "name": ".env", "untertitel": "Umgebung"}, {"id": "repo-init", "name": "Repo-Init", "untertitel": "Erstinstallation"}]}, {"name": "Portierung", "farbe": "#2481cc", "blocks": [{"id": "create-abstraction-py", "name": "create_abstraction.py", "untertitel": "Portierung"}, {"id": "10-zielsprachen", "name": "10 Zielsprachen", "untertitel": "je Lauf"}, {"id": "json-processor-js", "name": "json_processor.js", "untertitel": "Node-Teil"}]}, {"name": "Verwaltung", "farbe": "#6d5bd0", "blocks": [{"id": "db-manager-py", "name": "db_manager.py", "untertitel": "Zustand"}, {"id": "logger-py", "name": "logger.py", "untertitel": "Protokoll"}, {"id": "exceptions-py", "name": "exceptions.py", "untertitel": "Fehlerklassen"}]}, {"name": "Pruefung", "farbe": "#b45309", "blocks": [{"id": "check-live-js", "name": "check-live.js", "untertitel": "Live-Pruefung"}, {"id": "code-review-full", "name": "CODE_REVIEW_FULL", "untertitel": "Durchsicht"}, {"id": "python-hardener", "name": "python-hardener", "untertitel": "Haertung"}]}, {"name": "Ausgabe", "farbe": "#0f766e", "blocks": [{"id": "status-report", "name": "Status-Report", "untertitel": "was ist wo"}, {"id": "doku-db", "name": "Doku-DB", "untertitel": "Datenbanken"}, {"id": "cron-alle-6-h", "name": "Cron alle 6 h", "untertitel": "Takt"}]}], "kanten": [{"von": "openclaw-scripts", "nach": "create-abstraction-py", "art": "fluss"}, {"von": "env", "nach": "10-zielsprachen", "art": "fluss"}, {"von": "repo-init", "nach": "json-processor-js", "art": "fluss"}, {"von": "create-abstraction-py", "nach": "db-manager-py", "art": "fluss"}, {"von": "10-zielsprachen", "nach": "logger-py", "art": "fluss"}, {"von": "json-processor-js", "nach": "exceptions-py", "art": "fluss"}, {"von": "db-manager-py", "nach": "check-live-js", "art": "fluss"}, {"von": "logger-py", "nach": "code-review-full", "art": "fluss"}, {"von": "exceptions-py", "nach": "python-hardener", "art": "fluss"}, {"von": "check-live-js", "nach": "status-report", "art": "fluss"}, {"von": "code-review-full", "nach": "doku-db", "art": "fluss"}, {"von": "python-hardener", "nach": "cron-alle-6-h", "art": "fluss"}], "kantenarten": [{"art": "fluss", "farbe": "#0f766e", "stil": "voll", "text": "Fluss von unten nach oben"}]};

  var buehne = document.getElementById("buehne");
  if (typeof THREE === "undefined"){
    buehne.insertAdjacentHTML("beforeend",
      '<div class="fehler">three.js konnte nicht geladen werden. ' +
      'Die Seite braucht einmalig Netzzugang zum CDN.</div>');
    return;
  }

  // ---------------------------------------------------------------- Szene ---
  var szene = new THREE.Scene();
  szene.background = new THREE.Color(0x0e1420);
  var renderer = new THREE.WebGLRenderer({antialias:true});
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  buehne.appendChild(renderer.domElement);

  var D = 26, radius = 82, aspekt = 1;
  var kameraIso = new THREE.OrthographicCamera(-D, D, D, -D, 0.1, 600);
  var kameraPersp = new THREE.PerspectiveCamera(42, 1, 0.1, 600);
  var kamera = kameraIso, iso = true;

  szene.add(new THREE.AmbientLight(0xffffff, 0.66));
  var licht = new THREE.DirectionalLight(0xffffff, 0.8);
  licht.position.set(30, 46, 26); szene.add(licht);
  var gegen = new THREE.DirectionalLight(0x8ea2ff, 0.3);
  gegen.position.set(-32, 16, -28); szene.add(gegen);

  var raster = new THREE.GridHelper(110, 34, 0x25324a, 0x1a2333);
  raster.position.y = -24; szene.add(raster);

  // ------------------------------------------------------------ Schilder ---
  // Text auf eine Textur, dann als Billboard — bleibt bei jeder Drehung lesbar.
  function schild(text, unter){
    var c = document.createElement("canvas"), x = c.getContext("2d");
    var f1 = "700 40px -apple-system,Segoe UI,Roboto,sans-serif";
    var f2 = "500 27px -apple-system,Segoe UI,Roboto,sans-serif";
    x.font = f1; var w1 = x.measureText(text).width;
    x.font = f2; var w2 = unter ? x.measureText(unter).width : 0;
    var w = Math.ceil(Math.max(w1, w2)) + 40, h = unter ? 96 : 62;
    c.width = w; c.height = h;
    x = c.getContext("2d");
    x.fillStyle = "rgba(255,255,255,.95)";
    if (x.roundRect){ x.beginPath(); x.roundRect(0,0,w,h,13); x.fill(); }
    else x.fillRect(0,0,w,h);
    x.fillStyle = "#16191d"; x.font = f1; x.textBaseline = "middle";
    x.fillText(text, 20, unter ? 32 : 31);
    if (unter){ x.fillStyle = "#5f6773"; x.font = f2; x.fillText(unter, 20, 68); }
    var t = new THREE.CanvasTexture(c); t.minFilter = THREE.LinearFilter;
    var s = new THREE.Sprite(new THREE.SpriteMaterial({map:t, transparent:true, depthTest:false}));
    s.scale.set(w/62*2.5, h/62*2.5, 1);
    s.renderOrder = 999;
    return s;
  }

  // -------------------------------------------------------------- Aufbau ---
  var BW = 7.4, BD = 4.2, BH = 1.7, LUFT = 1.3, ABSTAND = 11.4, START = -17;
  var knoten = [], nachId = {}, klickbar = [];
  var gruppe = new THREE.Group();

  SPEC.schichten.forEach(function(sch, si){
    var y = START + si * ABSTAND;
    var bl = sch.blocks.map(function(b){
      return (typeof b === "string") ? {id:null, name:b, untertitel:""} : b;
    });
    var spalten = Math.max(1, Math.ceil(bl.length / 2));
    var reihen = bl.length <= 1 ? 1 : 2;
    var gx = spalten*BW + (spalten-1)*LUFT, gz = reihen*BD + (reihen-1)*LUFT;

    var platte = new THREE.Mesh(
      new THREE.BoxGeometry(gx+3, 0.6, gz+3),
      new THREE.MeshLambertMaterial({color:new THREE.Color(sch.farbe).multiplyScalar(0.4)}));
    platte.position.set(0, y-1.7, 0); gruppe.add(platte);

    bl.forEach(function(b, i){
      var sp = i % spalten, re = Math.floor(i / spalten);
      var x = -gx/2 + BW/2 + sp*(BW+LUFT), z = -gz/2 + BD/2 + re*(BD+LUFT);
      var mat = new THREE.MeshLambertMaterial({color:sch.farbe});
      var m = new THREE.Mesh(new THREE.BoxGeometry(BW, BH, BD), mat);
      m.position.set(x, y, z);
      gruppe.add(m); klickbar.push(m);
      var kante = new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry),
        new THREE.LineBasicMaterial({color:0x0e1420, transparent:true, opacity:.55}));
      kante.position.copy(m.position); gruppe.add(kante);

      var s = schild(b.name, b.untertitel);
      s.position.set(x, y + BH/2 + (b.untertitel ? 2.1 : 1.6), z);
      gruppe.add(s);

      var id = b.id || (b.name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""));
      var eintrag = {id:id, name:b.name, untertitel:b.untertitel||"", schicht:sch.name,
                     mesh:m, mat:mat, farbe:new THREE.Color(sch.farbe), pos:m.position};
      m.userData.index = knoten.length;
      knoten.push(eintrag); nachId[id] = eintrag;
    });
  });

  // -------------------------------------------------------------- Kanten ---
  var STIL = {};
  (SPEC.kantenarten || []).forEach(function(a){ STIL[a.art] = a; });

  (SPEC.kanten || []).forEach(function(k){
    var a = nachId[k.von], b = nachId[k.nach];
    if (!a || !b) return;
    var art = STIL[k.art] || {farbe:"#8ea2ff", stil:"voll"};
    var g = new THREE.BufferGeometry().setFromPoints([
      a.pos.clone().setY(a.pos.y + 0.9), b.pos.clone().setY(b.pos.y - 0.9)]);
    var linie;
    if (art.stil === "gestrichelt"){
      linie = new THREE.Line(g, new THREE.LineDashedMaterial(
        {color:art.farbe, dashSize:1.4, gapSize:1.0, transparent:true, opacity:.9}));
      linie.computeLineDistances();
    } else {
      linie = new THREE.Line(g, new THREE.LineBasicMaterial(
        {color:art.farbe, transparent:true, opacity:.85}));
    }
    gruppe.add(linie);
  });

  szene.add(gruppe);

  var leg = document.getElementById("legende");
  (SPEC.kantenarten || []).forEach(function(a){
    var s = document.createElement("span");
    s.innerHTML = '<i class="strich" style="border-top-color:' + a.farbe +
                  ';border-top-style:' + (a.stil === "gestrichelt" ? "dashed" : "solid") +
                  '"></i>' + a.text;
    leg.appendChild(s);
  });

  // ------------------------------------------------------------- Auswahl ---
  var aktiv = -1;
  function waehle(i){
    if (aktiv >= 0){
      knoten[aktiv].mat.color.copy(knoten[aktiv].farbe);
      knoten[aktiv].mat.emissive.setHex(0x000000);
      knoten[aktiv].mesh.scale.set(1,1,1);
    }
    aktiv = ((i % knoten.length) + knoten.length) % knoten.length;
    var k = knoten[aktiv];
    k.mat.emissive.setHex(0x333333);
    k.mesh.scale.set(1.1, 1.5, 1.1);
    document.getElementById("k-name").textContent = k.name;
    document.getElementById("k-sub").textContent = k.untertitel || "—";
    document.getElementById("k-schicht").textContent = k.schicht;
    document.getElementById("k-id").textContent = k.id;
  }

  var strahl = new THREE.Raycaster(), zeiger = new THREE.Vector2();
  renderer.domElement.addEventListener("click", function(e){
    if (gezogen) return;
    var r = renderer.domElement.getBoundingClientRect();
    zeiger.x = ((e.clientX - r.left) / r.width) * 2 - 1;
    zeiger.y = -((e.clientY - r.top) / r.height) * 2 + 1;
    strahl.setFromCamera(zeiger, kamera);
    var treffer = strahl.intersectObjects(klickbar, false);
    if (treffer.length) waehle(treffer[0].object.userData.index);
  });
  document.getElementById("btn-prev").addEventListener("click", function(){ waehle(aktiv - 1); });
  document.getElementById("btn-next").addEventListener("click", function(){ waehle(aktiv + 1); });

  // ------------------------------------------------------------- Kamera ----
  var azimut = Math.PI/4, elevation = 0.62, rotiert = true;
  function stelle(){
    var x = radius*Math.cos(elevation)*Math.sin(azimut);
    var y = radius*Math.sin(elevation);
    var z = radius*Math.cos(elevation)*Math.cos(azimut);
    kamera.position.set(x, y, z); kamera.lookAt(0, 0, 0);
  }
  var zieht = false, gezogen = false, lx = 0, ly = 0;
  renderer.domElement.addEventListener("pointerdown", function(e){
    zieht = true; gezogen = false; lx = e.clientX; ly = e.clientY;
  });
  window.addEventListener("pointermove", function(e){
    if (!zieht) return;
    if (Math.abs(e.clientX-lx) + Math.abs(e.clientY-ly) > 3){ gezogen = true; rotiert = false; }
    azimut -= (e.clientX - lx) * 0.006;
    elevation = Math.max(0.08, Math.min(1.45, elevation + (e.clientY - ly) * 0.005));
    lx = e.clientX; ly = e.clientY;
  });
  window.addEventListener("pointerup", function(){ zieht = false; setTimeout(function(){ gezogen = false; }, 0); });

  function zoom(f){
    if (iso){ D = Math.max(11, Math.min(54, D * f)); groesse(); }
    else { radius = Math.max(32, Math.min(160, radius * f)); }
  }
  document.getElementById("btn-plus").addEventListener("click", function(){ zoom(0.85); });
  document.getElementById("btn-minus").addEventListener("click", function(){ zoom(1.18); });
  renderer.domElement.addEventListener("wheel", function(e){
    e.preventDefault(); zoom(e.deltaY > 0 ? 1.08 : 0.93);
  }, {passive:false});
  document.getElementById("btn-reset").addEventListener("click", function(){
    azimut = Math.PI/4; elevation = 0.62; D = 26; radius = 82; rotiert = true;
    iso = true; kamera = kameraIso;
    document.getElementById("btn-iso").setAttribute("aria-pressed", "true");
    document.getElementById("btn-iso").textContent = "Iso";
    waehle(0); groesse();
  });
  document.getElementById("btn-iso").addEventListener("click", function(){
    iso = !iso; kamera = iso ? kameraIso : kameraPersp;
    this.setAttribute("aria-pressed", String(iso));
    this.textContent = iso ? "Iso" : "Persp";
    groesse();
  });

  function groesse(){
    var w = buehne.clientWidth, h = buehne.clientHeight;
    aspekt = w / h;
    kameraIso.left = -D*aspekt; kameraIso.right = D*aspekt;
    kameraIso.top = D; kameraIso.bottom = -D; kameraIso.updateProjectionMatrix();
    kameraPersp.aspect = aspekt; kameraPersp.updateProjectionMatrix();
    renderer.setSize(w, h, false);
  }
  window.addEventListener("resize", groesse);

  groesse();
  waehle(0);
  (function schleife(){
    requestAnimationFrame(schleife);
    if (rotiert) azimut += 0.003;
    stelle();
    renderer.render(szene, kamera);
  })();
})();
)js";

    auto html = el("html")->attr("lang", "de");
    auto head = el("head");
    head->child(el("meta")->attr("charset", "utf-8")->attr("self_closing", "true"));
    head->child(el("meta")->attr("name", "viewport")->attr("content", "width=device-width, initial-scale=1")->attr("self_closing", "true"));
    head->child(el("title")->text("Abstractions Manager — Interaktive Architektur"));
    head->child(el("meta")->attr("name", "description")->attr("content", "Von OpenClaw-Scripts in zehn Zielsprachen — drehen, zoomen, Knoten auswählen.")->attr("self_closing", "true"));
    head->child(el("meta")->attr("name", "theme-color")->attr("content", "#0f766e")->attr("self_closing", "true"));
    head->child(style_tag(css));

    auto body = el("body");
    auto wrap = el("div")->attr("class", "wrap");

    wrap->child(el("p")->attr("class", "technik")->text("three.js · r128"));
    wrap->child(el("h1")->text("Abstractions Manager"));
    wrap->child(el("p")->attr("class", "lede")->text("Von OpenClaw-Scripts in zehn Zielsprachen — drehen, zoomen, Knoten auswählen."));

    auto raster = el("div")->attr("class", "raster");

    auto buehne = el("div")->attr("class", "buehne")->attr("id", "buehne");
    auto knoepfe = el("div")->attr("class", "knoepfe");
    knoepfe->child(el("button")->attr("id", "btn-plus")->attr("title", "Näher")->text("+"));
    knoepfe->child(el("button")->attr("id", "btn-minus")->attr("title", "Weiter weg")->text("−"));
    knoepfe->child(el("button")->attr("id", "btn-reset")->text("Zurücksetzen"));
    knoepfe->child(el("button")->attr("id", "btn-iso")->attr("aria-pressed", "true")->attr("title", "Isometrisch oder perspektivisch")->text("Iso"));
    buehne->child(std::move(knoepfe));

    auto karte = el("aside")->attr("class", "karte");
    karte->child(el("h2")->text("Ausgewählter Knoten"));
    karte->child(el("h3")->attr("id", "k-name")->text("—"));
    karte->child(el("p")->attr("class", "sub")->attr("id", "k-sub")->text("Knoten anklicken oder durchblättern"));

    auto feld1 = el("dl")->attr("class", "feld");
    feld1->child(el("dt")->text("Schicht"));
    feld1->child(el("dd")->attr("id", "k-schicht")->text("—"));
    karte->child(std::move(feld1));

    auto feld2 = el("dl")->attr("class", "feld");
    feld2->child(el("dt")->text("ID"));
    feld2->child(el("dd")->attr("id", "k-id")->text("—"));
    karte->child(std::move(feld2));

    auto blaettern = el("div")->attr("class", "blaettern");
    blaettern->child(el("button")->attr("id", "btn-prev")->text("←\nVorheriger"));
    blaettern->child(el("button")->attr("id", "btn-next")->text("Nächster\n→"));
    karte->child(std::move(blaettern));

    raster->child(std::move(buehne));
    raster->child(std::move(karte));
    wrap->child(std::move(raster));

    wrap->child(el("div")->attr("class", "legende")->attr("id", "legende"));
    wrap->child(el("p")->attr("class", "fuss")->text("Schematische Dokumentationsansicht — Blockgrößen messen weder Datenmenge noch Leistung. Keine Telemetrie, keine Fernabfragen: Die Seite lädt einmalig three.js vom CDN und rechnet danach ausschließlich lokal."));

    body->child(std::move(wrap));
    body->child(script_tag("https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"));
    body->child(el("script")->text(js));

    html->child(std::move(head));
    html->child(std::move(body));

    std::ofstream out(argv[1]);
    if (!out) {
        std::cerr << "Cannot open output file: " << argv[1] << '\n';
        return 1;
    }
    out << "<!DOCTYPE html>\n";
    html->write(out);
    return 0;
}
