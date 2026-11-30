// abstraction-provenance: {"artifact_sha256": "e164cb797e465ead70b93c0dec29e9d3130ef98d03f5a3fc9736a291a7c6df3e", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "fsharp"}
// viewer.html — portiert nach fsharp
// Quelle: html, Projects@Telegram-Monitor:public/viewer.html
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type HtmlElement = {
    Tag: string
    Attributes: Map<string, string>
    Children: HtmlNode list
}

and HtmlNode =
    | Element of HtmlElement
    | Text of string
    | Raw of string

type HtmlDocument = {
    Doctype: string
    Head: HtmlElement
    Body: HtmlElement
}

module Html =
    let attr key value = (key, value)
    
    let element tag attrs children = 
        Element { Tag = tag; Attributes = Map.ofList attrs; Children = children }
    
    let text s = Text s
    let raw s = Raw s
    
    let html head body = { Doctype = "<!DOCTYPE html>"; Head = head; Body = body }
    
    let private escapeHtml (s: string) =
        s.Replace("&", "&amp;")
         .Replace("<", "&lt;")
         .Replace(">", "&gt;")
         .Replace("\"", "&quot;")
         .Replace("'", "&#x27;")
    
    let rec private renderNode (node: HtmlNode) (sb: StringBuilder) =
        match node with
        | Text s -> sb.Append(escapeHtml s) |> ignore
        | Raw s -> sb.Append(s) |> ignore
        | Element e ->
            sb.Append("<").Append(e.Tag) |> ignore
            e.Attributes 
            |> Map.iter (fun k v -> 
                sb.Append(" ").Append(k).Append("=\"").Append(escapeHtml v).Append("\"") |> ignore)
            
            if e.Children.IsEmpty then
                sb.Append(">") |> ignore
            else
                sb.Append(">") |> ignore
                e.Children |> List.iter (renderNode >> ignore)
                sb.Append("</").Append(e.Tag).Append(">") |> ignore
    
    let render (doc: HtmlDocument) =
        let sb = StringBuilder()
        sb.AppendLine(doc.Doctype) |> ignore
        sb.Append("<html lang=\"de\">") |> ignore
        
        // Render head
        sb.Append("<head>") |> ignore
        doc.Head.Children |> List.iter (renderNode >> ignore)
        sb.Append("</head>") |> ignore
        
        // Render body
        sb.Append("<body>") |> ignore
        doc.Body.Children |> List.iter (renderNode >> ignore)
        sb.Append("</body>") |> ignore
        
        sb.Append("</html>") |> ignore
        sb.ToString()

