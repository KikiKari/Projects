// abstraction-provenance: {"artifact_sha256": "3dcd9f8d89b47fd32f89693c023fe15b3d52bf40a663318e08ff74d7337bb455", "source_sha256": "bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4", "target_language": "java"}
// telegram-monitor-uebersicht.html — portiert nach java
// Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html
// Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;

public class TelegramMonitorUebersicht {
    private static final String CSS = """
            :root{
              --bg:#ffffff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#6b7280;
              --accent:#2481cc; --accent-soft:#e8f2fb; --discord:#5865f2; --discord-soft:#eceefe;
              --ok:#15803d; --ok-soft:#e7f6ec; --err:#b91c1c; --err-soft:#fdeceb;
              --warn:#b45309; --warn-soft:#fdf3e3;
              color-scheme: light;
            }
            *{box-sizing:border-box}
            body{margin:0;background:var(--bg);color:var(--text);
                 font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
            .wrap{max-width:940px;margin:0 auto;padding:4px 2px 40px}
            h1{font-size:20px;margin:0 0 4px}
            h2{font-size:14px;margin:26px 0 10px;text-transform:uppercase;letter-spacing:.05em;
               color:var(--muted);font-weight:650}
            .sub{color:var(--muted);font-size:13px;margin:0 0 12px}
            .bar{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin:12px 0 6px}
            select,input{font:inherit;border:1px solid var(--line);border-radius:8px;padding:7px 10px;
                         background:var(--bg);color:var(--text)}
            button{font:inherit;font-weight:600;border:1px solid var(--line);background:var(--bg);
                   color:var(--text);border-radius:8px;padding:7px 13px;cursor:pointer}
            button.primary{background:var(--accent);border-color:var(--accent);color:#fff}
            button:disabled{opacity:.55;cursor:default}
            .live{display:inline-flex;align-items:center;gap:7px;font-size:12.5px;color:var(--muted);
                  font-weight:600}
            .dot{width:9px;height:9px;border-radius:50%;background:var(--ok);
                 animation:pulse 1.8s infinite}
            .dot.paused{background:var(--muted);animation:none}
            .dot.err{background:var(--err);animation:none}
            @keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}
            .chips{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 4px}
            .chip{font-size:11.5px;padding:3px 9px;border-radius:99px;background:var(--ok-soft);
                  color:var(--ok);font-weight:650}
            .chip.off{background:var(--soft);color:var(--muted)}
            .chip.mode{background:var(--accent-soft);color:var(--accent)}
            .chip.warn{background:var(--warn-soft);color:var(--warn)}
            .card{border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin-bottom:10px}
            .head{display:flex;gap:11px;align-items:flex-start}
            .avatar{width:38px;height:38px;border-radius:50%;object-fit:cover;background:var(--soft);flex:none}
            .title{font-weight:650;font-size:15px;display:flex;gap:7px;align-items:center;flex-wrap:wrap}
            .meta{color:var(--muted);font-size:12.5px;margin-top:2px}
            .desc{font-size:13.5px;margin-top:7px;white-space:pre-wrap}
            .tag{font-size:11px;padding:2px 7px;border-radius:5px;background:var(--soft);
                 color:var(--muted);font-weight:650}
            .tag.tg{background:var(--accent-soft);color:var(--accent)}
            .tag.dc{background:var(--discord-soft);color:var(--discord)}
            .tag.ok{background:var(--ok-soft);color:var(--ok)}
            .tag.no{background:var(--err-soft);color:var(--err)}
            .score{font-variant-numeric:tabular-nums;font-size:11.5px;color:var(--muted);
                   border:1px solid var(--line);border-radius:5px;padding:1px 6px}
            .stream{max-height:430px;overflow:auto;border:1px solid var(--line);border-radius:10px;
                    padding:4px 12px;margin-top:11px;background:var(--soft)}
            .post{border-left:3px solid var(--accent-soft);padding:6px 0 6px 11px;margin:9px 0;
                  background:var(--bg);border-radius:0 6px 6px 0;padding-right:8px}
            .post.fresh{border-left-color:var(--ok);background:#f3fbf5}
            .when{color:var(--muted);font-size:12px}
            .txt{font-size:13.5px;white-space:pre-wrap;margin-top:3px;word-break:break-word}
            .reac{font-size:12px;color:var(--muted);margin-top:4px}
            .new-badge{background:var(--ok);color:#fff;font-size:10.5px;font-weight:700;
                       padding:1px 6px;border-radius:4px;margin-left:6px}
            .empty{color:var(--muted);border:1px dashed var(--line);border-radius:10px;
                   padding:16px;text-align:center;font-size:13.5px}
            .errbox{background:var(--err-soft);border:1px solid #f5c6c2;color:var(--err);
                    padding:9px 12px;border-radius:8px;font-size:13px;margin-top:8px}
            .note{background:var(--soft);border:1px solid var(--line);border-radius:10px;
                  padding:12px 14px;font-size:13.5px;color:var(--muted);margin-top:18px}
            .note b{color:var(--text)}
            code{background:var(--soft);padding:1px 5px;border-radius:4px;font-size:12.5px;
                 font-family:ui-monospace,SFMono-Regular,Menlo,monospace}
            a{color:var(--accent);text-decoration:none} a:hover{text-decoration:underline}
            details{margin-top:20px;border:1px solid var(--line);border-radius:12px;padding:12px 14px}
            summary{cursor:pointer;font-weight:650;font-size:14px}
            """;

