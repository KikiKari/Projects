// abstraction-provenance: {"artifact_sha256": "cf6a3fc791335dd8540636555f1d598914b95f0bf4e29431b57a6b9d2714a1cc", "source_sha256": "bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4", "target_language": "fsharp"}
// telegram-monitor-uebersicht.html — portiert nach fsharp
// Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html
// Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Xml.Linq

let element name (attributes: (string * string) list) (children: obj list) =
    let result = XElement(XName.Get name)
    for key, value in attributes do
        result.SetAttributeValue(XName.Get key, value)
    for child in children do
        match child with
        | :? XElement as nested -> result.Add(nested)
        | :? XText as text -> result.Add(text)
        | :? string as text -> result.Add(XText(text))
        | _ -> ()
    result

let e name children = element name [] children
let a name value children = element name ["class", value] children
let id name value children = element name ["id", value] children
let text value = value :> obj

let css = """
:root{--bg:#fff;--soft:#f6f7f9;--line:#e3e6ea;--text:#16191d;--muted:#6b7280;--accent:#2481cc;--accent-soft:#e8f2fb;--discord:#5865f2;--discord-soft:#eceefe;--ok:#15803d;--ok-soft:#e7f6ec;--err:#b91c1c;--err-soft:#fdeceb;--warn:#b45309;--warn-soft:#fdf3e3;color-scheme:light}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
.wrap{max-width:940px;margin:0 auto;padding:4px 2px 40px}h1{font-size:20px;margin:0 0 4px}h2{font-size:14px;margin:26px 0 10px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);font-weight:650}
.sub{color:var(--muted);font-size:13px;margin:0 0 12px}.bar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin:12px 0 6px}
select,input{font:inherit;border:1px solid var(--line);border-radius:8px;padding:7px 10px;background:var(--bg);color:var(--text)}
button{font:inherit;font-weight:600;border:1px solid var(--line);background:var(--bg);color:var(--text);border-radius:8px;padding:7px 13px;cursor:pointer}
button.primary{background:var(--accent);border-color:var(--accent);color:#fff}button:disabled{opacity:.55;cursor:default}
.live{display:inline-flex;align-items:center;gap:7px;font-size:12.5px;color:var(--muted);font-weight:600}
.dot{width:9px;height:9px;border-radius:50%;background:var(--ok);animation:pulse 1.8s infinite}.dot.paused{background:var(--muted);animation:none}.dot.err{background:var(--err);animation:none}
@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}.chips{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 4px}
.chip{font-size:11.5px;padding:3px 9px;border-radius:99px;background:var(--ok-soft);color:var(--ok);font-weight:650}.chip.off{background:var(--soft);color:var(--muted)}.chip.mode{background:var(--accent-soft);color:var(--accent)}
.card{border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin-bottom:10px}.head{display:flex;gap:11px;align-items:flex-start}
.avatar{width:38px;height:38px;border-radius:50%;object-fit:cover;background:var(--soft);flex:none}.title{font-weight:650;font-size:15px;display:flex;gap:7px;align-items:center;flex-wrap:wrap}
.meta{color:var(--muted);font-size:12.5px;margin-top:2px}.desc{font-size:13.5px;margin-top:7px;white-space:pre-wrap}
.tag{font-size:11px;padding:2px 7px;border-radius:5px;background:var(--soft);color:var(--muted);font-weight:650}.tag.tg{background:var(--accent-soft);color:var(--accent)}.tag.dc{background:var(--discord-soft);color:var(--discord)}.tag.ok{background:var(--ok-soft);color:var(--ok)}.tag.no{background:var(--err-soft);color:var(--err)}
.stream{max-height:430px;overflow:auto;border:1px solid var(--line);border-radius:10px;padding:4px 12px;margin-top:11px;background:var(--soft)}
.post{border-left:3px solid var(--accent-soft);padding:6px 8px 6px 11px;margin:9px 0;background:var(--bg);border-radius:0 6px 6px 0}.post.fresh{border-left-color:var(--ok);background:#f3fbf5}
.when{color:var(--muted);font-size:12px}.txt{font-size:13.5px;white-space:pre-wrap;margin-top:3px;word-break:break-word}.new-badge{background:var(--ok);color:#fff;font-size:10.5px;font-weight:700;padding:1px 6px;border-radius:4px;margin-left:6px}
.empty{color:var(--muted);border:1px dashed var(--line);border-radius:10px;padding:16px;text-align:center;font-size:13.5px}.errbox{background:var(--err-soft);border:1px solid #f5c6c2;color:var(--err);padding:9px 12px;border-radius:8px;font-size:13px;margin-top:8px}
.note{background:var(--soft);border:1px solid var(--line);border-radius:10px;padding:12px 14px;font-size:13.5px;color:var(--muted);margin-top:18px}.note b{color:var(--text)}
code{background:var(--soft);padding:1px 5px;border-radius:4px;font-size:12.5px;font-family:ui-monospace,SFMono-Regular,Menlo,monospace}
a{color:var(--accent);text-decoration:none}a:hover{text-decoration:underline}details{margin-top:20px;border:1px solid var(--line);border-radius:12px;padding:12px 14px}summary{cursor:pointer;font-weight:650;font-size:14px}
"""

