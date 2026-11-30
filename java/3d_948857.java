// abstraction-provenance: {"artifact_sha256": "ef311e8e2b32190c1e321c2c8d9a92b137b8f9a3e4f7eea6b9a37f2ea224cd68", "source_sha256": "94885729e4ba377ddf2cb9714fce69ca5f9b052fac60946fde97fad90b92060b", "target_language": "java"}
// 3d.html — portiert nach java
// Quelle: html, Projects@tiktok-monitor:public/3d.html
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.util.*;
import java.nio.file.*;

public class HtmlGenerator {
    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Verwendung: java HtmlGenerator <ausgabedatei>");
            System.exit(1);
        }
        
        try {
            generateHtml(args[0]);
        } catch (Exception e) {
            System.err.println("Fehler beim Generieren der HTML-Datei: " + e.getMessage());
            e.printStackTrace();
            System.exit(1);
        }
    }
    
    private static void generateHtml(String outputFile) throws IOException {
        StringBuilder html = new StringBuilder();
        
        // DOCTYPE und HTML-Start
        html.append("<!DOCTYPE html>\n");
        html.append("<html lang=\"de\">\n<head>\n");
        html.append("<meta charset=\"utf-8\">\n");
        html.append("<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n");
        html.append("<title>tt-live — Interaktive Architektur</title>\n");
        html.append("<meta name=\"description\" content=\"Vom @handle zum Ereignis: Auflösung, Prüfung, Daemon — drehen, zoomen, Knoten auswählen.\">\n");
        html.append("<meta name=\"theme-color\" content=\"#fe2c55\">\n");
        
        // Styles
        appendStyles(html);
        
        html.append("</head>\n<body>\n");
        html.append("<div class=\"wrap\">\n\n");
        html.append("  <p class=\"technik\">three.js · r128</p>\n");
        html.append("  <h1>tt-live</h1>\n");
        html.append("  <p class=\"lede\">Vom @handle zum Ereignis: Auflösung, Prüfung, Daemon — drehen, zoomen, Knoten auswählen.</p>\n\n");
        html.append("  <div class=\"raster\">\n");
        html.append("    <div class=\"buehne\" id=\"buehne\">\n");
        html.append("      <div class=\"knoepfe\">\n");
        html.append("        <button id=\"btn-plus\" title=\"Näher\">+</button>\n");
        html.append("        <button id=\"btn-minus\" title=\"Weiter weg\">−</button>\n");
        html.append("        <button id=\"btn-reset\">Zurücksetzen</button>\n");
        html.append("        <button id=\"btn-iso\" aria-pressed=\"true\" title=\"Isometrisch oder perspektivisch\">Iso</button>\n");
        html.append("      </div>\n");
        html.append("    </div>\n\n");
        html.append("    <aside class=\"karte\">\n");
        html.append("      <h2>Ausgewählter Knoten</h2>\n");
        html.append("      <h3 id=\"k-name\">—</h3>\n");
        html.append("      <p class=\"sub\" id=\"k-sub\">Knoten anklicken oder durchblättern</p>\n");
        html.append("      <dl class=\"feld\"><dt>Schicht</dt><dd id=\"k-schicht\">—</dd></dl>\n");
        html.append("      <dl class=\"feld\"><dt>ID</dt><dd id=\"k-id\">—</dd></dl>\n");
        html.append("      <div class=\"blaettern\">\n");
        html.append("        <button id=\"btn-prev\">←<br>Vorheriger</button>\n");
        html.append("        <button id=\"btn-next\">Nächster<br>→</button>\n");
        html.append("      </div>\n");
        html.append("    </aside>\n");
        html.append("  </div>\n\n");
        html.append("  <div class=\"legende\" id=\"legende\"></div>\n");
        html.append("  <p class=\"fuss\">Schematische Dokumentationsansicht — Blockgrößen messen weder Datenmenge noch Leistung. Keine Telemetrie, keine Fernabfragen: Die Seite lädt einmalig three.js vom CDN und rechnet danach ausschließlich lokal.</p>\n\n");
        html.append("</div>\n\n");
        
        // Scripts
        appendScripts(html);
        
        html.append("</body>\n</html>");
        
        // Schreiben in Datei
        Files.write(Paths.get(outputFile), html.toString().getBytes("UTF-8"));
    }
    
    private static void appendStyles(StringBuilder html) {
        html.append("<style>\n");
        html.append("  :root{\n");
        html.append("    --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n");
        html.append("    --ac:#fe2c55; --buehne:#0e1420; --buehne-line:#1d2739;\n");
        html.append("    color-scheme: light;\n");
        html.append("  }\n");
        html.append("  @media (prefers-color-scheme: dark){\n");
        html.append("    :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n");
        html.append("           color-scheme: dark; }\n");
        html.append("  }\n");
        html.append("  *{box-sizing:border-box}\n");
        html.append("  body{margin:0;background:var(--bg);color:var(--text);\n");
        html.append("       font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n");
        html.append("  .wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n");
        html.append("  .technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n");
        html.append("           color:var(--ac);margin:0 0 10px}\n");
        html.append("  h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n");
        html.append("  .lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n");
        html.append("  .raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n");
        html.append("  @media (max-width:880px){ .raster{grid-template-columns:1fr} }\n");
        html.append("  .buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n");
        html.append("          min-height:520px;aspect-ratio:16/11}\n");
        html.append("  .buehne canvas{display:block;width:100%;height:100%}\n");
        html.append("  .knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n");
        html.append("  button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n");
        html.append("         border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n");
        html.append("  button:hover{border-color:var(--ac)}\n");
        html.append("  button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n");
        html.append("  .karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n");
        html.append("  .karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n");
        html.append("            color:var(--muted);margin:0 0 12px}\n");
        html.append("  .karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n");
        html.append("  .karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n");
        html.append("  .feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n");
        html.append("  .feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n");
        html.append("           color:var(--muted);margin:0 0 3px}\n");
        html.append("  .feld dd{margin:0;font-weight:650}\n");
        html.append("  .blaettern{display:flex;gap:8px;margin-top:16px}\n");
        html.append("  .blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n");
        html.append("  .legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n");
        html.append("  .legende span{display:inline-flex;align-items:center;gap:9px}\n");
        html.append("  .strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n");
        html.append("  .fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n");
        html.append("  .fehler{padding:40px;text-align:center;color:var(--muted)}\n");
        html.append("  a{color:var(--ac)}\n");
        html.append("</style>\n");
    }
    
    private static void appendScripts(StringBuilder html) {
        html.append("<script src=\"https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js\"></script>\n");
        html.append("<script>\n");
        html.append("(function(){\n");
        html.append("  \"use strict\";\n");
        html.append("  var SPEC = {\"schichten\": [{\"name\": \"Quellen\", \"farbe\": \"#5f6773\", \"blocks\": [{\"id\": \"tiktok-com-user\", \"name\": \"tiktok.com/@user\", \"untertitel\": \"oeffentlich\"}, {\"id\": \"room-id\", \"name\": \"room_id\", \"untertitel\": \"aufgeloest\"}, {\"id\": \"m3u8\", \"name\": \"m3u8\", \"untertitel\": \"Stream-URL\"}]}, {\"name\": \"Werkzeuge\", \"farbe\": \"#2481cc\", \"blocks\": [{\"id\": \"get-room-id-py\", \"name\": \"get_room_id.py\", \"untertitel\": \"handle -> id\"}, {\"id\": \"check-alive-py\", \"name\": \"check_alive.py\", \"untertitel\": \"live ja/nein\"}, {\"id\": \"tt-live-py\", \"name\": \"tt_live.py\", \"untertitel\": \"alles plus Daemon\"}]}, {\"name\": \"Einstieg\", \"farbe\": \"#6d5bd0\", \"blocks\": [{\"id\": \"tt-live-sh\", \"name\": \"tt-live.sh\", \"untertitel\": \"Einstieg\"}, {\"id\": \"tt-live-json\", \"name\": \"tt-live.json\", \"untertitel\": \"Aufrufe\"}]}, {\"name\": \"Daemon\", \"farbe\": \"#b45309\", \"blocks\": [{\"id\": \"zeitfenster\", \"name\": \"Zeitfenster\", \"untertitel\": \"Dauer + Abstand\"}, {\"id\": \"zustandsspeicher\", \"name\": \"Zustandsspeicher\", \"untertitel\": \"letzter Stand\"}, {\"id\": \"abstand\", \"name\": \"Abstand\", \"untertitel\": \"Takt\"}]}, {\"name\": \"Ereignisse\", \"farbe\": \"#fe2c55\", \"blocks\": [{\"id\": \"go-live\", \"name\": \"go_live\", \"untertitel\": \"Wechsel\"}, {\"id\": \"go-offline\", \"name\": \"go_offline\", \"untertitel\": \"Wechsel\"}, {\"id\": \"rename-detected\", \"name\": \"rename_detected\", \"untertitel\": \"Namenswechsel\"}]}], \"kanten\": [{\"von\": \"tiktok-com-user\", \"nach\": \"get-room-id-py\", \"art\": \"fluss\"}, {\"von\": \"room-id\", \"nach\": \"check-alive-py\", \"art\": \"fluss\"}, {\"von\": \"m3u8\", \"nach\": \"tt-live-py\", \"art\": \"fluss\"}, {\"von\": \"get-room-id-py\", \"nach\": \"tt-live-sh\", \"art\": \"fluss\"}, {\"von\": \"check-alive-py\", \"nach\": \"tt-live-json\", \"art\": \"fluss\"}, {\"von\": \"tt-live-py\", \"nach\": \"tt-live-sh\", \"art\": \"fluss\"}, {\"von\": \"tt-live-sh\", \"nach\": \"zeitfenster\", \"art\": \"fluss\"}, {\"von\": \"tt-live-json\", \"nach\": \"zustandsspeicher\", \"art\": \"fluss\"}, {\"von\": \"zeitfenster\", \"nach\": \"go-live\", \"art\": \"fluss\"}, {\"von\": \"zustandsspeicher\", \"nach\": \"go-offline\", \"art\": \"fluss\"}, {\"von\": \"abstand\", \"nach\": \"rename-detected\", \"art\": \"fluss\"}], \"kantenarten\": [{\"art\": \"fluss\", \"farbe\": \"#fe2c55\", \"stil\": \"voll\", \"text\": \"Fluss von unten nach oben\"}]};\n\n");
        html.append("  var buehne = document.getElementById(\"buehne\");\n");
        html.append("  if (typeof THREE === \"undefined\"){\n");
        html.append("    buehne.insertAdjacentHTML(\"beforeend\",\n");
        html.append("      '<div class=\"fehler\">three.js konnte nicht geladen werden. ' +\n");
        html.append("      'Die Seite braucht einmalig Netzzugang zum CDN.</div>');\n");
        html.append("    return;\n");
        html.append("  }\n\n");
        html.append("  // ---------------------------------------------------------------- Szene ---\n");
        html.append("  var szene = new THREE.Scene();\n");
        html.append("  szene.background = new THREE.Color(0x0e1420);\n");
        html.append("  var renderer = new THREE.WebGLRenderer({antialias:true});\n");
        html.append("  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));\n");
        html.append("  buehne.appendChild(renderer.domElement);\n\n");
        html.append("  var D = 26, radius = 82, aspekt = 1;\n");
        html.append("  var kameraIso = new THREE.OrthographicCamera(-D, D, D, -D, 0.1, 600);\n");
        html.append("  var kameraPersp = new THREE.PerspectiveCamera(42, 1, 0.1, 600);\n");
        html.append("  var kamera = kameraIso, iso = true;\n\n");
        html.append("  szene.add(new THREE.AmbientLight(0xffffff, 0.66));\n");
        html.append("  var licht = new THREE.DirectionalLight(0xffffff, 0.8);\n");
        html.append("  licht.position.set(30, 46, 26); szene.add(licht);\n");
        html.append("  var gegen = new THREE.DirectionalLight(0x8ea2ff, 0.3);\n");
        html.append("  gegen.position.set(-32, 16, -28); szene.add(gegen);\n\n");
        html.append("  var raster = new THREE.GridHelper(110, 34, 0x25324a, 0x1a2333);\n");
        html.append("  raster.position.y = -24; szene.add(raster);\n\n");
        html.append("  // ------------------------------------------------------------ Schilder ---\n");
        html.append("  // Text auf eine Textur, dann als Billboard — bleibt bei jeder Drehung lesbar.\n");
        html.append("  function schild(text, unter){\n");
        html.append("    var c = document.createElement(\"canvas\"), x = c.getContext(\"2d\");\n");
        html.append("    var f1 = \"700 40px -apple-system,Segoe UI,Roboto,sans-serif\";\n");
        html.append("    var f2 = \"500 27px -apple-system,Segoe UI,Roboto,sans-serif\";\n");
        html.append("    x.font = f1; var w1 = x.measureText(text).width;\n");
        html.append("    x.font = f2; var w2 = unter ? x.measureText(unter).width : 0;\n");
        html.append("    var w = Math.ceil(Math.max(w1, w2)) + 40, h = unter ? 96 : 62;\n");
        html.append("    c.width = w; c.height = h;\n");
        html.append("    x = c.getContext(\"2d\");\n");
        html.append("    x.fillStyle = \"rgba(255,255,255,.95)\";\n");
        html.append("    if (x.roundRect){ x.beginPath(); x.roundRect(0,0,w,h,13); x.fill(); }\n");
        html.append("    else x.fillRect(0,0,w,h);\n");
        html.append("    x.fillStyle = \"#16191d\"; x.font = f1; x.textBaseline = \"middle\";\n");
        html.append("    x.fillText(text, 20, unter ? 32 : 31);\n");
        html.append("    if (unter){ x.fillStyle = \"#5f6773\"; x.font = f2; x.fillText(unter, 20, 68); }\n");
        html.append("    var t = new THREE.CanvasTexture(c); t.minFilter = THREE.LinearFilter;\n");
        html.append("    var s = new THREE.Sprite(new THREE.SpriteMaterial({map:t, transparent:true, depthTest:false}));\n");
        html.append("    s.scale.set(w/62*2.5, h/62*2.5, 1);\n");
        html.append("    s.renderOrder = 999;\n");
        html.append("    return s;\n");
        html.append("  }\n\n");
        html.append("  // -------------------------------------------------------------- Aufbau ---\n");
        html.append("  var BW = 7.4, BD = 4.2, BH = 1.7, LUFT = 1.3, ABSTAND = 11.4, START = -17;\n");
        html.append("  var knoten = [], nachId = {}, klickbar = [];\n");
        html.append("  var gruppe = new THREE.Group();\n\n");
        html.append("  SPEC.schichten.forEach(function(sch, si){\n");
        html.append("    var y = START + si * ABSTAND;\n");
        html.append("    var bl = sch.blocks.map(function(b){\n");
        html.append("      return (typeof b === \"string\") ? {id:null, name:b, untertitel:\"\"} : b;\n");
        html.append("    });\n");
        html.append("    var spalten = Math.max(1, Math.ceil(bl.length / 2));\n");
        html.append("    var reihen = bl.length <= 1 ? 1 : 2;\n");
        html.append("    var gx = spalten*BW + (spalten-1)*LUFT, gz = reihen*BD + (reihen-1)*LUFT;\n\n");
        html.append("    var platte = new THREE.Mesh(\n");
        html.append("      new THREE.BoxGeometry(gx+3, 0.6, gz+3),\n");
        html.append("      new THREE.MeshLambertMaterial({color:new THREE.Color(sch.farbe).multiplyScalar(0.4)}));\n");
        html.append("    platte.position.set(0, y-1.7, 0); gruppe.add(platte);\n\n");
        html.append("    bl.forEach(function(b, i){\n");
        html.append("      var sp = i % spalten, re = Math.floor(i / spalten);\n");
        html.append("      var x = -gx/2 + BW/2 + sp*(BW+LUFT), z = -gz/2 + BD/2 + re*(BD+LUFT);\n");
        html.append("      var mat = new THREE.MeshLambertMaterial({color:sch.farbe});\n");
        html.append("      var m = new THREE.Mesh(new THREE.BoxGeometry(BW, BH, BD), mat);\n");
        html.append("      m.position.set(x, y, z);\n");
        html.append("      gruppe.add(m); klickbar.push(m);\n");
        html.append("      var kante = new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry),\n");
        html.append("        new THREE.LineBasicMaterial({color:0x0e1420, transparent:true, opacity:.55}));\n");
        html.append("      kante.position.copy(m.position); gruppe.add(kante);\n\n");
        html.append("      var s = schild(b.name, b.untertitel);\n");
        html.append("      s.position.set(x, y + BH/2 + (b.untertitel ? 2.1 : 1.6), z);\n");
        html.append("      gruppe.add(s);\n\n");
        html.append("      var id = b.id || (b.name.toLowerCase().replace(/[^a-z0-9]+/g, \"-\").replace(/^-|-$/g, \"\"));\n");
        html.append("      var eintrag = {id:id, name:b.name, untertitel:b.untertitel||\"\", schicht:sch.name,\n");
        html.append("                     mesh:m, mat:mat, farbe:new THREE.Color(sch.farbe), pos:m.position};\n");
        html.append("      m.userData.index = knoten.length;\n");
        html.append("      knoten.push(eintrag); nachId[id] = eintrag;\n");
        html.append("    });\n");
        html.append("  });\n\n");
        html.append("  // -------------------------------------------------------------- Kanten ---\n");
        html.append("  var STIL = {};\n");
        html.append("  (SPEC.kantenarten || []).forEach(function(a){ STIL[a.art] = a; });\n\n");
        html.append("  (SPEC.kanten || []).forEach(function(k){\n");
        html.append("    var a = nachId[k.von], b = nachId[k.nach];\n");
        html.append("    if (!a || !b) return;\n");
        html.append("    var art = STIL[k.art] || {farbe:\"#8ea2ff\", stil:\"voll\"};\n");
        html.append("    var g = new THREE.BufferGeometry().setFromPoints([\n");
        html.append("      a.pos.clone().setY(a.pos.y + 0.9), b.pos.clone().setY(b.pos.y - 0.9)]);\n");
        html.append("    var linie;\n");
        html.append("    if (art.stil === \"gestrichelt\"){\n");
        html.append("      linie = new THREE.Line(g, new THREE.LineDashedMaterial(\n");
        html.append("        {color:art.farbe, dashSize:1.4, gapSize:1.0, transparent:true, opacity:.9}));\n");
        html.append("      linie.computeLineDistances();\n");
        html.append("    } else {\n");
        html.append("      linie = new THREE.Line(g, new THREE.LineBasicMaterial(\n");
        html.append("        {color:art.farbe, transparent:true, opacity:.85}));\n");
        html.append("    }\n");
        html.append("    gruppe.add(linie);\n");
        html.append("  });\n\n");
        html.append("  szene.add(gruppe);\n\n");
        html.append("  var leg = document.getElementById(\"legende\");\n");
        html.append("  (SPEC.kantenarten || []).forEach(function(a){\n");
        html.append("    var s = document.createElement(\"span\");\n");
        html.append("    s.innerHTML = '<i class=\"strich\" style=\"border-top-color:' + a.farbe +\n");
        html.append("                  ';border-top-style:' + (a.stil === \"gestrichelt\" ? \"dashed\" : \"solid\") +\n");
        html.append("                  '\"></i>' + a.text;\n");
        html.append("    leg.appendChild(s);\n");
        html.append("  });\n\n");
        html.append("  // ------------------------------------------------------------- Auswahl ---\n");
        html.append("  var aktiv = -1;\n");
        html.append("  function waehle(i){\n");
        html.append("    if (aktiv >= 0){\n");
        html.append("      knoten[aktiv].mat.color.copy(knoten[aktiv].farbe);\n");
        html.append("      knoten[aktiv].mat.emissive.setHex(0x000000);\n");
        html.append("      knoten[aktiv].mesh.scale.set(1,1,1);\n");
        html.append("    }\n");
        html.append("    aktiv = ((i % knoten.length) + knoten.length) % knoten.length;\n");
        html.append("    var k = knoten[aktiv];\n");
        html.append("    k.mat.emissive.setHex(0x333333);\n");
        html.append("    k.mesh.scale.set(1.1, 1.5, 1.1);\n");
        html.append("    document.getElementById(\"k-name\").textContent = k.name;\n");
        html.append("    document.getElementById(\"k-sub\").textContent = k.untertitel || \"—\";\n");
        html.append("    document.getElementById(\"k-schicht\").textContent = k.schicht;\n");
        html.append("    document.getElementById(\"k-id\").textContent = k.id;\n");
        html.append("  }\n\n");
        html.append("  var strahl = new THREE.Raycaster(), zeiger = new THREE.Vector2();\n");
        html.append("  renderer.domElement.addEventListener(\"click\", function(e){\n");
        html.append("    if (gezogen) return;\n");
        html.append("    var r = renderer.domElement.getBoundingClientRect();\n");
        html.append("    zeiger.x = ((e.clientX - r.left) / r.width) * 2 - 1;\n");
        html.append("    zeiger.y = -((e.clientY - r.top) / r.height) * 2 + 1;\n");
        html.append("    strahl.setFromCamera(zeiger, kamera);\n");
        html.append("    var treffer = strahl.intersectObjects(klickbar, false);\n");
        html.append("    if (treffer.length) waehle(treffer[0].object.userData.index);\n");
        html.append("  });\n");
        html.append("  document.getElementById(\"btn-prev\").addEventListener(\"click\", function(){ waehle(aktiv - 1); });\n");
        html.append("  document.getElementById(\"btn-next\").addEventListener(\"click\", function(){ waehle(aktiv + 1); });\n\n");
        html.append("  // ------------------------------------------------------------- Kamera ----\n");
        html.append("  var azimut = Math.PI/4, elevation = 0.62, rotiert = true;\n");
        html.append("  function stelle(){\n");
        html.append("    var x = radius*Math.cos(elevation)*Math.sin(azimut);\n");
        html.append("    var y = radius*Math.sin(elevation);\n");
        html.append("    var z = radius*Math.cos(elevation)*Math.cos(azimut);\n");
        html.append("    kamera.position.set(x, y, z); kamera.lookAt(0, 0, 0);\n");
        html.append("  }\n");
        html.append("  var zieht = false, gezogen = false, lx = 0, ly = 0;\n");
        html.append("  renderer.domElement.addEventListener(\"pointerdown\", function(e){\n");
        html.append("    zieht = true; gezogen = false; lx = e.clientX; ly = e.clientY;\n");
        html.append("  });\n");
        html.append("  window.addEventListener(\"pointermove\", function(e){\n");
        html.append("    if (!zieht) return;\n");
        html.append("    if (Math.abs(e.clientX-lx) + Math.abs(e.clientY-ly) > 3){ gezogen = true; rotiert = false; }\n");
        html.append("    azimut -= (e.clientX - lx) * 0.006;\n");
        html.append("    elevation = Math.max(0.08, Math.min(1.45, elevation + (e.clientY - ly) * 0.005));\n");
        html.append("    lx = e.clientX; ly = e.clientY;\n");
        html.append("  });\n");
        html.append("  window.addEventListener(\"pointerup\", function(){ zieht = false; setTimeout(function(){ gezogen = false; }, 0); });\n\n");
        html.append("  function zoom(f){\n");
        html.append("    if (iso){ D = Math.max(11, Math.min(54, D * f)); groesse(); }\n");
        html.append("    else { radius = Math.max(32, Math.min(160, radius * f)); }\n");
        html.append("  }\n");
        html.append("  document.getElementById(\"btn-plus\").addEventListener(\"click\", function(){ zoom(0.85); });\n");
        html.append("  document.getElementById(\"btn-minus\").addEventListener(\"click\", function(){ zoom(1.18); });\n");
        html.append("  renderer.domElement.addEventListener(\"wheel\", function(e){\n");
        html.append("    e.preventDefault(); zoom(e.deltaY > 0 ? 1.08 : 0.93);\n");
        html.append("  }, {passive:false});\n");
        html.append("  document.getElementById(\"btn-reset\").addEventListener(\"click\", function(){\n");
        html.append("    azimut = Math.PI/4; elevation = 0.62; D = 26; radius = 82; rotiert = true;\n");
        html.append("    iso = true; kamera = kameraIso;\n");
        html.append("    document.getElementById(\"btn-iso\").setAttribute(\"aria-pressed\", \"true\");\n");
        html.append("    document.getElementById(\"btn-iso\").textContent = \"Iso\";\n");
        html.append("    waehle(0); groesse();\n");
        html.append("  });\n");
        html.append("  document.getElementById(\"btn-iso\").addEventListener(\"click\", function(){\n");
        html.append("    iso = !iso; kamera = iso ? kameraIso : kameraPersp;\n");
        html.append("    this.setAttribute(\"aria-pressed\", String(iso));\n");
        html.append("    this.textContent = iso ? \"Iso\" : \"Persp\";\n");
        html.append("    groesse();\n");
        html.append("  });\n\n");
        html.append("  function groesse(){\n");
        html.append("    var w = buehne.clientWidth, h = buehne.clientHeight;\n");
        html.append("    aspekt = w / h;\n");
        html.append("    kameraIso.left = -D*aspekt; kameraIso.right = D*aspekt;\n");
        html.append("    kameraIso.top = D; kameraIso.bottom = -D; kameraIso.updateProjectionMatrix();\n");
        html.append("    kameraPersp.aspect = aspekt; kameraPersp.updateProjectionMatrix();\n");
        html.append("    renderer.setSize(w, h, false);\n");
        html.append("  }\n");
        html.append("  window.addEventListener(\"resize\", groesse);\n\n");
        html.append("  groesse();\n");
        html.append("  waehle(0);\n");
        html.append("  (function schleife(){\n");
        html.append("    requestAnimationFrame(schleife);\n");
        html.append("    if (rotiert) azimut += 0.003;\n");
        html.append("    stelle();\n");
        html.append("    renderer.render(szene, kamera);\n");
        html.append("  })();\n");
        html.append("})();\n");
        html.append("</script>\n");
    }
}
