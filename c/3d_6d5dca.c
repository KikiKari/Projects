// abstraction-provenance: {"artifact_sha256": "d2639a171b9b37b927126ab221fb678b5885330fa9a56c05398be9c3bc07c2c1", "source_sha256": "6d5dca1c8e19dae2ce42eb7176af64667ccb1401e8cd9c26f7687d201f7eeca8", "target_language": "c"}
// 3d.html — portiert nach c
// Quelle: html, Projects@TikTok-Live-Companion:public/3d.html
// auch in: Projects@TikTok-Live-Companion-Android:public/3d.html
// auch in: Projects@TikTok-Live-Companion-iOS:public/3d.html
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:public/3d.html
// auch in: 1 weiteren Fundstellen
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

void write_html_header(FILE *file) {
    fprintf(file, "<!DOCTYPE html>\n");
    fprintf(file, "<html lang=\"de\">\n<head>\n");
    fprintf(file, "<meta charset=\"utf-8\">\n");
    fprintf(file, "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n");
    fprintf(file, "<title>TikTok LIVE Companion — Interaktive Architektur</title>\n");
    fprintf(file, "<meta name=\"description\" content=\"Die Schichtsicht der Browser-Erweiterung: Quelle, Beobachtung, Zustand, Ausgabe.\">\n");
    fprintf(file, "<meta name=\"theme-color\" content=\"#fe2c55\">\n");
    fprintf(file, "<style>\n");
    fprintf(file, "  :root{\n");
    fprintf(file, "    --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n");
    fprintf(file, "    --ac:#fe2c55; --buehne:#0e1420; --buehne-line:#1d2739;\n");
    fprintf(file, "    color-scheme: light;\n");
    fprintf(file, "  }\n");
    fprintf(file, "  @media (prefers-color-scheme: dark){\n");
    fprintf(file, "    :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n");
    fprintf(file, "           color-scheme: dark; }\n");
    fprintf(file, "  }\n");
    fprintf(file, "  *{box-sizing:border-box}\n");
    fprintf(file, "  body{margin:0;background:var(--bg);color:var(--text);\n");
    fprintf(file, "       font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
    fprintf(file, "  .wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n");
    fprintf(file, "  .technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n");
    fprintf(file, "           color:var(--ac);margin:0 0 10px}\n");
    fprintf(file, "  h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n");
    fprintf(file, "  .lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n");
    fprintf(file, "  .raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n");
    fprintf(file, "  @media (max-width:880px){ .raster{grid-template-columns:1fr} }\n");
    fprintf(file, "  .buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n");
    fprintf(file, "          min-height:520px;aspect-ratio:16/11}\n");
    fprintf(file, "  .buehne canvas{display:block;width:100%%;height:100%%}\n");
    fprintf(file, "  .knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n");
    fprintf(file, "  button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n");
    fprintf(file, "         border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n");
    fprintf(file, "  button:hover{border-color:var(--ac)}\n");
    fprintf(file, "  button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n");
    fprintf(file, "  .karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n");
    fprintf(file, "  .karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n");
    fprintf(file, "            color:var(--muted);margin:0 0 12px}\n");
    fprintf(file, "  .karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n");
    fprintf(file, "  .karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n");
    fprintf(file, "  .feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n");
    fprintf(file, "  .feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n");
    fprintf(file, "           color:var(--muted);margin:0 0 3px}\n");
    fprintf(file, "  .feld dd{margin:0;font-weight:650}\n");
    fprintf(file, "  .blaettern{display:flex;gap:8px;margin-top:16px}\n");
    fprintf(file, "  .blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n");
    fprintf(file, "  .legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n");
    fprintf(file, "  .legende span{display:inline-flex;align-items:center;gap:9px}\n");
    fprintf(file, "  .strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n");
    fprintf(file, "  .fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n");
    fprintf(file, "  .fehler{padding:40px;text-align:center;color:var(--muted)}\n");
    fprintf(file, "  a{color:var(--ac)}\n");
    fprintf(file, "</style>\n");
    fprintf(file, "</head>\n<body>\n");
}

void write_html_body(FILE *file) {
    fprintf(file, "<div class=\"wrap\">\n\n");
    fprintf(file, "  <p class=\"technik\">three.js · r128</p>\n");
    fprintf(file, "  <h1>TikTok LIVE Companion</h1>\n");
    fprintf(file, "  <p class=\"lede\">Die Schichtsicht der Browser-Erweiterung: Quelle, Beobachtung, Zustand, Ausgabe.</p>\n\n");
    fprintf(file, "  <div class=\"raster\">\n");
    fprintf(file, "    <div class=\"buehne\" id=\"buehne\">\n");
    fprintf(file, "      <div class=\"knoepfe\">\n");
    fprintf(file, "        <button id=\"btn-plus\" title=\"Näher\">+</button>\n");
    fprintf(file, "        <button id=\"btn-minus\" title=\"Weiter weg\">−</button>\n");
    fprintf(file, "        <button id=\"btn-reset\">Zurücksetzen</button>\n");
    fprintf(file, "        <button id=\"btn-iso\" aria-pressed=\"true\" title=\"Isometrisch oder perspektivisch\">Iso</button>\n");
    fprintf(file, "      </div>\n");
    fprintf(file, "    </div>\n\n");
    fprintf(file, "    <aside class=\"karte\">\n");
    fprintf(file, "      <h2>Ausgewählter Knoten</h2>\n");
    fprintf(file, "      <h3 id=\"k-name\">—</h3>\n");
    fprintf(file, "      <p class=\"sub\" id=\"k-sub\">Knoten anklicken oder durchblättern</p>\n");
    fprintf(file, "      <dl class=\"feld\"><dt>Schicht</dt><dd id=\"k-schicht\">—</dd></dl>\n");
    fprintf(file, "      <dl class=\"feld\"><dt>ID</dt><dd id=\"k-id\">—</dd></dl>\n");
    fprintf(file, "      <div class=\"blaettern\">\n");
    fprintf(file, "        <button id=\"btn-prev\">←<br>Vorheriger</button>\n");
    fprintf(file, "        <button id=\"btn-next\">Nächster<br>→</button>\n");
    fprintf(file, "      </div>\n");
    fprintf(file, "    </aside>\n");
    fprintf(file, "  </div>\n\n");
    fprintf(file, "  <div class=\"legende\" id=\"legende\"></div>\n");
    fprintf(file, "  <p class=\"fuss\">Schematische Dokumentationsansicht — Blockgrößen messen weder Datenmenge noch Leistung. Keine Telemetrie, keine Fernabfragen: Die Seite lädt einmalig three.js vom CDN und rechnet danach ausschließlich lokal.</p>\n\n");
    fprintf(file, "</div>\n\n");
}

void write_script_tag(FILE *file) {
    fprintf(file, "<script src=\"https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js\"></script>\n");
    fprintf(file, "<script>\n");
    fprintf(file, "(function(){\n");
    fprintf(file, "  \"use strict\";\n");
    fprintf(file, "  var SPEC = {\"schichten\": [{\"name\": \"Quelle\", \"farbe\": \"#5f6773\", \"blocks\": [{\"id\": \"tiktok-live-tab\", \"name\": \"TikTok-LIVE-Tab\", \"untertitel\": \"oeffentliche Seite\"}, {\"id\": \"oeffentliche-dom-daten\", \"name\": \"oeffentliche DOM-Daten\", \"untertitel\": \"gelesen\"}, {\"id\": \"eingebettete-metadaten\", \"name\": \"eingebettete Metadaten\", \"untertitel\": \"JSON\"}]}, {\"name\": \"Beobachtung\", \"farbe\": \"#2481cc\", \"blocks\": [{\"id\": \"content-js\", \"name\": \"content.js\", \"untertitel\": \"isolierte Welt\"}, {\"id\": \"websocket-hook\", \"name\": \"WebSocket-Hook\", \"untertitel\": \"passiv\"}]}, {\"name\": \"Zustand\", \"farbe\": \"#6d5bd0\", \"blocks\": [{\"id\": \"background-js\", \"name\": \"background.js\", \"untertitel\": \"Filter + Zustand\"}, {\"id\": \"storage-session\", \"name\": \"storage.session\", \"untertitel\": \"fluechtig\"}]}, {\"name\": \"Ausgabe\", \"farbe\": \"#fe2c55\", \"blocks\": [{\"id\": \"seitenpanel\", \"name\": \"Seitenpanel\", \"untertitel\": \"textContent\"}, {\"id\": \"vorlesen\", \"name\": \"Vorlesen\", \"untertitel\": \"lokal\"}, {\"id\": \"playersteuerung\", \"name\": \"Playersteuerung\", \"untertitel\": \"vorhandener Player\"}]}, {\"name\": \"Doku\", \"farbe\": \"#0f766e\", \"blocks\": [{\"id\": \"docs-de\", \"name\": \"docs/de\", \"untertitel\": \"deutsch\"}, {\"id\": \"docs-en\", \"name\": \"docs/en\", \"untertitel\": \"englisch\"}, {\"id\": \"vercel-site\", \"name\": \"Vercel-Site\", \"untertitel\": \"statisch\"}]}], \"kanten\": [{\"von\": \"tiktok-live-tab\", \"nach\": \"content-js\", \"art\": \"fluss\"}, {\"von\": \"oeffentliche-dom-daten\", \"nach\": \"websocket-hook\", \"art\": \"fluss\"}, {\"von\": \"eingebettete-metadaten\", \"nach\": \"content-js\", \"art\": \"fluss\"}, {\"von\": \"content-js\", \"nach\": \"background-js\", \"art\": \"fluss\"}, {\"von\": \"websocket-hook\", \"nach\": \"storage-session\", \"art\": \"fluss\"}, {\"von\": \"background-js\", \"nach\": \"seitenpanel\", \"art\": \"fluss\"}, {\"von\": \"storage-session\", \"nach\": \"vorlesen\", \"art\": \"fluss\"}, {\"von\": \"seitenpanel\", \"nach\": \"docs-de\", \"art\": \"fluss\"}, {\"von\": \"vorlesen\", \"nach\": \"docs-en\", \"art\": \"fluss\"}, {\"von\": \"playersteuerung\", \"nach\": \"vercel-site\", \"art\": \"fluss\"}], \"kantenarten\": [{\"art\": \"fluss\", \"farbe\": \"#fe2c55\", \"stil\": \"voll\", \"text\": \"Fluss von unten nach oben\"}]};\n\n");
    fprintf(file, "  var buehne = document.getElementById(\"buehne\");\n");
    fprintf(file, "  if (typeof THREE === \"undefined\"){\n");
    fprintf(file, "    buehne.insertAdjacentHTML(\"beforeend\",\n");
    fprintf(file, "      '<div class=\"fehler\">three.js konnte nicht geladen werden. ' +\n");
    fprintf(file, "      'Die Seite braucht einmalig Netzzugang zum CDN.</div>');\n");
    fprintf(file, "    return;\n");
    fprintf(file, "  }\n\n");
    fprintf(file, "  // ---------------------------------------------------------------- Szene ---\n");
    fprintf(file, "  var szene = new THREE.Scene();\n");
    fprintf(file, "  szene.background = new THREE.Color(0x0e1420);\n");
    fprintf(file, "  var renderer = new THREE.WebGLRenderer({antialias:true});\n");
    fprintf(file, "  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));\n");
    fprintf(file, "  buehne.appendChild(renderer.domElement);\n\n");
    fprintf(file, "  var D = 26, radius = 82, aspekt = 1;\n");
    fprintf(file, "  var kameraIso = new THREE.OrthographicCamera(-D, D, D, -D, 0.1, 600);\n");
    fprintf(file, "  var kameraPersp = new THREE.PerspectiveCamera(42, 1, 0.1, 600);\n");
    fprintf(file, "  var kamera = kameraIso, iso = true;\n\n");
    fprintf(file, "  szene.add(new THREE.AmbientLight(0xffffff, 0.66));\n");
    fprintf(file, "  var licht = new THREE.DirectionalLight(0xffffff, 0.8);\n");
    fprintf(file, "  licht.position.set(30, 46, 26); szene.add(licht);\n");
    fprintf(file, "  var gegen = new THREE.DirectionalLight(0x8ea2ff, 0.3);\n");
    fprintf(file, "  gegen.position.set(-32, 16, -28); szene.add(gegen);\n\n");
    fprintf(file, "  var raster = new THREE.GridHelper(110, 34, 0x25324a, 0x1a2333);\n");
    fprintf(file, "  raster.position.y = -24; szene.add(raster);\n\n");
    fprintf(file, "  // ------------------------------------------------------------ Schilder ---\n");
    fprintf(file, "  // Text auf eine Textur, dann als Billboard — bleibt bei jeder Drehung lesbar.\n");
    fprintf(file, "  function schild(text, unter){\n");
    fprintf(file, "    var c = document.createElement(\"canvas\"), x = c.getContext(\"2d\");\n");
    fprintf(file, "    var f1 = \"700 40px -apple-system,Segoe UI,Roboto,sans-serif\";\n");
    fprintf(file, "    var f2 = \"500 27px -apple-system,Segoe UI,Roboto,sans-serif\";\n");
    fprintf(file, "    x.font = f1; var w1 = x.measureText(text).width;\n");
    fprintf(file, "    x.font = f2; var w2 = unter ? x.measureText(unter).width : 0;\n");
    fprintf(file, "    var w = Math.ceil(Math.max(w1, w2)) + 40, h = unter ? 96 : 62;\n");
    fprintf(file, "    c.width = w; c.height = h;\n");
    fprintf(file, "    x = c.getContext(\"2d\");\n");
    fprintf(file, "    x.fillStyle = \"rgba(255,255,255,.95)\";\n");
    fprintf(file, "    if (x.roundRect){ x.beginPath(); x.roundRect(0,0,w,h,13); x.fill(); }\n");
    fprintf(file, "    else x.fillRect(0,0,w,h);\n");
    fprintf(file, "    x.fillStyle = \"#16191d\"; x.font = f1; x.textBaseline = \"middle\";\n");
    fprintf(file, "    x.fillText(text, 20, unter ? 32 : 31);\n");
    fprintf(file, "    if (unter){ x.fillStyle = \"#5f6773\"; x.font = f2; x.fillText(unter, 20, 68); }\n");
    fprintf(file, "    var t = new THREE.CanvasTexture(c); t.minFilter = THREE.LinearFilter;\n");
    fprintf(file, "    var s = new THREE.Sprite(new THREE.SpriteMaterial({map:t, transparent:true, depthTest:false}));\n");
    fprintf(file, "    s.scale.set(w/62*2.5, h/62*2.5, 1);\n");
    fprintf(file, "    s.renderOrder = 999;\n");
    fprintf(file, "    return s;\n");
    fprintf(file, "  }\n\n");
    fprintf(file, "  // -------------------------------------------------------------- Aufbau ---\n");
    fprintf(file, "  var BW = 7.4, BD = 4.2, BH = 1.7, LUFT = 1.3, ABSTAND = 11.4, START = -17;\n");
    fprintf(file, "  var knoten = [], nachId = {}, klickbar = [];\n");
    fprintf(file, "  var gruppe = new THREE.Group();\n\n");
    fprintf(file, "  SPEC.schichten.forEach(function(sch, si){\n");
    fprintf(file, "    var y = START + si * ABSTAND;\n");
    fprintf(file, "    var bl = sch.blocks.map(function(b){\n");
    fprintf(file, "      return (typeof b === \"string\") ? {id:null, name:b, untertitel:\"\"} : b;\n");
    fprintf(file, "    });\n");
    fprintf(file, "    var spalten = Math.max(1, Math.ceil(bl.length / 2));\n");
    fprintf(file, "    var reihen = bl.length <= 1 ? 1 : 2;\n");
    fprintf(file, "    var gx = spalten*BW + (spalten-1)*LUFT, gz = reihen*BD + (reihen-1)*LUFT;\n\n");
    fprintf(file, "    var platte = new THREE.Mesh(\n");
    fprintf(file, "      new THREE.BoxGeometry(gx+3, 0.6, gz+3),\n");
    fprintf(file, "      new THREE.MeshLambertMaterial({color:new THREE.Color(sch.farbe).multiplyScalar(0.4)}));\n");
    fprintf(file, "    platte.position.set(0, y-1.7, 0); gruppe.add(platte);\n\n");
    fprintf(file, "    bl.forEach(function(b, i){\n");
    fprintf(file, "      var sp = i %% spalten, re = Math.floor(i / spalten);\n");
    fprintf(file, "      var x = -gx/2 + BW/2 + sp*(BW+LUFT), z = -gz/2 + BD/2 + re*(BD+LUFT);\n");
    fprintf(file, "      var mat = new THREE.MeshLambertMaterial({color:sch.farbe});\n");
    fprintf(file, "      var m = new THREE.Mesh(new THREE.BoxGeometry(BW, BH, BD), mat);\n");
    fprintf(file, "      m.position.set(x, y, z);\n");
    fprintf(file, "      gruppe.add(m); klickbar.push(m);\n");
    fprintf(file, "      var kante = new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry),\n");
    fprintf(file, "        new THREE.LineBasicMaterial({color:0x0e1420, transparent:true, opacity:.55}));\n");
    fprintf(file, "      kante.position.copy(m.position); gruppe.add(kante);\n\n");
    fprintf(file, "      var s = schild(b.name, b.untertitel);\n");
    fprintf(file, "      s.position.set(x, y + BH/2 + (b.untertitel ? 2.1 : 1.6), z);\n");
    fprintf(file, "      gruppe.add(s);\n\n");
    fprintf(file, "      var id = b.id || (b.name.toLowerCase().replace(/[^a-z0-9]+/g, \"-\").replace(/^-|-$/g, \"\"));\n");
    fprintf(file, "      var eintrag = {id:id, name:b.name, untertitel:b.untertitel||\"\", schicht:sch.name,\n");
    fprintf(file, "                     mesh:m, mat:mat, farbe:new THREE.Color(sch.farbe), pos:m.position};\n");
    fprintf(file, "      m.userData.index = knoten.length;\n");
    fprintf(file, "      knoten.push(eintrag); nachId[id] = eintrag;\n");
    fprintf(file, "    });\n");
    fprintf(file, "  });\n\n");
    fprintf(file, "  // -------------------------------------------------------------- Kanten ---\n");
    fprintf(file, "  var STIL = {};\n");
    fprintf(file, "  (SPEC.kantenarten || []).forEach(function(a){ STIL[a.art] = a; });\n\n");
    fprintf(file, "  (SPEC.kanten || []).forEach(function(k){\n");
    fprintf(file, "    var a = nachId[k.von], b = nachId[k.nach];\n");
    fprintf(file, "    if (!a || !b) return;\n");
    fprintf(file, "    var art = STIL[k.art] || {farbe:\"#8ea2ff\", stil:\"voll\"};\n");
    fprintf(file, "    var g = new THREE.BufferGeometry().setFromPoints([\n");
    fprintf(file, "      a.pos.clone().setY(a.pos.y + 0.9), b.pos.clone().setY(b.pos.y - 0.9)]);\n");
    fprintf(file, "    var linie;\n");
    fprintf(file, "    if (art.stil === \"gestrichelt\"){\n");
    fprintf(file, "      linie = new THREE.Line(g, new THREE.LineDashedMaterial(\n");
    fprintf(file, "        {color:art.farbe, dashSize:1.4, gapSize:1.0, transparent:true, opacity:.9}));\n");
    fprintf(file, "      linie.computeLineDistances();\n");
    fprintf(file, "    } else {\n");
    fprintf(file, "      linie = new THREE.Line(g, new THREE.LineBasicMaterial(\n");
    fprintf(file, "        {color:art.farbe, transparent:true, opacity:.85}));\n");
    fprintf(file, "    }\n");
    fprintf(file, "    gruppe.add(linie);\n");
    fprintf(file, "  });\n\n");
    fprintf(file, "  szene.add(gruppe);\n\n");
    fprintf(file, "  var leg = document.getElementById(\"legende\");\n");
    fprintf(file, "  (SPEC.kantenarten || []).forEach(function(a){\n");
    fprintf(file, "    var s = document.createElement(\"span\");\n");
    fprintf(file, "    s.innerHTML = '<i class=\"strich\" style=\"border-top-color:' + a.farbe +\n");
    fprintf(file, "                  ';border-top-style:' + (a.stil === \"gestrichelt\" ? \"dashed\" : \"solid\") +\n");
    fprintf(file, "                  '\"></i>' + a.text;\n");
    fprintf(file, "    leg.appendChild(s);\n");
    fprintf(file, "  });\n\n");
    fprintf(file, "  // ------------------------------------------------------------- Auswahl ---\n");
    fprintf(file, "  var aktiv = -1;\n");
    fprintf(file, "  function waehle(i){\n");
    fprintf(file, "    if (aktiv >= 0){\n");
    fprintf(file, "      knoten[aktiv].mat.color.copy(knoten[aktiv].farbe);\n");
    fprintf(file, "      knoten[aktiv].mat.emissive.setHex(0x000000);\n");
    fprintf(file, "      knoten[aktiv].mesh.scale.set(1,1,1);\n");
    fprintf(file, "    }\n");
    fprintf(file, "    aktiv = ((i %% knoten.length) + knoten.length) %% knoten.length;\n");
    fprintf(file, "    var k = knoten[aktiv];\n");
    fprintf(file, "    k.mat.emissive.setHex(0x333333);\n");
    fprintf(file, "    k.mesh.scale.set(1.1, 1.5, 1.1);\n");
    fprintf(file, "    document.getElementById(\"k-name\").textContent = k.name;\n");
    fprintf(file, "    document.getElementById(\"k-sub\").textContent = k.untertitel || \"—\";\n");
    fprintf(file, "    document.getElementById(\"k-schicht\").textContent = k.schicht;\n");
    fprintf(file, "    document.getElementById(\"k-id\").textContent = k.id;\n");
    fprintf(file, "  }\n\n");
    fprintf(file, "  var strahl = new THREE.Raycaster(), zeiger = new THREE.Vector2();\n");
    fprintf(file, "  renderer.domElement.addEventListener(\"click\", function(e){\n");
    fprintf(file, "    if (gezogen) return;\n");
    fprintf(file, "    var r = renderer.domElement.getBoundingClientRect();\n");
    fprintf(file, "    zeiger.x = ((e.clientX - r.left) / r.width) * 2 - 1;\n");
    fprintf(file, "    zeiger.y = -((e.clientY - r.top) / r.height) * 2 + 1;\n");
    fprintf(file, "    strahl.setFromCamera(zeiger, kamera);\n");
    fprintf(file, "    var treffer = strahl.intersectObjects(klickbar, false);\n");
    fprintf(file, "    if (treffer.length) waehle(treffer[0].object.userData.index);\n");
    fprintf(file, "  });\n");
    fprintf(file, "  document.getElementById(\"btn-prev\").addEventListener(\"click\", function(){ waehle(aktiv - 1); });\n");
    fprintf(file, "  document.getElementById(\"btn-next\").addEventListener(\"click\", function(){ waehle(aktiv + 1); });\n\n");
    fprintf(file, "  // ------------------------------------------------------------- Kamera ----\n");
    fprintf(file, "  var azimut = Math.PI/4, elevation = 0.62, rotiert = true;\n");
    fprintf(file, "  function stelle(){\n");
    fprintf(file, "    var x = radius*Math.cos(elevation)*Math.sin(azimut);\n");
    fprintf(file, "    var y = radius*Math.sin(elevation);\n");
    fprintf(file, "    var z = radius*Math.cos(elevation)*Math.cos(azimut);\n");
    fprintf(file, "    kamera.position.set(x, y, z); kamera.lookAt(0, 0, 0);\n");
    fprintf(file, "  }\n");
    fprintf(file, "  var zieht = false, gezogen = false, lx = 0, ly = 0;\n");
    fprintf(file, "  renderer.domElement.addEventListener(\"pointerdown\", function(e){\n");
    fprintf(file, "    zieht = true; gezogen = false; lx = e.clientX; ly = e.clientY;\n");
    fprintf(file, "  });\n");
    fprintf(file, "  window.addEventListener(\"pointermove\", function(e){\n");
    fprintf(file, "    if (!zieht) return;\n");
    fprintf(file, "    if (Math.abs(e.clientX-lx) + Math.abs(e.clientY-ly) > 3){ gezogen = true; rotiert = false; }\n");
    fprintf(file, "    azimut -= (e.clientX - lx) * 0.006;\n");
    fprintf(file, "    elevation = Math.max(0.08, Math.min(1.45, elevation + (e.clientY - ly) * 0.005));\n");
    fprintf(file, "    lx = e.clientX; ly = e.clientY;\n");
    fprintf(file, "  });\n");
    fprintf(file, "  window.addEventListener(\"pointerup\", function(){ zieht = false; setTimeout(function(){ gezogen = false; }, 0); });\n\n");
    fprintf(file, "  function zoom(f){\n");
    fprintf(file, "    if (iso){ D = Math.max(11, Math.min(54, D * f)); groesse(); }\n");
    fprintf(file, "    else { radius = Math.max(32, Math.min(160, radius * f)); }\n");
    fprintf(file, "  }\n");
    fprintf(file, "  document.getElementById(\"btn-plus\").addEventListener(\"click\", function(){ zoom(0.85); });\n");
    fprintf(file, "  document.getElementById(\"btn-minus\").addEventListener(\"click\", function(){ zoom(1.18); });\n");
    fprintf(file, "  renderer.domElement.addEventListener(\"wheel\", function(e){\n");
    fprintf(file, "    e.preventDefault(); zoom(e.deltaY > 0 ? 1.08 : 0.93);\n");
    fprintf(file, "  }, {passive:false});\n");
    fprintf(file, "  document.getElementById(\"btn-reset\").addEventListener(\"click\", function(){\n");
    fprintf(file, "    azimut = Math.PI/4; elevation = 0.62; D = 26; radius = 82; rotiert = true;\n");
    fprintf(file, "    iso = true; kamera = kameraIso;\n");
    fprintf(file, "    document.getElementById(\"btn-iso\").setAttribute(\"aria-pressed\", \"true\");\n");
    fprintf(file, "    document.getElementById(\"btn-iso\").textContent = \"Iso\";\n");
    fprintf(file, "    waehle(0); groesse();\n");
    fprintf(file, "  });\n");
    fprintf(file, "  document.getElementById(\"btn-iso\").addEventListener(\"click\", function(){\n");
    fprintf(file, "    iso = !iso; kamera = iso ? kameraIso : kameraPersp;\n");
    fprintf(file, "    this.setAttribute(\"aria-pressed\", String(iso));\n");
    fprintf(file, "    this.textContent = iso ? \"Iso\" : \"Persp\";\n");
    fprintf(file, "    groesse();\n");
    fprintf(file, "  });\n\n");
    fprintf(file, "  function groesse(){\n");
    fprintf(file, "    var w = buehne.clientWidth, h = buehne.clientHeight;\n");
    fprintf(file, "    aspekt = w / h;\n");
    fprintf(file, "    kameraIso.left = -D*aspekt; kameraIso.right = D*aspekt;\n");
    fprintf(file, "    kameraIso.top = D; kameraIso.bottom = -D; kameraIso.updateProjectionMatrix();\n");
    fprintf(file, "    kameraPersp.aspect = aspekt; kameraPersp.updateProjectionMatrix();\n");
    fprintf(file, "    renderer.setSize(w, h, false);\n");
    fprintf(file, "  }\n");
    fprintf(file, "  window.addEventListener(\"resize\", groesse);\n\n");
    fprintf(file, "  groesse();\n");
    fprintf(file, "  waehle(0);\n");
    fprintf(file, "  (function schleife(){\n");
    fprintf(file, "    requestAnimationFrame(schleife);\n");
    fprintf(file, "    if (rotiert) azimut += 0.003;\n");
    fprintf(file, "    stelle();\n");
    fprintf(file, "    renderer.render(szene, kamera);\n");
    fprintf(file, "  })();\n");
    fprintf(file, "})();\n");
    fprintf(file, "</script>\n");
}

void write_html_footer(FILE *file) {
    fprintf(file, "</body>\n</html>\n");
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <ausgabedatei.html>\n", argv[0]);
        return 1;
    }

    FILE *file = fopen(argv[1], "w");
    if (!file) {
        perror("Fehler beim Öffnen der Datei");
        return 1;
    }

    write_html_header(file);
    write_html_body(file);
    write_script_tag(file);
    write_html_footer(file);

    fclose(file);
    return 0;
}