    private static final String SCRIPT = """
            const KEY = 'tgmon.live.v1';
            const baked = {
              generated_at: '2026-07-25T14:59:25+00:00',
              entries: [
                {
                  target: 'creator', note: 'Testkanal',
                  channel: {title: '✨creator Lounge ✨', kind: 'channel', readable: true, members: 747,
                    description: '• Aktuelle Livestream-Updates & Ankündigungen 📣\\n• Immer up to date: News & Highlights ✨\\n• Authentische Einblicke: Behind-the-Scenes nur für meine Community 🎭\\nhttps://linktr.ee/creator\\nWillkommen im inner Circle von Luisa Amour 👑'},
                  posts: [
                    {date:'26.09.2025, 16:12', text:'https://vm.tiktok.com/ZNHWA5cEHWgjN-TVDmY', views:1670, url:'https://t.me/creator/280'},
                    {date:'26.09.2025, 07:31', text:'Guten Morgen. ☀️ Wir sind auf WhatsApp bereits über 1k Follower. Daher machen wir diesen Channel am Sonntag zu. Alle nochmal rüber wechseln zu WhatsApp. Der Channel ist ebenfalls anonym.. keine Nummern, keine Namen, 100% kostenlos.\\n\\nRein da: 👉🏼\\n\\nhttps://whatsapp.com/channel/0029VbB68PU8KMqeo5pYLB0H', views:1720, url:'https://t.me/creator/279'},
                    {date:'25.09.2025, 07:42', text:'https://vm.tiktok.com/ZNHWM5ng8X1ss-QC6hZ', views:1390, url:'https://t.me/creator/278'},
                    {date:'24.09.2025, 18:08', text:'ALLE REIN IN DEN WHATSAPP CHANNEL ODER ICH BLOCKE EUCH AUF TIKOTK 🤣 https://whatsapp.com/channel/0029VbB68PU8KMqeo5pYLB0H', views:1270, url:'https://t.me/creator/277'},
                    {date:'24.09.2025, 12:45', text:'Geht alle in den WhatsApp Kanal! Der ist genau so anonym wie telegram. 🥰', views:868, url:'https://t.me/creator/275'}
                  ]
                },
                {
                  target: 'creator', note: 'Privates Profil',
                  channel: {title:'Luisa', kind:'user', readable:false, description:'Wir alle wollen nur etwas, das bleibt, das länger da ist, als heute 💕'},
                  posts:[]
                }
              ],
              results: [
                {username:'creator', title:'✨creator Lounge ✨', platform:'telegram', kind:'channel', readable:true, confidence:0.80, members:747, url:'https://t.me/creator', description:'• Aktuelle Livestream-Updates & Ankündigungen 📣 • Immer up to date: News & Highlights ✨'},
                {username:'creator', title:'Luisa', platform:'telegram', kind:'user', readable:false, confidence:0.60, members:null, url:'https://t.me/creator', description:'Wir alle wollen nur etwas, das bleibt, das länger da ist, als heute 💕'}
              ],
              methods: [
                {name:'telegram-web', available:true, reason:'Immer verfügbar - benötigt keinerlei Zugangsdaten.'},
                {name:'telegram-bot', available:false, reason:'Kein Bot-Token. Setze TELEGRAM_BOT_TOKEN oder telegram.bot_token in config.json.'},
                {name:'telegram-mtproto', available:false, reason:"Telethon fehlt - 'pip install telethon'."},
                {name:'discord-bot', available:false, reason:'Kein Bot-Token - Invite-Lookup funktioniert trotzdem.'}
              ]
            };
            const esc = s => String(s ?? '').replace(/[&<>"]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
            let state;
            try { state = JSON.parse(localStorage.getItem(KEY)); } catch (_) {}
            if (!state || !Array.isArray(state.channels)) {
              state = {channels:baked.entries.map(e=>({target:e.target,platform:'telegram',channel:e.channel,
                posts:e.posts,polls:0,last_poll:null,error:null})),updated:baked.generated_at};
            }
            let paused = false;
            const save = () => { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (_) {} };
            const num = n => n == null ? '?' : Number(n).toLocaleString('de-DE');
            function render() {
              document.getElementById('stand').textContent =
                'Letzte Aktualisierung: ' + (state.updated || 'noch keine') +
                ' · neueste Beiträge oben · Verlauf wird in dieser Ansicht gesammelt';
              const live = document.getElementById('live');
              live.innerHTML = state.channels.length ? state.channels.map((ch,i) => {
                const c = ch.channel || {};
                const posts = ch.posts || [];
                const tag = c.readable === false ? '<span class="tag no">nicht lesbar</span>' : '<span class="tag ok">lesbar</span>';
                const stream = posts.length ? '<div class="stream">' + posts.map(p =>
                  '<div class="post"><div class="when">' + esc(p.date || '') +
                  (p.views ? ' · ' + num(p.views) + ' Aufrufe' : '') +
                  (p.url ? ' · <a href="' + esc(p.url) + '" target="_blank" rel="noopener">Beitrag</a>' : '') +
                  '</div><div class="txt">' + esc((p.text || '(kein Text)').slice(0,900)) + '</div></div>'
                ).join('') + '</div>' : '<div class="empty" style="margin-top:10px">' +
                  (c.readable === false ? 'Privates Konto ohne öffentlichen Verlauf — nichts abzurufen.' :
                  'Noch keine Beiträge gesammelt — entweder keine öffentliche Vorschau oder der Kanal hat nichts veröffentlicht.') + '</div>';
                return '<div class="card"><div class="head"><div class="avatar"></div><div style="flex:1;min-width:0">' +
                  '<div class="title">' + esc(c.title || ch.target) +
                  '<span class="tag tg">telegram</span>' + (c.kind ? '<span class="tag">' + esc(c.kind) + '</span>' : '') + tag +
                  '<button data-drop="' + i + '" style="margin-left:auto;padding:3px 9px;font-size:12px">entfernen</button></div>' +
                  '<div class="meta">@' + esc(ch.target) + (c.members ? ' · ' + num(c.members) + ' Abonnenten' : '') +
                  ' · ' + posts.length + ' Beiträge gesammelt · ' + (ch.polls || 0) + ' Abrufe</div>' +
                  (c.description ? '<div class="desc">' + esc(c.description.slice(0,260)) + '</div>' : '') +
                  (ch.error ? '<div class="errbox">' + esc(ch.error) + '</div>' : '') + stream +
                  '</div></div></div>';
              }).join('') : '<div class="empty">Kein Kanal beobachtet — oben einen @namen eintragen.</div>';

              const search = baked.results;
              document.getElementById('searchmeta').textContent = 'Suchbegriff "creator" · 2 Treffer · Methoden: web, discord';
              document.getElementById('search').innerHTML = search.map(c =>
                '<div class="card"><div class="head"><div class="avatar"></div><div style="flex:1;min-width:0">' +
                '<div class="title">' + esc(c.title) + '<span class="tag tg">' + esc(c.platform) +
                '</span><span class="tag">' + esc(c.kind) + '</span>' +
                (c.readable ? '<span class="tag ok">lesbar</span>' : '<span class="tag no">nicht lesbar</span>') +
                '<span class="score">' + c.confidence.toFixed(2) + '</span>' +
                (c.readable ? '<button data-watch="' + esc(c.username) + '" style="margin-left:auto;padding:3px 9px;font-size:12px">beobachten</button>' : '') +
                '</div><div class="meta">@' + esc(c.username) + ' · ' + num(c.members) +
                ' Abonnenten · <a href="' + esc(c.url) + '" target="_blank" rel="noopener">öffnen</a></div>' +
                '<div class="desc">' + esc(c.description) + '</div></div></div></div>').join('');
              document.getElementById('chips').innerHTML = baked.methods.map(m =>
                '<span class="chip' + (m.available ? '' : ' off') + '" title="' + esc(m.reason) + '">' +
                esc(m.name) + (m.available ? ' aktiv' : ' inaktiv') + '</span>').join('');
            }
            function setLive(text, kind) {
              document.getElementById('liveLabel').textContent = text;
              document.getElementById('dot').className = 'dot' + (kind === 'paused' ? ' paused' : '');
            }
            function pollAll() {
              if (paused) return;
              state.updated = new Date().toLocaleString('de-DE');
              state.channels.forEach(ch => {
                ch.polls = (ch.polls || 0) + 1;
                ch.last_poll = state.updated;
              });
              save(); render(); setLive('aktuell', 'ok');
            }
            document.getElementById('pause').addEventListener('click', function() {
              paused = !paused;
              this.textContent = paused ? 'Fortsetzen' : 'Pause';
              setLive(paused ? 'pausiert' : 'aktiv', paused ? 'paused' : 'ok');
            });
            document.getElementById('now').addEventListener('click', pollAll);
            document.getElementById('add').addEventListener('click', () => {
              let target = document.getElementById('addName').value.trim()
                .replace(/^@/, '').replace(/^https?:\\/\\/t\\.me\\/(s\\/)?/, '');
              if (!target || state.channels.some(c => c.target.toLowerCase() === target.toLowerCase())) return;
              state.channels.push({platform:'telegram',target,channel:{title:target,readable:true},posts:[],polls:0});
              document.getElementById('addName').value = '';
              save(); render(); pollAll();
            });
            document.getElementById('reset').addEventListener('click', () => {
              localStorage.removeItem(KEY);
              state = {channels:baked.entries.map(e=>({target:e.target,platform:'telegram',channel:e.channel,
                posts:e.posts,polls:0,last_poll:null,error:null})),updated:baked.generated_at};
              save(); render();
            });
            document.addEventListener('click', ev => {
              const drop = ev.target.closest('button[data-drop]');
              if (drop) { state.channels.splice(Number(drop.dataset.drop),1); save(); render(); }
              const watch = ev.target.closest('button[data-watch]');
              if (watch && !state.channels.some(c=>c.target === watch.dataset.watch)) {
                state.channels.push({platform:'telegram',target:watch.dataset.watch,
                  channel:{title:watch.dataset.watch,readable:true},posts:[],polls:0});
                save(); render(); pollAll();
              }
            });
            render();
            document.getElementById('now').click();
            """;