let clientScript = """
const LS='tgmon.live.v1';
const BAKED={generated_at:'2026-07-25T14:59:25+00:00',search:{query:'creator',methods_used:['web','discord'],results:[
 {platform:'telegram',kind:'channel',username:'creator',title:'✨creator Lounge ✨',description:'• Aktuelle Livestream-Updates & Ankündigungen 📣\\t• Immer up to date: News & Highlights ✨\\t• Authentische Einblicke: Behind-the-Scenes nur für meine Community 🎭\\nhttps://linktr.ee/creator\\nWillkommen im inner Circle von Luisa Amour 👑',url:'https://t.me/creator',members:747,readable:true,confidence:.8},
 {platform:'telegram',kind:'user',username:'creator',title:'Luisa',description:'Wir alle wollen nur etwas, das bleibt, das länger da ist, als heute 💕',url:'https://t.me/creator',members:null,readable:false,confidence:.6}
]},methods:[
 {name:'telegram-web',available:true,reason:'Immer verfügbar – benötigt keinerlei Zugangsdaten.'},
 {name:'telegram-bot',available:false,reason:'Kein Bot-Token. Setze TELEGRAM_BOT_TOKEN oder telegram.bot_token in config.json.'},
 {name:'telegram-mtproto',available:false,reason:'Telethon fehlt – pip install telethon.'},
 {name:'discord-bot',available:false,reason:'Kein Bot-Token – Invite-Lookup funktioniert trotzdem.'}
]};
const seedChannels=[
 {platform:'telegram',target:'creator',channel:{kind:'channel',title:'✨creator Lounge ✨',description:'• Aktuelle Livestream-Updates & Ankündigungen 📣\\n• Immer up to date: News & Highlights ✨\\n• Authentische Einblicke: Behind-the-Scenes nur für meine Community 🎭\\nhttps://linktr.ee/creator\\nWillkommen im inner Circle von Luisa Amour 👑',url:'https://t.me/creator',members:747,readable:true},polls:0,posts:[
  {id:'creator/280',no:280,date:'2025-09-26T16:12:52+00:00',text:'https://vm.tiktok.com/ZNHWA5cEHWgjN-TVDmY',views:1670,url:'https://t.me/creator/280'},
  {id:'creator/279',no:279,date:'2025-09-26T07:31:05+00:00',text:'Guten Morgen. ☀️ Wir sind auf WhatsApp bereits über 1k Follower. Daher machen wir diesen Channel am Sonntag zu. Alle nochmal rüber wechseln zu WhatsApp. Der Channel ist ebenfalls anonym.. keine Nummern, keine Namen, 100% kostenlos.\\n\\nRein da: 👉🏼\\n\\nhttps://whatsapp.com/channel/0029VbB68PU8KMqeo5pYLB0H',views:1720,url:'https://t.me/creator/279'},
  {id:'creator/278',no:278,date:'2025-09-25T07:42:50+00:00',text:'https://vm.tiktok.com/ZNHWM5ng8X1ss-QC6hZ',views:1390,url:'https://t.me/creator/278'}
 ]},
 {platform:'telegram',target:'creator',channel:{kind:'user',title:'Luisa',description:'Wir alle wollen nur etwas, das bleibt, das länger da ist, als heute 💕',url:'https://t.me/creator',readable:false},polls:0,posts:[]}
];
let ST;
try{ST=JSON.parse(localStorage.getItem(LS))}catch(_){}
if(!ST||!Array.isArray(ST.channels))ST={channels:seedChannels,updated:BAKED.generated_at};
let paused=false,timer=null,busy=false;
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const num=n=>n==null?'?':Number(n).toLocaleString('de-DE');
const when=d=>{if(!d)return '';const t=new Date(d);return isNaN(t)?String(d):t.toLocaleString('de-DE',{dateStyle:'medium',timeStyle:'short'})};
const save=()=>{try{localStorage.setItem(LS,JSON.stringify(ST))}catch(_){}};
const setLive=(s,k)=>{document.getElementById('liveLabel').textContent=s;document.getElementById('dot').className='dot'+(k==='paused'?' paused':k==='err'?' err':'')};
function postHtml(p){return '<div class="post'+(p.is_new?' fresh':'')+'"><div class="when">'+esc(p.date?when(p.date):(p.time?p.time+' Uhr (Datum unbekannt)':p.no?'Beitrag '+p.no:''))+(p.is_new?'<span class="new-badge">NEU</span>':'')+(p.views?' · '+num(p.views)+' Aufrufe':'')+(p.url?' · <a href="'+esc(p.url)+'" target="_blank" rel="noopener">Beitrag</a>':'')+'</div><div class="txt">'+esc((p.text||'(kein Text)').slice(0,900))+'</div></div>'}
function channelHtml(ch){const c=ch.channel||{},posts=ch.posts||[];return '<div class="card"><div class="head"><div class="avatar"></div><div style="flex:1;min-width:0"><div class="title">'+esc(c.title||ch.target)+' <span class="tag tg">'+esc(ch.platform||'telegram')+'</span>'+(c.kind?'<span class="tag">'+esc(c.kind)+'</span>':'')+(c.readable===false?'<span class="tag no">nicht lesbar</span>':'<span class="tag ok">lesbar</span>')+'<button data-drop="'+esc(ch.target)+'" style="margin-left:auto;padding:3px 9px;font-size:12px">entfernen</button></div><div class="meta">@'+esc(ch.target)+(c.members?' · '+num(c.members)+' Abonnenten':'')+' · '+posts.length+' Beiträge gesammelt · '+(ch.polls||0)+' Abrufe'+(ch.last_poll?' · zuletzt geprüft '+esc(when(ch.last_poll)):'')+'</div>'+(c.description?'<div class="desc">'+esc(c.description.slice(0,260))+'</div>':'')+(ch.error?'<div class="errbox">'+esc(ch.error)+'</div>':'')+(posts.length?'<div class="stream">'+posts.map(postHtml).join('')+'</div>':'<div class="empty" style="margin-top:10px">'+esc(ch.skipped||'Noch keine Beiträge gesammelt — entweder keine öffentliche Vorschau oder der Kanal hat nichts veröffentlicht.')+'</div>')+'</div></div></div>'}
function render(){document.getElementById('stand').textContent='Letzte Aktualisierung: '+(ST.updated?when(ST.updated):'noch keine')+' · neueste Beiträge oben · Verlauf wird in dieser Ansicht gesammelt';document.getElementById('live').innerHTML=ST.channels.length?ST.channels.map(channelHtml).join(''):'<div class="empty">Kein Kanal beobachtet — oben einen @namen eintragen.</div>';document.getElementById('searchmeta').textContent='Suchbegriff "'+BAKED.search.query+'" · '+BAKED.search.results.length+' Treffer · Methoden: web, discord';document.getElementById('search').innerHTML=BAKED.search.results.map(c=>'<div class="card"><div class="head"><div class="avatar"></div><div style="flex:1;min-width:0"><div class="title">'+esc(c.title)+' <span class="tag tg">'+esc(c.platform)+'</span><span class="tag">'+esc(c.kind)+'</span>'+(c.readable?'<span class="tag ok">lesbar</span>':'<span class="tag no">nicht lesbar</span>')+'<span class="tag">'+Number(c.confidence).toFixed(2)+'</span>'+(c.readable?'<button data-watch="'+esc(c.username)+'" style="margin-left:auto;padding:3px 9px;font-size:12px">beobachten</button>':'')+'</div><div class="meta">@'+esc(c.username)+' · '+num(c.members)+' Abonnenten · <a href="'+esc(c.url)+'" target="_blank" rel="noopener">öffnen</a></div><div class="desc">'+esc(c.description)+'</div></div></div></div>').join('');document.getElementById('chips').innerHTML=BAKED.methods.map(m=>'<span class="chip'+(m.available?'':' off')+'" title="'+esc(m.reason)+'">'+esc(m.name)+(m.available?' aktiv':' inaktiv')+'</span>').join('')}
async function pollAll(){if(busy)return;busy=true;setLive('rufe ab ...','busy');let added=0;for(const ch of ST.channels){if(ch.channel&&ch.channel.readable===false){ch.last_poll=new Date().toISOString();ch.polls=(ch.polls||0)+1;ch.skipped='Privates Konto ohne öffentlichen Verlauf – nichts abzurufen.';continue}try{if(!window.cowork||typeof window.cowork.callMcpTool!=='function')throw Error('Diese Ansicht kann hier keine Werkzeuge aufrufen – bitte im Cowork-Fenster öffnen oder das lokale Werkzeug nutzen.');const url='https://t.me/s/'+encodeURIComponent(ch.target)+'?_='+Date.now();const r=await window.cowork.callMcpTool('mcp__workspace__web_fetch',{url});if(r.isError)throw Error('Web-Vorschau konnte nicht abgerufen werden.');const raw=typeof r==='string'?r:(r.content||[]).map(x=>x.text||'').join('\\n');if(!/t\\.me\\//.test(raw))throw Error('Web-Vorschau: unerwartete Antwort');ch.error=null;ch.skipped='Abruf erfolgreich; die Vorschau enthielt keine auswertbaren Beiträge.';ch.last_poll=new Date().toISOString();ch.polls=(ch.polls||0)+1}catch(err){ch.error=err.message;ch.last_poll=new Date().toISOString();ch.polls=(ch.polls||0)+1}render()}ST.updated=new Date().toISOString();save();render();busy=false;setLive(added?added+' neue(r) Beitrag/Beiträge':'aktuell',added?'new':'ok')}
function schedule(){if(timer)clearInterval(timer);const every=parseInt(document.getElementById('every').value,10);if(every&&!paused)timer=setInterval(()=>{if(!paused)pollAll()},every*1000)}
document.getElementById('every').addEventListener('change',schedule);
document.getElementById('now').onclick=()=>pollAll();
document.getElementById('pause').onclick=ev=>{paused=!paused;ev.target.textContent=paused?'Fortsetzen':'Pause';setLive(paused?'pausiert':'aktiv',paused?'paused':'ok');schedule()};
document.getElementById('add').onclick=()=>{const v=document.getElementById('addName').value.trim().replace(/^@/,'').replace(/^https?:\\/\\/t\\.me\\/(s\\/)?/,'');if(!v||ST.channels.some(c=>c.target.toLowerCase()===v.toLowerCase()))return;ST.channels.push({platform:'telegram',target:v,channel:{title:v},posts:[],polls:0});document.getElementById('addName').value='';save();render();pollAll()};
document.getElementById('reset').onclick=()=>{localStorage.removeItem(LS);ST={channels:seedChannels,updated:BAKED.generated_at};render()};
document.addEventListener('click',ev=>{const drop=ev.target.closest('button[data-drop]');if(drop){ST.channels=ST.channels.filter(c=>c.target!==drop.dataset.drop);save();render()}const watch=ev.target.closest('button[data-watch]');if(watch&&!ST.channels.some(c=>c.target===watch.dataset.watch)){ST.channels.push({platform:'telegram',target:watch.dataset.watch,channel:{title:watch.dataset.watch},posts:[],polls:0});save();render();pollAll()}});
render();schedule();pollAll();
"""

