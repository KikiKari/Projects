// abstraction-provenance: {"artifact_sha256": "7b8f523e695fedf35d467a670661057bc82d4d26d03ef8aba66fb367fa3d2f8c", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "fsharp"}
// viewer.html — portiert nach fsharp
// Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.Json
open System.Net.Http
open System.Threading.Tasks

type StreamInfo = {
    day: string
    time: string
    title: string
    duration: string
    is_live: bool
}

type AccountStatus = {
    user: string
    live: bool
    checked_at: string
    title: string
    started_at: string
    since: string
    last_seen: string
    streams_total: int
    airtime: string
    active_days: int
    streams: StreamInfo array
}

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

let htmlTemplate user apiBaseUrl statusContent streamsContent linksContent curUrlContent badgeClass badgeText checkedAtContent =
    $"""<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>TikTok Live Companion — Viewer</title>
<style>
{css}
</style>
</head>
<body>
<div class="wrap">
  <header>
    <h1>TikTok Live Companion — Viewer</h1>
    <span class="badge {badgeClass}" id="badge"><span class="dot"></span><span id="badgeText">{badgeText}</span></span>
    <span class="meta" id="checked">{checkedAtContent}</span>
  </header>

  <div class="row">
    <input id="user" placeholder="@name eingeben — beliebiges öffentliches Konto" value="{user}" autofocus>
    <button class="primary" id="go">Anzeigen</button>
    <button id="clear">Leeren</button>
    <select id="every">
      <option value="0" selected>Status: nur manuell</option>
      <option value="60">Status alle 60 s</option>
      <option value="120">alle 2 min</option>
      <option value="300">alle 5 min</option>
    </select>
    <input id="api" placeholder="Monitor, z. B. http://127.0.0.1:8765 (optional)" style="min-width:270px" value="{apiBaseUrl}">
  </div>

  <div class="grid">
    <div>
      <div class="player" id="player">
        <div class="ph" id="ph" style="display:none">
          <div style="font-size:34px">📺</div>
          <div id="phText">Namen eintragen und „Anzeigen“ drücken —<br>der Player startet sofort.</div>
        </div>
        <iframe src="https://www.tiktok.com/embed/live/@{user}" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" referrerpolicy="origin" title="TikTok Live von @{user}" style="position:absolute;inset:0;width:100%;height:100%;border:0"></iframe>
      </div>
      <p class="hint">
        Eingebettet wird der offizielle TikTok-Live-Player
        <code id="curUrl">{curUrlContent}</code> — <b>keine Anmeldung,
        keine Geschenk- oder Kauf-Oberfläche</b>. Ist das Konto offline, zeigt der
        Rahmen eine Fehlerseite von TikTok; das ist das Offline-Zeichen.
      </p>
    </div>

    <div>
      <div class="card">
        <h2>Aufruf</h2>
        <div class="meta" id="links">{linksContent}</div>
      </div>

      <div class="card" style="margin-top:12px">
        <h2>Status</h2>
        <div class="meta" id="status">{statusContent}</div>
        <div class="hint">
          Monitor starten: <code>python server.py --poll-interval 120</code> im
          Projektordner, dann oben <code>http://127.0.0.1:8765</code> eintragen
          und „Anzeigen“ drücken.
        </div>
      </div>

      <div class="card" style="margin-top:12px">
        <h2>Letzte Sendungen</h2>
        <div class="meta" id="streams">{streamsContent}</div>
      </div>
    </div>
  </div>
</div>
</body>
</html>"""

let escapeHtml (s: string) =
    s.Replace("&", "&amp;")
     .Replace("<", "&lt;")
     .Replace(">", "&gt;")
     .Replace("\"", "&quot;")

let formatNumber (n: int) =
    n.ToString("N0")

let cleanUser (s: string) =
    let s = s.Trim().ToLowerInvariant()
    let s = if s.StartsWith("@") then s.Substring(1) else s
    let s = if s.StartsWith("https://") || s.StartsWith("http://") then
                let parts = s.Split('/')
                let idx = Array.findIndex (fun x -> x.Contains("tiktok.com")) parts
                if idx < parts.Length - 1 then parts.[idx + 1] else ""
            else s
    s.Replace("/live", "").Trim()

let embedUrl user =
    $"https://www.tiktok.com/embed/live/@{Uri.EscapeDataString(user)}"

