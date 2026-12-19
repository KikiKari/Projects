// abstraction-provenance: {"artifact_sha256": "e8d2ffc487ffc6e71a5062ab8400b6d6a8695f6ab39f6c14c6ef95139e42b847", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "c"}
// 3d.html — portiert nach c
// Quelle: html, Projects@secret-vault-public:public/3d.html
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Hilfsfunktion zum Schreiben von HTML-Text mit Escape
static void write_escaped(FILE *f, const char *s) {
    while (*s) {
        switch (*s) {
            case '&': fprintf(f, "&amp;"); break;
            case '<': fprintf(f, "&lt;"); break;
            case '>': fprintf(f, "&gt;"); break;
            case '"': fprintf(f, "&quot;"); break;
            case '\'': fprintf(f, "&#x27;"); break;
            default: fputc(*s, f); break;
        }
        s++;
    }
}

// Hilfsfunktion zum Schreiben von mehrzeiligem HTML
static void write_html(FILE *f, const char *html) {
    fprintf(f, "%s", html);
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Verwendung: %s <ausgabedatei.html>\n", argv[0]);
        return 1;
    }

    FILE *out = fopen(argv[1], "w");
    if (!out) {
        perror("Konnte Datei nicht öffnen");
        return 1;
    }

    // HTML-Struktur schreiben
    fprintf(out, "<!DOCTYPE html>\n");
    fprintf(out, "<html lang=\"de\">\n");
    fprintf(out, "<head>\n");
    fprintf(out, "<meta charset=\"utf-8\">\n");
    fprintf(out, "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n");
    fprintf(out, "<title>Secret-Vault Public — Interaktive Architektur</title>\n");
    fprintf(out, "<meta name=\"description\" content=\"Vom Passwort zur verschlüsselten Datei — jede Schicht bleibt im Browser. Drehen, zoomen, Knoten auswählen.\">\n");
    fprintf(out, "<meta name=\"theme-color\" content=\"#5b5bd6\">\n");
    fprintf(out, "<style>\n");
    write_html(out,
":root{\n"
"  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n"
"  --ac:#5b5bd6; --buehne:#0e1420; --buehne-line:#1d2739;\n"
"  color-scheme: light;\n"
"}\n"
"@media (prefers-color-scheme: dark){\n"
"  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n"
"         color-scheme: dark; }\n"
"}\n"
"*{box-sizing:border-box}\n"
"body{margin:0;background:var(--bg);color:var(--text);\n"
"     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n"
".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n"
".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n"
"         color:var(--ac);margin:0 0 10px}\n"
"h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n"
".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n"
".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n"
"@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n"
".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n"
"        min-height:520px;aspect-ratio:16/11}\n"
".buehne canvas{display:block;width:100%;height:100%}\n"
".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n"
"button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n"
"       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n"
"button:hover{border-color:var(--ac)}\n"
"button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n"
".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n"
".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n"
"          color:var(--muted);margin:0 0 12px}\n"
".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n"
".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n"
".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n"
".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n"
"         color:var(--muted);margin:0 0 3px}\n"
".feld dd{margin:0;font-weight:650}\n"
".blaettern{display:flex;gap:8px;margin-top:16px}\n"
".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n"
".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n"
".legende span{display:inline-flex;align-items:center;gap:9px}\n"
".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n"
".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n"
".fehler{padding:40px;text-align:center;color:var(--muted)}\n"
"a{color:var(--ac)}\n"
"</style>\n");
    fprintf(out, "</head>\n<body>\n<div class=\"wrap\">\n\n");
    fprintf(out, "<p class=\"technik\">three.js · r128</p>\n");
    fprintf(out, "<h1>Secret-Vault Public</h1>\n");
    fprintf(out, "<p class=\"lede\">Vom Passwort zur verschlüsselten Datei — jede Schicht bleibt im Browser. Drehen, zoomen, Knoten auswählen.</p>\n\n");

    fprintf(out, "<div class=\"raster\">\n");
    fprintf(out, "<div class=\"buehne\" id=\"buehne\">\n");
    fprintf(out, "<div class=\"knoepfe\">\n");
    fprintf(out, "<button id=\"btn-plus\" title=\"Näher\">+</button>\n");
    fprintf(out, "<button id=\"btn-minus\" title=\"Weiter weg\">−</button>\n");
    fprintf(out, "<button id=\"btn-reset\">Zurücksetzen</button>\n");
    fprintf(out, "<button id=\"btn-iso\" aria-pressed=\"true\" title=\"Isometrisch oder perspektivisch\">Iso</button>\n");
    fprintf(out, "</div>\n</div>\n\n");

    fprintf(out, "<aside class=\"karte\">\n");
    fprintf(out, "<h2>Ausgewählter Knoten</h2>\n");
    fprintf(out, "<h3 id=\"k-name\">—</h3>\n");
    fprintf(out, "<p class=\"sub\" id=\"k-sub\">Knoten anklicken oder durchblättern</p>\n");
    fprintf(out, "<dl class=\"feld\"><dt>Schicht</dt><dd id=\"k-schicht\">—</dd></dl>\n");
    fprintf(out, "<dl class=\"feld\"><dt>ID</dt><dd id=\"k-id\">—</dd></dl>\n");
    fprintf(out, "<div class=\"blaettern\">\n");
    fprintf(out, "<button id=\"btn-prev\">←<br>Vorheriger</button>\n");
    fprintf(out, "<button id=\"btn-next\">Nächster<br>→</button>\n");
    fprintf(out, "</div>\n</aside>\n</div>\n\n");

    fprintf(out, "<div class=\"legende\" id=\"legende\"></div>\n");
    fprintf(out, "<p class=\"fuss\">Schematische Dokumentationsansicht — Blockgrößen messen weder Datenmenge noch Leistung. Keine Telemetrie, keine Fernabfragen: Die Seite lädt einmalig three.js vom CDN und rechnet danach ausschließlich lokal.</p>\n\n");
    fprintf(out, "</div>\n");

    fprintf(out, "<script src=\"https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js\"></script>\n");
    fprintf(out, "<script>\n");
    write_html(out,
"(function(){\n"
"  \"use strict\";\n"
"  var SPEC = {\"schichten\": [{\"name\": \"Eingaben\", \"farbe\": \"#5f6773\", \"blocks\": [{\"id\": \"passphrase\", \"name\": \"Passphrase\", \"untertitel\": \"nie gespeichert\"}, {\"id\": \"vault-datei\", \"name\": \"Vault-Datei\", \"untertitel\": \"Ciphertext\"}, {\"id\": \"neue-felder\", \"name\": \"neue Felder\", \"untertitel\": \"Formular\"}]}, {\"name\": \"Schluesselableitung\", \"farbe\": \"#2481cc\", \"blocks\": [{\"id\": \"pbkdf2-210k\", \"name\": \"PBKDF2 210k\", \"untertitel\": \"Iterationen\"}, {\"id\": \"salt-16-b\", \"name\": \"Salt 16 B\", \"untertitel\": \"zufaellig\"}, {\"id\": \"sha-256\", \"name\": \"SHA-256\", \"untertitel\": \"HMAC\"}]}, {\"name\": \"Verschluesselung\", \"farbe\": \"#5b5bd6\", \"blocks\": [{\"id\": \"aes-256-gcm\", \"name\": \"AES-256-GCM\", \"untertitel\": \"authentisiert\"}, {\"id\": \"iv-12-b\", \"name\": \"IV 12 B\", \"untertitel\": \"nie doppelt\"}, {\"id\": \"crypto-subtle\", \"name\": \"crypto.subtle\", \"untertitel\": \"WebCrypto\"}]}, {\"name\": \"Verwaltung\", \"farbe\": \"#b45309\", \"blocks\": [{\"id\": \"anbieter\", \"name\": \"Anbieter\", \"untertitel\": \"Gruppen\"}, {\"id\": \"felder\", \"name\": \"Felder\", \"untertitel\": \"Schluessel/Wert\"}, {\"id\": \"rotation\", \"name\": \"Rotation\", \"untertitel\": \"neuer Wert\"}]}, {\"name\": \"Ausgabe\", \"farbe\": \"#22a06b\", \"blocks\": [{\"id\": \"download\", \"name\": \"Download\", \"untertitel\": \"Blob-URL\"}, {\"id\": \"export\", \"name\": \"Export\", \"untertitel\": \"JSON\"}, {\"id\": \"zwischenablage\", \"name\": \"Zwischenablage\", \"untertitel\": \"nur auf Klick\"}]}], \"kanten\": [{\"von\": \"passphrase\", \"nach\": \"pbkdf2-210k\", \"art\": \"fluss\"}, {\"von\": \"vault-datei\", \"nach\": \"salt-16-b\", \"art\": \"fluss\"}, {\"von\": \"neue-felder\", \"nach\": \"sha-256\", \"art\": \"fluss\"}, {\"von\": \"pbkdf2-210k\", \"nach\": \"aes-256-gcm\", \"art\": \"fluss\"}, {\"von\": \"salt-16-b\", \"nach\": \"iv-12-b\", \"art\": \"fluss\"}, {\"von\": \"sha-256\", \"nach\": \"crypto-subtle\", \"art\": \"fluss\"}, {\"von\": \"aes-256-gcm\", \"nach\": \"anbieter\", \"art\": \"fluss\"}, {\"von\": \"iv-12-b\", \"nach\": \"felder\", \"art\": \"fluss\"}, {\"von\": \"crypto-subtle\", \"nach\": \"rotation\", \"art\": \"fluss\"}, {\"von\": \"anbieter\", \"nach\": \"download\", \"art\": \"fluss\"}, {\"von\": \"felder\", \"nach\": \"export\", \"art\": \"fluss\"}, {\"von\": \"rotation\", \"nach\": \"zwischenablage\", \"art\": \"fluss\"}], \"kantenarten\": [{\"art\": \"fluss\", \"farbe\": \"#5b5bd6\", \"stil\": \"voll\", \"text\": \"Fluss von unten nach oben\"}]};\n\n"
"  var buehne = document.getElementById(\"buehne\");\n"
"  if (typeof THREE === \"undefined\"){\n"
"    buehne.insertAdjacentHTML(\"beforeend\",\n"
"      '<div class=\"fehler\">three.js konnte nicht geladen werden. ' +\n"
"      'Die Seite braucht einmalig Netzzugang zum CDN.</div>');\n"
"    return;\n"
"  }\n\n"
"  // ---------------------------------------------------------------- Szene ---\n"
"  var szene = new THREE.Scene();\n"
"  szene.background = new THREE.Color(0x0e1420);\n"
"  var renderer = new THREE.WebGLRenderer({antialias:true});\n"
"  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));\n"
"  buehne.appendChild(renderer.domElement);\n\n"
"  var D = 26, radius = 82, aspekt = 1;\n"
"  var kameraIso = new THREE.OrthographicCamera(-D, D, D, -D, 0.1, 600);\n"
"  var kameraPersp = new THREE.PerspectiveCamera(42, 1, 0.1, 600);\n"
"  var kamera = kameraIso, iso = true;\n\n"
"  szene.add(new THREE.AmbientLight(0xffffff, 0.66));\n"
"  var licht = new THREE.DirectionalLight(0xffffff, 0.8);\n"
"  licht.position.set(30, 46, 26); szene.add(licht);\n"
"  var gegen = new THREE.DirectionalLight(0x8ea2ff, 0.3);\n"
"  gegen.position.set(-32, 16, -28); szene.add(gegen);\n\n"
"  var raster = new THREE.GridHelper(110, 34, 0x25324a, 0x1a2333);\n"
"  raster.position.y = -24; szene.add(raster);\n\n"
"  // ------------------------------------------------------------ Schilder ---\n"
"  // Text auf eine Textur, dann als Billboard — bleibt bei jeder Drehung lesbar.\n"
"  function schild(text, unter){\n"
"    var c = document.createElement(\"canvas\"), x = c.getContext(\"2d\");\n"
"    var f1 = \"700 40px -apple-system,Segoe UI,Roboto,sans-serif\";\n"
"    var f2 = \"500 27px -apple-system,Segoe UI,Roboto,sans-serif\";\n"
"    x.font = f1; var w1 = x.measureText(text).width;\n"
"    x.font = f2; var w2 = unter ? x.measureText(unter).width : 0;\n"
"    var w = Math.ceil(Math.max(w1, w2)) + 40, h = unter ? 96 : 62;\n"
"    c.width = w; c.height = h;\n"
"    x = c.getContext(\"2d\");\n"
"    x.fillStyle = \"rgba(255,255,255,.95)\";\n"
"    if (x.roundRect){ x.beginPath(); x.roundRect(0,0,w,h,13); x.fill(); }\n"
"    else x.fillRect(0,0,w,h);\n"
"    x.fillStyle = \"#16191d\"; x.font = f1; x.textBaseline = \"middle\";\n"
"    x.fillText(text, 20, unter ? 32 : 31);\n"
"    if (unter){ x.fillStyle = \"#5f6773\"; x.font = f2; x.fillText(unter, 20, 68); }\n"
"    var t = new THREE.CanvasTexture(c); t.minFilter = THREE.LinearFilter;\n"
"    var s = new THREE.Sprite(new THREE.SpriteMaterial({map:t, transparent:true, depthTest:false}));\n"
"    s.scale.set(w/62*2.5, h/62*2.5, 1);\n"
"    s.renderOrder = 999;\n"
"    return s;\n"
"  }\n\n"
"  // -------------------------------------------------------------- Aufbau ---\n"
"  var BW = 7.4, BD = 4.2, BH = 1.7, LUFT = 1.3, ABSTAND = 11.4, START = -17;\n"
"  var knoten = [], nachId = {}, klickbar = [];\n"
"  var gruppe = new THREE.Group();\n\n"
"  SPEC.schichten.forEach(function(sch, si){\n"
"    var y = START + si * ABSTAND;\n"
"    var bl = sch.blocks.map(function(b){\n"
"      return (typeof b === \"string\") ? {id:null, name:b, untertitel:\"\"} : b;\n"
"    });\n"
"    var spalten = Math.max(1, Math.ceil(bl.length / 2));\n"
"    var reihen = bl.length <= 1 ? 1 : 2;\n"
"    var gx = spalten*BW + (spalten-1)*LUFT, gz = reihen*BD + (reihen-1)*LUFT;\n\n"
"    var platte = new THREE.Mesh(\n"
"      new THREE.BoxGeometry(gx+3, 0.6, gz+3),\n"
"      new THREE.MeshLambertMaterial({color:new THREE.Color(sch.farbe).multiplyScalar(0.4)}));\n"
"    platte.position.set(0, y-1.7, 0); gruppe.add(platte);\n\n"
"    bl.forEach(function(b, i){\n"
"      var sp = i % spalten, re = Math.floor(i / spalten);\n"
"      var x = -gx/2 + BW/2 + sp*(BW+LUFT), z = -gz/2 + BD/2 + re*(BD+LUFT);\n"
"      var mat = new THREE.MeshLambertMaterial({color:sch.farbe});\n"
"      var m = new THREE.Mesh(new THREE.BoxGeometry(BW, BH, BD), mat);\n"
"      m.position.set(x, y, z);\n"
"      gruppe.add(m); klickbar.push(m);\n"
"      var kante = new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry),\n"
"        new THREE.LineBasicMaterial({color:0x0e1420, transparent:true, opacity:.55}));\n"
"      kante.position.copy(m.position); gruppe.add(kante);\n\n"
"      var s = schild(b.name, b.untertitel);\n"
"      s.position.set(x, y + BH/2 + (b.untertitel ? 2.1 : 1.6), z);\n"
"      gruppe.add(s);\n\n"
"      var id = b.id || (b.name.toLowerCase().replace(/[^a-z0-9]+/g, \"-\").replace(/^-|-$/g, \"\"));\n"
"      var eintrag = {id:id, name:b.name, untertitel:b.untertitel||\"\", schicht:sch.name,\n"
"                     mesh:m, mat:mat, farbe:new THREE.Color(sch.farbe), pos:m.position};\n"
"      m.userData.index = knoten.length;\n"
"      knoten.push(eintrag); nachId[id] = eintrag;\n"
"    });\n"
"  });\n\n"
"  // -------------------------------------------------------------- Kanten ---\n"
"  var STIL = {};\n"
"  (SPEC.kantenarten || []).forEach(function(a){ STIL[a.art] = a; });\n\n"
"  (SPEC.kanten || []).forEach(function(k){\n"
"    var a = nachId[k.von], b = nachId[k.nach];\n"
"    if (!a || !b) return;\n"
"    var art = STIL[k.art] || {farbe:\"#8ea2ff\", stil:\"voll\"};\n"
"    var g = new THREE.BufferGeometry().setFromPoints([\n"
"      a.pos.clone().setY(a.pos.y + 0.9), b.pos.clone().setY(b.pos.y - 0.9)]);\n"
"    var linie;\n"
"    if (art.stil === \"gestrichelt\"){\n"
"      linie = new THREE.Line(g, new THREE.LineDashedMaterial(\n"
"        {color:art.farbe, dashSize:1.4, gapSize:1.0, transparent:true, opacity:.9}));\n"
"      linie.computeLineDistances();\n"
"    } else {\n"
"      linie = new THREE.Line(g, new THREE.LineBasicMaterial(\n"
"        {color:art.farbe, transparent:true, opacity:.85}));\n"
"    }\n"
"    gruppe.add(linie);\n"
"  });\n\n"
"  szene.add(gruppe);\n\n"
"  var leg = document.getElementById(\"legende\");\n"
"  (SPEC.kantenarten || []).forEach(function(a){\n"
"    var s = document.createElement(\"span\");\n"
"    s.innerHTML = '<i class=\"strich\" style=\"border-top-color:' + a.farbe +\n"
"                  ';border-top-style:' + (a.stil === \"gestrichelt\" ? \"dashed\" : \"solid\") +\n"
"                  '\"></i>' + a.text;\n"
"    leg.appendChild(s);\n"
"  });\n\n"
"  // ------------------------------------------------------------- Auswahl ---\n"
"  var aktiv = -1;\n"
"  function waehle(i){\n"
"    if (aktiv >= 0){\n"
"      knoten[aktiv].mat.color.copy(knoten[aktiv].farbe);\n"
"      knoten[aktiv].mat.emissive.setHex(0x000000);\n"
"      knoten[aktiv].mesh.scale.set(1,1,1);\n"
"    }\n"
"    aktiv = ((i % knoten.length) + knoten.length) % knoten.length;\n"
"    var k = knoten[aktiv];\n"
"    k.mat.emissive.setHex(0x333333);\n"
"    k.mesh.scale.set(1.1, 1.5, 1.1);\n"
"    document.getElementById(\"k-name\").textContent = k.name;\n"
"    document.getElementById(\"k-sub\").textContent = k.untertitel || \"—\";\n"
"    document.getElementById(\"k-schicht\").textContent = k.schicht;\n"
"    document.getElementById(\"k-id\").textContent = k.id;\n"
"  }\n\n"
"  var strahl = new THREE.Raycaster(), zeiger = new THREE.Vector2();\n"
"  renderer.domElement.addEventListener(\"click\", function(e){\n"
"    if (gezogen) return;\n"
"    var r = renderer.domElement.getBoundingClientRect();\n"
"    zeiger.x = ((e.clientX - r.left) / r.width) * 2 - 1;\n"
"    zeiger.y = -((e.clientY - r.top) / r.height) * 2 + 1;\n"
"    strahl.setFromCamera(zeiger, kamera);\n"
"    var treffer = strahl.intersectObjects(klickbar, false);\n"
"    if (treffer.length) waehle(treffer[0].object.userData.index);\n"
"  });\n"
"  document.getElementById(\"btn-prev\").addEventListener(\"click\", function(){ waehle(aktiv - 1); });\n"
"  document.getElementById(\"btn-next\").addEventListener(\"click\", function(){ waehle(aktiv + 1); });\n\n"
"  // ------------------------------------------------------------- Kamera ----\n"
"  var azimut = Math.PI/4, elevation = 0.62, rotiert = true;\n"
"  function stelle(){\n"
"    var x = radius*Math.cos(elevation)*Math.sin(azimut);\n"
"    var y = radius*Math.sin(elevation);\n"
"    var z = radius*Math.cos(elevation)*Math.cos(azimut);\n"
"    kamera.position.set(x, y, z); kamera.lookAt(0, 0, 0);\n"
"  }\n"
"  var zieht = false, gezogen = false, lx = 0, ly = 0;\n"
"  renderer.domElement.addEventListener(\"pointerdown\", function(e){\n"
"    zieht = true; gezogen = false; lx = e.clientX; ly = e.clientY;\n"
"  });\n"
"  window.addEventListener(\"pointermove\", function(e){\n"
"    if (!zieht) return;\n"
"    if (Math.abs(e.clientX-lx) + Math.abs(e.clientY-ly) > 3){ gezogen = true; rotiert = false; }\n"
"    azimut -= (e.clientX - lx) * 0.006;\n"
"    elevation = Math.max(0.08, Math.min(1.45, elevation + (e.clientY - ly) * 0.005));\n"
"    lx = e.clientX; ly = e.clientY;\n"
"  });\n"
"  window.addEventListener(\"pointerup\", function(){ zieht = false; setTimeout(function(){ gezogen = false; }, 0); });\n\n"
"  function zoom(f){\n"
"    if (iso){ D = Math.max(11, Math.min(54, D * f)); groesse(); }\n"
"    else { radius = Math.max(32, Math.min(160, radius * f)); }\n"
"  }\n"
"  document.getElementById(\"btn-plus\").addEventListener(\"click\", function(){ zoom(0.85); });\n"
"  document.getElementById(\"btn-minus\").addEventListener(\"click\", function(){ zoom(1.18); });\n"
"  renderer.domElement.addEventListener(\"wheel\", function(e){\n"
"    e.preventDefault(); zoom(e.deltaY > 0 ? 1.08 : 0.93);\n"
"  }, {passive:false});\n"
"  document.getElementById(\"btn-reset\").addEventListener(\"click\", function(){\n"
"    azimut = Math.PI/4; elevation = 0.62; D = 26; radius = 82; rotiert = true;\n"
"    iso = true; kamera = kameraIso;\n"
"    document.getElementById(\"btn-iso\").setAttribute(\"aria-pressed\", \"true\");\n"
"    document.getElementById(\"btn-iso\").textContent = \"Iso\";\n"
"    waehle(0); groesse();\n"
"  });\n"
"  document.getElementById(\"btn-iso\").addEventListener(\"click\", function(){\n"
"    iso = !iso; kamera = iso ? kameraIso : kameraPersp;\n"
"    this.setAttribute(\"aria-pressed\", String(iso));\n"
"    this.textContent = iso ? \"Iso\" : \"Persp\";\n"
"    groesse();\n"
"  });\n\n"
"  function groesse(){\n"
"    var w = buehne.clientWidth, h = buehne.clientHeight;\n"
"    aspekt = w / h;\n"
"    kameraIso.left = -D*aspekt; kameraIso.right = D*aspekt;\n"
"    kameraIso.top = D; kameraIso.bottom = -D; kameraIso.updateProjectionMatrix();\n"
"    kameraPersp.aspect = aspekt; kameraPersp.updateProjectionMatrix();\n"
"    renderer.setSize(w, h, false);\n"
"  }\n"
"  window.addEventListener(\"resize\", groesse);\n\n"
"  groesse();\n"
"  waehle(0);\n"
"  (function schleife(){\n"
"    requestAnimationFrame(schleife);\n"
"    if (rotiert) azimut += 0.003;\n"
"    stelle();\n"
"    renderer.render(szene, kamera);\n"
"  })();\n"
"})();\n"
"</script>\n");
    fprintf(out, "</body>\n</html>\n");

    fclose(out);
    return 0;
}