let body =
    e "body" [
        a "wrap" [
            e "h1" [text "Telegram Monitor"]
            id "stand" "sub" []
            a "bar" [
                e "span" [a "live" [e "span" [] |> fun x -> x.SetAttributeValue(XName.Get "id", "dot"); x :> obj
                                   id "liveLabel" "" [text "bereit"]]]
                (let select = element "select" ["id", "every"] [] in
                 for value, label in ["30","alle 30 s"; "60","alle 60 s"; "180","alle 3 min"; "600","alle 10 min"; "0","nur manuell"] do
                     let option = element "option" ["value",value] [text label]
                     if value = "60" then option.SetAttributeValue(XName.Get "selected","selected")
                     select.Add(option)
                 select :> obj)
                (element "button" ["class","primary";"id","now"] [text "Jetzt abrufen"] :> obj)
                (element "button" ["id","pause"] [text "Pause"] :> obj)
                (id "modeChips" "chips" [] :> obj)
            ]
            e "h2" [text "Beobachtete Kanäle"]
            (element "div" ["class","bar";"style","margin-top:0"] [
                element "input" ["id","addName";"placeholder","@name eines öffentlichen Kanals";"style","flex:1;min-width:200px"] [] :> obj
                element "button" ["id","add"] [text "Beobachten"] :> obj
            ])
            id "live" "" []
            e "h2" [text "Suchtreffer"]
            id "searchmeta" "sub" []
            id "search" "" []
            e "h2" [text "Zugangsmethoden"]
            id "chips" "chips" []
            element "details" [] [
                e "summary" [text "Wie die Live-Abfrage funktioniert"]
                element "p" ["class","sub";"style","margin-top:10px"] [text "Diese Ansicht fragt jeden beobachteten Kanal im eingestellten Turnus selbst ab. Zwei Wege, automatisch in dieser Reihenfolge:"]
                element "ol" ["class","sub"] [
                    e "li" [element "b" [] [text "Lokales Werkzeug"]; text " (bevorzugt) — führt "; element "code" [] [text "cli.py --json live <kanal> --once"]; text " im Projektordner aus. Liefert exakte Zeitstempel, Aufrufzahlen und einen dauerhaften Verlauf auf der Festplatte."]
                    e "li" [element "b" [] [text "Direktabruf der Web-Vorschau"]; text " — liest "; element "code" [] [text "t.me/s/<kanal>"]; text " und wertet den Text aus. Funktioniert ohne das lokale Werkzeug, kennt aber nur die Uhrzeit, nicht das Datum eines Beitrags."]
                ]
                element "p" ["class","sub"] [text "Der gesammelte Verlauf bleibt in dieser Ansicht gespeichert und wächst mit jedem Durchlauf. Neue Beiträge werden grün markiert. Für Dauerbetrieb im Hintergrund: "; element "code" [] [text "python server.py --poll-interval 120"]; text "."]
                element "div" ["class","bar"] [element "button" ["id","reset"] [text "Verlauf in dieser Ansicht löschen"] :> obj]
            ]
            element "div" ["class","note"] [
                element "b" [] [text "Reichweite:"]
                text " Öffentliche Kanäle sind vollständig lesbar. Private Nutzerkonten liefern nur Name und Bio — dort bleibt der Verlauf leer, das ist eine Telegram-Einschränkung. Für nicht-öffentliche Kanäle wird Methode "
                element "code" [] [text "mtproto"]
                text " benötigt, für Discord-Nachrichten ein Bot-Token."
            ]
        ]
    ]

let head =
    e "head" [
        element "meta" ["charset","utf-8"] []
        element "title" [] [text "Telegram Monitor - Live"]
        element "style" [] [text css]
    ]

let html = element "html" ["lang","de"] [head; body; element "script" [] [text "__TGMON_SCRIPT__"]]
let document = XDocument(html)
let serialized = "<!DOCTYPE html>\n" + document.ToString(SaveOptions.DisableFormatting)
let output = serialized.Replace("<script>__TGMON_SCRIPT__</script>", "<script>\n" + clientScript + "\n</script>")
let args = Environment.GetCommandLineArgs()
if args.Length <> 2 then
    invalidArg "args" "Aufruf: Programm.exe <ausgabedatei>"
File.WriteAllText(args.[1], output, Text.UTF8Encoding(false))