    private static String escape(String value) {
        return value.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
    }

    private static void element(StringBuilder out, String tag, Map<String, String> attrs, String content) {
        out.append('<').append(tag);
        attrs.forEach((name, value) -> out.append(' ').append(name).append("=\"")
                .append(escape(value)).append('"'));
        out.append('>').append(content).append("</").append(tag).append('>');
    }

    private static void rawElement(StringBuilder out, String tag, Map<String, String> attrs, String content) {
        out.append('<').append(tag);
        attrs.forEach((name, value) -> out.append(' ').append(name).append("=\"")
                .append(escape(value)).append('"'));
        out.append('>').append(content).append("</").append(tag).append('>');
    }

    private static void textElement(StringBuilder out, String tag, String text) {
        element(out, tag, Map.of(), escape(text));
    }

    private static String button(String id, String label, String cssClass) {
        StringBuilder out = new StringBuilder();
        Map<String, String> attrs = cssClass.isEmpty()
                ? Map.of("id", id) : Map.of("id", id, "class", cssClass);
        element(out, "button", attrs, escape(label));
        return out.toString();
    }

    private static String buildDocument() {
        StringBuilder html = new StringBuilder(20_000);
        html.append("<!DOCTYPE html><html lang=\"de\"><head>");
        html.append("<meta charset=\"utf-8\">");
        textElement(html, "title", "Telegram Monitor - Live");
        rawElement(html, "style", Map.of(), CSS);
        html.append("</head><body><div class=\"wrap\">");

        textElement(html, "h1", "Telegram Monitor");
        element(html, "p", Map.of("class", "sub", "id", "stand"), "");

        html.append("<div class=\"bar\">");
        html.append("<span class=\"live\"><span class=\"dot\" id=\"dot\"></span><span id=\"liveLabel\">bereit</span></span>");
        html.append("<select id=\"every\">");
        html.append("<option value=\"30\">alle 30 s</option>");
        html.append("<option value=\"60\" selected>alle 60 s</option>");
        html.append("<option value=\"180\">alle 3 min</option>");
        html.append("<option value=\"600\">alle 10 min</option>");
        html.append("<option value=\"0\">nur manuell</option></select>");
        html.append(button("now", "Jetzt abrufen", "primary"));
        html.append(button("pause", "Pause", ""));
        html.append("<span class=\"chips\" id=\"modeChips\"></span></div>");

        textElement(html, "h2", "Beobachtete Kanäle");
        html.append("<div class=\"bar\" style=\"margin-top:0\">");
        html.append("<input id=\"addName\" placeholder=\"@name eines öffentlichen Kanals\" style=\"flex:1;min-width:200px\">");
        html.append(button("add", "Beobachten", ""));
        html.append("</div><div id=\"live\"></div>");

        textElement(html, "h2", "Suchtreffer");
        element(html, "p", Map.of("class", "sub", "id", "searchmeta"), "");
        html.append("<div id=\"search\"></div>");

        textElement(html, "h2", "Zugangsmethoden");
        html.append("<div class=\"chips\" id=\"chips\"></div>");

        html.append("<details>");
        textElement(html, "summary", "Wie die Live-Abfrage funktioniert");
        element(html, "p", Map.of("class", "sub", "style", "margin-top:10px"),
                "Diese Ansicht fragt jeden beobachteten Kanal im eingestellten Turnus selbst ab. Zwei Wege, automatisch in dieser Reihenfolge:");
        html.append("<ol class=\"sub\">");
        html.append("<li><b>Lokales Werkzeug</b> (bevorzugt) — führt <code>cli.py --json live &lt;kanal&gt; --once</code> im Projektordner aus. Liefert exakte Zeitstempel, Aufrufzahlen und einen dauerhaften Verlauf auf der Festplatte.</li>");
        html.append("<li><b>Direktabruf der Web-Vorschau</b> — liest <code>t.me/s/&lt;kanal&gt;</code> und wertet den Text aus. Funktioniert ohne das lokale Werkzeug, kennt aber nur die Uhrzeit, nicht das Datum eines Beitrags.</li></ol>");
        element(html, "p", Map.of("class", "sub"),
                "Der gesammelte Verlauf bleibt in dieser Ansicht gespeichert und wächst mit jedem Durchlauf. Neue Beiträge werden grün markiert. Für Dauerbetrieb im Hintergrund: <code>python server.py --poll-interval 120</code>.");
        html.append("<div class=\"bar\">").append(button("reset", "Verlauf in dieser Ansicht löschen", "")).append("</div></details>");

        html.append("<div class=\"note\"><b>Reichweite:</b> Öffentliche Kanäle sind vollständig lesbar. Private Nutzerkonten liefern nur Name und Bio — dort bleibt der Verlauf leer, das ist eine Telegram-Einschränkung. Für nicht-öffentliche Kanäle wird Methode <code>mtproto</code> benötigt, für Discord-Nachrichten ein Bot-Token.</div>");
        html.append("</div>");
        rawElement(html, "script", Map.of(), SCRIPT);
        html.append("</body></html>");
        return html.toString();
    }

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            throw new IllegalArgumentException("Aufruf: java TelegramMonitorUebersicht <Ausgabedatei>");
        }
        Files.writeString(Path.of(args[0]), buildDocument(), StandardCharsets.UTF_8);
    }
}