[<EntryPoint>]
let main argv =
    let css = """
  :root{
    --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
    --tt:#fe2c55; --ok:#22c55e; --warn:#f59e0b;
    color-scheme: dark;
  }
  @media (prefers-color-scheme: light){
    :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }
  }
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
  .wrap{max-width:1180px;margin:0 auto;padding:16px}
  header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:12px}
  h1{font-size:17px;margin:0;font-weight:650}
  .badge{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;font-weight:700;
         padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}
  .badge.live{background:var(--tt);color:#fff}
  .badge .dot{width:6px;height:6px;border-radius:50%;background:currentColor}
  .badge.live .dot{animation:pulse 1.6s infinite}
  @keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}
  input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);
                      background:var(--card);color:var(--text);padding:9px 12px}
  input{min-width:220px}
  button{cursor:pointer;font-weight:600}
  button.primary{background:var(--tt);border-color:var(--tt);color:#fff}
  .row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:10px}
  .grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(280px,1fr);gap:14px}
  @media (max-width:900px){ .grid{grid-template-columns:1fr} }
  .card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}
  .player{position:relative;width:100%;aspect-ratio:9/16;max-height:80vh;background:#000;
          border-radius:12px;overflow:hidden;border:1px solid var(--line)}
  .player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}
  .ph{position:absolute;inset:0;display:flex;flex-direction:column;gap:10px;
      align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:26px}
  h2{font-size:11.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);
     margin:0 0 8px;font-weight:650}
  .meta{color:var(--muted);font-size:13px}
  .strong{color:var(--text);font-weight:600}
  .stream{display:flex;gap:10px;padding:6px 0;border-bottom:1px solid var(--line);font-size:13px}
  .stream:last-child{border-bottom:0}
  .stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}
  .stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .stream.now{color:var(--tt);font-weight:650}
  .hint{font-size:12.5px;color:var(--muted);line-height:1.45;margin-top:10px}
  a{color:var(--tt)} a:hover{text-decoration:underline}
  code{background:rgba(127,127,127,.15);padding:1px 5px;border-radius:4px;font-size:12.5px;
       font-family:ui-monospace,SFMono-Regular,Menlo,monospace}
"""
    
    let script = """
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"]/g, c =>
  ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const num = n => n == null ? '?' : Number(n).toLocaleString('de-DE');
const clean = s => String(s || '').trim()
  .replace(/^https?:\/\/(www\.)?tiktok\.com\/@?/i, '')
  .replace(/\/live.*$/i, '').replace(/^@/, '').trim();

let timer = null;

function embedUrl(user){
  return 'https://www.tiktok.com/embed/live/@' + encodeURIComponent(user);
}

/* Player sofort einbetten — ohne jede Statusabfrage. */
function mount(user){
  const holder = $('#player');
  holder.querySelectorAll('iframe').forEach(f => f.remove());
  const f = document.createElement('iframe');
  f.src = embedUrl(user);
  f.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
  f.referrerPolicy = 'origin';
  f.title = 'TikTok Live von @' + user;
  holder.appendChild(f);
  $('#ph').style.display = 'none';
  $('#curUrl').textContent = 'tiktok.com/embed/live/@' + user;
  $('#links').innerHTML =
    '<div class="strong">@' + esc(user) + '</div>' +
    '<div style="margin-top:6px">' +
    '<a href="https://www.tiktok.com/@' + esc(user) + '/live" target="_blank" rel="noopener">Live-Seite</a> · ' +
    '<a href="https://www.tiktok.com/@' + esc(user) + '" target="_blank" rel="noopener">Profil</a> · ' +
    '<a href="' + esc(embedUrl(user)) + '" target="_blank" rel="noopener">Player einzeln</a></div>';
}

function setBadge(live){
  $('#badge').className = 'badge' + (live === true ? ' live' : '');
  $('#badgeText').textContent = live === true ? 'LIVE'
    : (live === false ? 'offline' : 'Status unbekannt');
}

/* Status nur, wenn ein Monitor eingetragen ist. */
async function fetchStatus(user){
  const base = $('#api').value.trim().replace(/\/+$/, '');
  if(!base){ setBadge(null); return; }
  try{
    const r = await fetch(base + '/api/tiktok/status?users=' + encodeURIComponent(user),
                          { cache: 'no-store' });
    if(!r.ok) throw new Error('HTTP ' + r.status);
    const d = await r.json();
    const st = (d.accounts || [])[0];
    if(!st) throw new Error('keine Daten');
    render(st);
  }catch(e){
    setBadge(null);
    $('#status').innerHTML = '<span style="color:var(--warn)">Monitor nicht erreichbar (' +
      esc(e.message) + ').</span><br>Der Player oben läuft davon unabhängig weiter.';
  }
}

function render(st){
  setBadge(st.live);
  $('#checked').textContent = st.checked_at
    ? 'geprüft ' + new Date(st.checked_at).toLocaleTimeString('de-DE') : '';
  $('#status').innerHTML =
    (st.title ? '<div class="strong">' + esc(st.title) + '</div>' : '') +
    (st.started_at ? '<div>Beginn ' + esc(st.started_at.replace('T',' ')) +
      (st.since ? ' · seit ca. ' + esc(st.since) : '') + '</div>' : '') +
    (st.last_seen ? '<div>zuletzt gesehen ' + esc(st.last_seen) + '</div>' : '') +
    (st.streams_total ? '<div>' + num(st.streams_total) + ' Sendungen · ' +
      esc(st.airtime || '') + ' · ' + num(st.active_days) + ' aktive Tage</div>' : '');
  $('#streams').innerHTML = (st.streams || []).length
    ? st.streams.slice(0, 12).map(s =>
        '<div class="stream' + (s.is_live ? ' now' : '') + '">' +
        '<span class="when">' + esc(String(s.day).slice(5)) + ' ' + esc(s.time || '') + '</span>' +
        '<span class="t">' + esc(s.title || '(ohne Titel)') + '</span>' +
        '<span class="when">' + esc(s.duration || '') + '</span></div>').join('')
    : 'keine Daten';
}

function start(){
  const user = clean($('#user').value);
  if(!user){ $('#user').focus(); return; }
  $('#user').value = user;
  try{
    localStorage.setItem('ttv.user', user);
    localStorage.setItem('ttv.api', $('#api').value.trim());
  }catch(e){}
  mount(user);
  fetchStatus(user);
  if(timer) clearInterval(timer);
  const every = parseInt($('#every').value, 10);
  if(every > 0) timer = setInterval(() => fetchStatus(user), every * 1000);
}

$('#go').onclick = start;
$('#user').addEventListener('keydown', e => { if(e.key === 'Enter') start(); });
$('#every').addEventListener('change', start);
$('#clear').onclick = () => {
  if(timer) clearInterval(timer);
  document.querySelectorAll('#player iframe').forEach(f => f.remove());
  $('#ph').style.display = '';
  $('#user').value = '';
  $('#links').textContent = 'noch kein Konto gewählt';
  $('#streams').textContent = '—';
  $('#curUrl').textContent = 'tiktok.com/embed/live/@name';
  setBadge(null);
  try{ localStorage.removeItem('ttv.user'); }catch(e){}
  $('#user').focus();
};

/* Nichts fest eingebaut — nur das zuletzt selbst eingegebene Konto. */
try{
  const savedApi = localStorage.getItem('ttv.api');
  if(savedApi) $('#api').value = savedApi;
  const savedUser = localStorage.getItem('ttv.user');
  if(savedUser){ $('#user').value = savedUser; start(); }
}catch(e){}
"""

    let head = Html.element "head" [] [
        Html.element "meta" [Html.attr "charset" "utf-8"] []
        Html.element "meta" [Html.attr "name" "viewport"; Html.attr "content" "width=device-width, initial-scale=1"] []
        Html.element "title" [] [Html.text "TikTok Live Companion — Viewer"]
        Html.element "style" [] [Html.raw css]
    ]
    
    let body = Html.element "body" [] [
        Html.element "div" [Html.attr "class" "wrap"] [
            Html.element "header" [] [
                Html.element "h1" [] [Html.text "TikTok Live Companion — Viewer"]
                Html.element "span" [Html.attr "class" "badge"; Html.attr "id" "badge"] [
                    Html.element "span" [Html.attr "class" "dot"] []
                    Html.element "span" [Html.attr "id" "badgeText"] [Html.text "bereit"]
                ]
                Html.element "span" [Html.attr "class" "meta"; Html.attr "id" "checked"] []
            ]
            
            Html.element "div" [Html.attr "class" "row"] [
                Html.element "input" [Html.attr "id" "user"; Html.attr "placeholder" "@name eingeben — beliebiges öffentliches Konto"; Html.attr "autofocus" ""] []
                Html.element "button" [Html.attr "class" "primary"; Html.attr "id" "go"] [Html.text "Anzeigen"]
                Html.element "button" [Html.attr "id" "clear"] [Html.text "Leeren"]
                Html.element "select" [Html.attr "id" "every"] [
                    Html.element "option" [Html.attr "value" "0"; Html.attr "selected" ""] [Html.text "Status: nur manuell"]
                    Html.element "option" [Html.attr "value" "60"] [Html.text "Status alle 60 s"]
                    Html.element "option" [Html.attr "value" "120"] [Html.text "alle 2 min"]
                    Html.element "option" [Html.attr "value" "300"] [Html.text "alle 5 min"]
                ]
                Html.element "input" [Html.attr "id" "api"; Html.attr "value" ""; Html.attr "placeholder" "Monitor-Adresse (nur lokal)"; Html.attr "style" "min-width:250px"] []
            ]
            
            Html.element "div" [Html.attr "class" "grid"] [
                Html.element "div" [] [
                    Html.element "div" [Html.attr "class" "player"; Html.attr "id" "player"] [
                        Html.element "div" [Html.attr "class" "ph"; Html.attr "id" "ph"] [
                            Html.element "div" [Html.attr "style" "font-size:34px"] [Html.text "📺"]
                            Html.element "div" [Html.attr "id" "phText"] [Html.text "Namen eintragen und „Anzeigen“ drücken —\nder Player startet sofort."]
                        ]
                    ]
                    Html.element "p" [Html.attr "class" "hint"] [
                        Html.text "Eingebettet wird der offizielle TikTok-Live-Player "
                        Html.element "code" [Html.attr "id" "curUrl"] [Html.text "tiktok.com/embed/live/@name"]
                        Html.text " — "
                        Html.element "b" [] [Html.text "keine Anmeldung, keine Geschenk- oder Kauf-Oberfläche"]
                        Html.text ". Ist das Konto offline, zeigt der Rahmen eine Fehlerseite von TikTok; das ist das Offline-Zeichen."
                    ]
                ]
                
                Html.element "div" [] [
                    Html.element "div" [Html.attr "class" "card"] [
                        Html.element "h2" [] [Html.text "Aufruf"]
                        Html.element "div" [Html.attr "class" "meta"; Html.attr "id" "links"] [Html.text "noch kein Konto gewählt"]
                    ]
                    
                    Html.element "div" [Html.attr "class" "card"; Html.attr "style" "margin-top:12px"] [
                        Html.element "h2" [] [Html.text "Status"]
                        Html.element "div" [Html.attr "class" "meta"; Html.attr "id" "status"] [
                            Html.text "Läuft gerade / seit wann / letzte Sendungen kommen aus dem lokalen Monitor. Ohne ihn zeigt diese Seite nur den Player — eine lokale Datei darf im Browser keine fremden Server abfragen."
                        ]
                        Html.element "div" [Html.attr "class" "hint"] [
                            Html.text "Diese Seite läuft im Web und bettet nur den offiziellen Player ein — das funktioniert ohne alles. Status, Verlauf und Meldungen kommen aus dem lokalen Monitor; dafür die Datei "
                            Html.element "code" [] [Html.text "TikTok-Live-Viewer.html"]
                            Html.text " aus dem Projektordner nehmen. Ein Zugriff von dieser Web-Adresse auf deinen eigenen Rechner wird vom Browser in der Regel unterbunden."
                        ]
                    ]
                    
                    Html.element "div" [Html.attr "class" "card"; Html.attr "style" "margin-top:12px"] [
                        Html.element "h2" [] [Html.text "Letzte Sendungen"]
                        Html.element "div" [Html.attr "class" "meta"; Html.attr "id" "streams"] [Html.text "—"]
                    ]
                ]
            ]
        ]
        
        Html.element "script" [] [Html.raw script]
    ]
    
    let document = Html.html head body
    let htmlContent = Html.render document
    
    let outputPath = 
        if argv.Length > 0 then argv.[0] 
        else "viewer.html"
    
    File.WriteAllText(outputPath, htmlContent, Text.Encoding.UTF8)
    printfn "HTML file generated: %s" outputPath
    0