let generateLinks user =
    $"""<div class="strong">@{escapeHtml user}</div>
<div style="margin-top:6px">
<a href="https://www.tiktok.com/@{escapeHtml user}/live" target="_blank" rel="noopener">Live-Seite</a> · 
<a href="https://www.tiktok.com/@{escapeHtml user}" target="_blank" rel="noopener">Profil</a> · 
<a href="{escapeHtml(embedUrl user)}" target="_blank" rel="noopener">Player einzeln</a></div>"""

let generateStreams (streams: StreamInfo array) =
    if streams.Length = 0 then "keine Daten"
    else
        streams
        |> Array.take (min 12 streams.Length)
        |> Array.map (fun s ->
            let liveClass = if s.is_live then " now" else ""
            $"<div class=\"stream{liveClass}\"><span class=\"when\">{escapeHtml s.day.Substring(5)} {escapeHtml s.time}</span><span class=\"t\">{escapeHtml (if String.IsNullOrEmpty(s.title) then "(ohne Titel)" else s.title)}</span><span class=\"when\">{escapeHtml s.duration}</span></div>")
        |> String.concat ""

let generateStatus (status: AccountStatus) =
    let titlePart = if not(String.IsNullOrEmpty(status.title)) then $"<div class=\"strong\">{escapeHtml status.title}</div>" else ""
    let startedPart = if not(String.IsNullOrEmpty(status.started_at)) then 
                        let started = status.started_at.Replace("T", " ")
                        let sincePart = if not(String.IsNullOrEmpty(status.since)) then $" · seit ca. {escapeHtml status.since}" else ""
                        $"<div>Beginn {escapeHtml started}{sincePart}</div>"
                      else ""
    let seenPart = if not(String.IsNullOrEmpty(status.last_seen)) then $"<div>zuletzt gesehen {escapeHtml status.last_seen}</div>" else ""
    let statsPart = if status.streams_total > 0 then 
                      $"<div>{formatNumber status.streams_total} Sendungen · {escapeHtml status.airtime} · {formatNumber status.active_days} aktive Tage</div>"
                    else ""
    $"{titlePart}{startedPart}{seenPart}{statsPart}"

let getBadgeInfo (live: bool option) =
    match live with
    | Some true -> ("live", "LIVE")
    | Some false -> ("", "offline")
    | None -> ("", "Status unbekannt")

let getStatusContent (statusOpt: AccountStatus option) =
    match statusOpt with
    | Some status ->
        let badgeClass, badgeText = getBadgeInfo(Some status.live)
        let checkedAtContent = if not(String.IsNullOrEmpty(status.checked_at)) then 
                                  $"geprüft {DateTime.Parse(status.checked_at).ToShortTimeString()}"
                               else ""
        let statusContent = generateStatus status
        let streamsContent = generateStreams status.streams
        let linksContent = generateLinks status.user
        let curUrlContent = $"tiktok.com/embed/live/@{status.user}"
        
        htmlTemplate status.user "" statusContent streamsContent linksContent curUrlContent badgeClass badgeText checkedAtContent
    | None ->
        let badgeClass, badgeText = getBadgeInfo(None)
        htmlTemplate "" "" "Läuft gerade / seit wann / letzte Sendungen kommen aus dem lokalen Monitor. Ohne ihn zeigt diese Seite nur den Player — eine lokale Datei darf im Browser keine fremden Server abfragen." "—" "noch kein Konto gewählt" "tiktok.com/embed/live/@name" badgeClass badgeText ""

[<EntryPoint>]
let main argv =
    let outputFile = if argv.Length > 0 then argv.[0] else "viewer.html"
    let user = if argv.Length > 1 then argv.[1] else ""
    
    let htmlContent = 
        if String.IsNullOrEmpty(user) then
            getStatusContent(None)
        else
            // In a real implementation, you would fetch the actual status here
            // For now, we'll just generate the basic structure
            let badgeClass, badgeText = getBadgeInfo(None)
            let linksContent = generateLinks user
            let curUrlContent = $"tiktok.com/embed/live/@{user}"
            htmlTemplate user "" "Läuft gerade / seit wann / letzte Sendungen kommen aus dem lokalen Monitor. Ohne ihn zeigt diese Seite nur den Player — eine lokale Datei darf im Browser keine fremden Server abfragen." "—" linksContent curUrlContent badgeClass badgeText ""
    
    File.WriteAllText(outputFile, htmlContent)
    printfn $"HTML file generated: {outputFile}"
    0
