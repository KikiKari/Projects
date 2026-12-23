// abstraction-provenance: {"artifact_sha256": "1fe8254985a96a277d3d29b7237a3a09333433b134d553fa860d6f17a05d968d", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "c"}
// viewer.html — portiert nach c
// Quelle: html, Projects@Telegram-Monitor:public/viewer.html
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    FILE *fp;
    int indent;
} HtmlWriter;

static void hw_init(HtmlWriter *hw, FILE *fp) {
    hw->fp = fp;
    hw->indent = 0;
}

static void hw_indent(HtmlWriter *hw) {
    for (int i = 0; i < hw->indent; i++) fputs("  ", hw->fp);
}

static void hw_raw(HtmlWriter *hw, const char *s) {
    fputs(s, hw->fp);
}

static void hw_nl(HtmlWriter *hw) {
    fputc('\n', hw->fp);
}

static void hw_tag_open(HtmlWriter *hw, const char *name, const char *attrs) {
    hw_indent(hw);
    fprintf(hw->fp, "<%s", name);
    if (attrs && *attrs) fprintf(hw->fp, " %s", attrs);
    fputs(">", hw->fp);
    hw->indent++;
    hw_nl(hw);
}

static void hw_tag_close(HtmlWriter *hw, const char *name) {
    hw->indent--;
    hw_indent(hw);
    fprintf(hw->fp, "</%s>", name);
    hw_nl(hw);
}

static void hw_tag_self(HtmlWriter *hw, const char *name, const char *attrs) {
    hw_indent(hw);
    fprintf(hw->fp, "<%s", name);
    if (attrs && *attrs) fprintf(hw->fp, " %s", attrs);
    fputs(" />", hw->fp);
    hw_nl(hw);
}

static void hw_text(HtmlWriter *hw, const char *text) {
    hw_indent(hw);
    fputs(text, hw->fp);
    hw_nl(hw);
}

static void hw_doctype(HtmlWriter *hw) {
    fputs("<!DOCTYPE html>", hw->fp);
    hw_nl(hw);
}

static void write_head(HtmlWriter *hw) {
    hw_tag_open(hw, "head", NULL);
    hw_tag_self(hw, "meta", "charset=\"utf-8\"");
    hw_tag_self(hw, "meta", "name=\"viewport\" content=\"width=device-width, initial-scale=1\"");
    hw_tag_open(hw, "title", NULL);
    hw_text(hw, "TikTok Live Companion — Viewer");
    hw_tag_close(hw, "title");
    hw_tag_open(hw, "style", NULL);
    hw_text(hw, "  :root{");
    hw_text(hw, "    --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;");
    hw_text(hw, "    --tt:#fe2c55; --ok:#22c55e; --warn:#f59e0b;");
    hw_text(hw, "    color-scheme: dark;");
    hw_text(hw, "  }");
    hw_text(hw, "  @media (prefers-color-scheme: light){");
    hw_text(hw, "    :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }");
    hw_text(hw, "  }");
    hw_text(hw, "  *{box-sizing:border-box}");
    hw_text(hw, "  body{margin:0;background:var(--bg);color:var(--text);");
    hw_text(hw, "       font:15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}");
    hw_text(hw, "  .wrap{max-width:1180px;margin:0 auto;padding:16px}");
    hw_text(hw, "  header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:12px}");
    hw_text(hw, "  h1{font-size:17px;margin:0;font-weight:650}");
    hw_text(hw, "  .badge{display:inline-flex;align-items:center;gap:6px;font-size:11.5px;font-weight:700;");
    hw_text(hw, "         padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}");
    hw_text(hw, "  .badge.live{background:var(--tt);color:#fff}");
    hw_text(hw, "  .badge .dot{width:6px;height:6px;border-radius:50%;background:currentColor}");
    hw_text(hw, "  .badge.live .dot{animation:pulse 1.6s infinite}");
    hw_text(hw, "  @keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}");
    hw_text(hw, "  input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);");
    hw_text(hw, "                      background:var(--card);color:var(--text);padding:9px 12px}");
    hw_text(hw, "  input{min-width:220px}");
    hw_text(hw, "  button{cursor:pointer;font-weight:600}");
    hw_text(hw, "  button.primary{background:var(--tt);border-color:var(--tt);color:#fff}");
    hw_text(hw, "  .row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:10px}");
    hw_text(hw, "  .grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(280px,1fr);gap:14px}");
    hw_text(hw, "  @media (max-width:900px){ .grid{grid-template-columns:1fr} }");
    hw_text(hw, "  .card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}");
    hw_text(hw, "  .player{position:relative;width:100%;aspect-ratio:9/16;max-height:80vh;background:#000;");
    hw_text(hw, "          border-radius:12px;overflow:hidden;border:1px solid var(--line)}");
    hw_text(hw, "  .player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}");
    hw_text(hw, "  .ph{position:absolute;inset:0;display:flex;flex-direction:column;gap:10px;");
    hw_text(hw, "      align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:26px}");
    hw_text(hw, "  h2{font-size:11.5px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);");
    hw_text(hw, "     margin:0 0 8px;font-weight:650}");
    hw_text(hw, "  .meta{color:var(--muted);font-size:13px}");
    hw_text(hw, "  .strong{color:var(--text);font-weight:600}");
    hw_text(hw, "  .stream{display:flex;gap:10px;padding:6px 0;border-bottom:1px solid var(--line);font-size:13px}");
    hw_text(hw, "  .stream:last-child{border-bottom:0}");
    hw_text(hw, "  .stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}");
    hw_text(hw, "  .stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}");
    hw_text(hw, "  .stream.now{color:var(--tt);font-weight:650}");
    hw_text(hw, "  .hint{font-size:12.5px;color:var(--muted);line-height:1.45;margin-top:10px}");
    hw_text(hw, "  a{color:var(--tt)} a:hover{text-decoration:underline}");
    hw_text(hw, "  code{background:rgba(127,127,127,.15);padding:1px 5px;border-radius:4px;font-size:12.5px;");
    hw_text(hw, "       font-family:ui-monospace,SFMono-Regular,Menlo,monospace}");
    hw_tag_close(hw, "style");
    hw_tag_close(hw, "head");
}

static void write_header(HtmlWriter *hw) {
    hw_tag_open(hw, "header", NULL);
    hw_tag_open(hw, "h1", NULL);
    hw_text(hw, "TikTok Live Companion — Viewer");
    hw_tag_close(hw, "h1");
    hw_tag_open(hw, "span", "class=\"badge\" id=\"badge\"");
    hw_tag_open(hw, "span", "class=\"dot\"");
    hw_tag_close(hw, "span");
    hw_tag_open(hw, "span", "id=\"badgeText\"");
    hw_text(hw, "bereit");
    hw_tag_close(hw, "span");
    hw_tag_close(hw, "span");
    hw_tag_open(hw, "span", "class=\"meta\" id=\"checked\"");
    hw_tag_close(hw, "span");
    hw_tag_close(hw, "header");
}

static void write_row(HtmlWriter *hw) {
    hw_tag_open(hw, "div", "class=\"row\"");
    hw_tag_self(hw, "input", "id=\"user\" placeholder=\"@name eingeben — beliebiges öffentliches Konto\" autofocus");
    hw_tag_open(hw, "button", "class=\"primary\" id=\"go\"");
    hw_text(hw, "Anzeigen");
    hw_tag_close(hw, "button");
    hw_tag_open(hw, "button", "id=\"clear\"");
    hw_text(hw, "Leeren");
    hw_tag_close(hw, "button");
    hw_tag_open(hw, "select", "id=\"every\"");
    hw_tag_open(hw, "option", "value=\"0\" selected");
    hw_text(hw, "Status: nur manuell");
    hw_tag_close(hw, "option");
    hw_tag_open(hw, "option", "value=\"60\"");
    hw_text(hw, "Status alle 60 s");
    hw_tag_close(hw, "option");
    hw_tag_open(hw, "option", "value=\"120\"");
    hw_text(hw, "alle 2 min");
    hw_tag_close(hw, "option");
    hw_tag_open(hw, "option", "value=\"300\"");
    hw_text(hw, "alle 5 min");
    hw_tag_close(hw, "option");
    hw_tag_close(hw, "select");
    hw_tag_self(hw, "input", "id=\"api\" value=\"\" placeholder=\"Monitor-Adresse (nur lokal)\" style=\"min-width:250px\"");
    hw_tag_close(hw, "div");
}

static void write_player_section(HtmlWriter *hw) {
    hw_tag_open(hw, "div", NULL);
    hw_tag_open(hw, "div", "class=\"player\" id=\"player\"");
    hw_tag_open(hw, "div", "class=\"ph\" id=\"ph\"");
    hw_tag_open(hw, "div", "style=\"font-size:34px\"");
    hw_text(hw, "📺");
    hw_tag_close(hw, "div");
    hw_tag_open(hw, "div", "id=\"phText\"");
    hw_text(hw, "Namen eintragen und „Anzeigen“ drücken —");
    hw_tag_self(hw, "br", NULL);
    hw_text(hw, "der Player startet sofort.");
    hw_tag_close(hw, "div");
    hw_tag_close(hw, "div");
    hw_tag_close(hw, "div");
    hw_tag_open(hw, "p", "class=\"hint\"");
    hw_text(hw, "Eingebettet wird der offizielle TikTok-Live-Player ");
    hw_tag_open(hw, "code", "id=\"curUrl\"");
    hw_text(hw, "tiktok.com/embed/live/@name");
    hw_tag_close(hw, "code");
    hw_text(hw, " — <b>keine Anmeldung, keine Geschenk- oder Kauf-Oberfläche</b>. Ist das Konto offline, zeigt der");
    hw_text(hw, "Rahmen eine Fehlerseite von TikTok; das ist das Offline-Zeichen.");
    hw_tag_close(hw, "p");
    hw_tag_close(hw, "div");
}

static void write_sidebar(HtmlWriter *hw) {
    hw_tag_open(hw, "div", NULL);
    hw_tag_open(hw, "div", "class=\"card\"");
    hw_tag_open(hw, "h2", NULL);
    hw_text(hw, "Aufruf");
    hw_tag_close(hw, "h2");
    hw_tag_open(hw, "div", "class=\"meta\" id=\"links\"");
    hw_text(hw, "noch kein Konto gewählt");
    hw_tag_close(hw, "div");
    hw_tag_close(hw, "div");

    hw_tag_open(hw, "div", "class=\"card\" style=\"margin-top:12px\"");
    hw_tag_open(hw, "h2", NULL);
    hw_text(hw, "Status");
    hw_tag_close(hw, "h2");
    hw_tag_open(hw, "div", "class=\"meta\" id=\"status\"");
    hw_text(hw, "Läuft gerade / seit wann / letzte Sendungen kommen aus dem lokalen Monitor.");
    hw_text(hw, "Ohne ihn zeigt diese Seite nur den Player — eine lokale Datei darf im");
    hw_text(hw, "Browser keine fremden Server abfragen.");
    hw_tag_close(hw, "div");
    hw_tag_open(hw, "div", "class=\"hint\"");
    hw_text(hw, "Diese Seite läuft im Web und bettet nur den offiziellen Player ein — das funktioniert ohne alles. Status, Verlauf und Meldungen kommen aus dem lokalen Monitor; dafür die Datei ");
    hw_tag_open(hw, "code", NULL);
    hw_text(hw, "TikTok-Live-Viewer.html");
    hw_tag_close(hw, "code");
    hw_text(hw, " aus dem Projektordner nehmen. Ein Zugriff von dieser Web-Adresse auf deinen eigenen Rechner wird vom Browser in der Regel unterbunden.");
    hw_tag_close(hw, "div");
    hw_tag_close(hw, "div");

    hw_tag_open(hw, "div", "class=\"card\" style=\"margin-top:12px\"");
    hw_tag_open(hw, "h2", NULL);
    hw_text(hw, "Letzte Sendungen");
    hw_tag_close(hw, "h2");
    hw_tag_open(hw, "div", "class=\"meta\" id=\"streams\"");
    hw_text(hw, "—");
    hw_tag_close(hw, "div");
    hw_tag_close(hw, "div");
    hw_tag_close(hw, "div");
}

static void write_grid(HtmlWriter *hw) {
    hw_tag_open(hw, "div", "class=\"grid\"");
    write_player_section(hw);
    write_sidebar(hw);
    hw_tag_close(hw, "div");
}

static void write_script(HtmlWriter *hw) {
    hw_tag_open(hw, "script", NULL);
    hw_text(hw, "const $ = s => document.querySelector(s);");
    hw_text(hw, "const esc = s => String(s ?? '').replace(/[&<>\\\"]/g, c =>");
    hw_text(hw, "  ({'&':'&amp;','<':'&lt;','>':'&gt;','\\\"':'&quot;'}[c]));");
    hw_text(hw, "const num = n => n == null ? '?' : Number(n).toLocaleString('de-DE');");
    hw_text(hw, "const clean = s => String(s || '').trim()");
    hw_text(hw, "  .replace(/^https?:\\/\\/(www\\.)?tiktok\\.com\\/@?/i, '')");
    hw_text(hw, "  .replace(/\\/live.*$/i, '').replace(/^@/, '').trim();");
    hw_text(hw, "");
    hw_text(hw, "let timer = null;");
    hw_text(hw, "");
    hw_text(hw, "function embedUrl(user){");
    hw_text(hw, "  return 'https://www.tiktok.com/embed/live/@' + encodeURIComponent(user);");
    hw_text(hw, "}");
    hw_text(hw, "");
    hw_text(hw, "/* Player sofort einbetten — ohne jede Statusabfrage. */");
    hw_text(hw, "function mount(user){");
    hw_text(hw, "  const holder = $('#player');");
    hw_text(hw, "  holder.querySelectorAll('iframe').forEach(f => f.remove());");
    hw_text(hw, "  const f = document.createElement('iframe');");
    hw_text(hw, "  f.src = embedUrl(user);");
    hw_text(hw, "  f.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';");
    hw_text(hw, "  f.referrerPolicy = 'origin';");
    hw_text(hw, "  f.title = 'TikTok Live von @' + user;");
    hw_text(hw, "  holder.appendChild(f);");
    hw_text(hw, "  $('#ph').style.display = 'none';");
    hw_text(hw, "  $('#curUrl').textContent = 'tiktok.com/embed/live/@' + user;");
    hw_text(hw, "  $('#links').innerHTML =");
    hw_text(hw, "    '<div class=\"strong\">@' + esc(user) + '</div>' +");
    hw_text(hw, "    '<div style=\"margin-top:6px\">' +");
    hw_text(hw, "    '<a href=\"https://www.tiktok.com/@' + esc(user) + '/live\" target=\"_blank\" rel=\"noopener\">Live-Seite</a> · ' +");
    hw_text(hw, "    '<a href=\"https://www.tiktok.com/@' + esc(user) + '\" target=\"_blank\" rel=\"noopener\">Profil</a> · ' +");
    hw_text(hw, "    '<a href=\"' + esc(embedUrl(user)) + '\" target=\"_blank\" rel=\"noopener\">Player einzeln</a></div>';");
    hw_text(hw, "}");
    hw_text(hw, "");
    hw_text(hw, "function setBadge(live){");
    hw_text(hw, "  $('#badge').className = 'badge' + (live === true ? ' live' : '');");
    hw_text(hw, "  $('#badgeText').textContent = live === true ? 'LIVE'");
    hw_text(hw, "    : (live === false ? 'offline' : 'Status unbekannt');");
    hw_text(hw, "}");
    hw_text(hw, "");
    hw_text(hw, "/* Status nur, wenn ein Monitor eingetragen ist. */");
    hw_text(hw, "async function fetchStatus(user){");
    hw_text(hw, "  const base = $('#api').value.trim().replace(/\\/+$/, '');");
    hw_text(hw, "  if(!base){ setBadge(null); return; }");
    hw_text(hw, "  try{");
    hw_text(hw, "    const r = await fetch(base + '/api/tiktok/status?users=' + encodeURIComponent(user),");
    hw_text(hw, "                          { cache: 'no-store' });");
    hw_text(hw, "    if(!r.ok) throw new Error('HTTP ' + r.status);");
    hw_text(hw, "    const d = await r.json();");
    hw_text(hw, "    const st = (d.accounts || [])[0];");
    hw_text(hw, "    if(!st) throw new Error('keine Daten');");
    hw_text(hw, "    render(st);");
    hw_text(hw, "  }catch(e){");
    hw_text(hw, "    setBadge(null);");
    hw_text(hw, "    $('#status').innerHTML = '<span style=\"color:var(--warn)\">Monitor nicht erreichbar (' +");
    hw_text(hw, "      esc(e.message) + ').</span><br>Der Player oben läuft davon unabhängig weiter.';");
    hw_text(hw, "  }");
    hw_text(hw, "}");
    hw_text(hw, "");
    hw_text(hw, "function render(st){");
    hw_text(hw, "  setBadge(st.live);");
    hw_text(hw, "  $('#checked').textContent = st.checked_at");
    hw_text(hw, "    ? 'geprüft ' + new Date(st.checked_at).toLocaleTimeString('de-DE') : '';");
    hw_text(hw, "  $('#status').innerHTML =");
    hw_text(hw, "    (st.title ? '<div class=\"strong\">' + esc(st.title) + '</div>' : '') +");
    hw_text(hw, "    (st.started_at ? '<div>Beginn ' + esc(st.started_at.replace('T',' ')) +");
    hw_text(hw, "      (st.since ? ' · seit ca. ' + esc(st.since) : '') + '</div>' : '') +");
    hw_text(hw, "    (st.last_seen ? '<div>zuletzt gesehen ' + esc(st.last_seen) + '</div>' : '') +");
    hw_text(hw, "    (st.streams_total ? '<div>' + num(st.streams_total) + ' Sendungen · ' +");
    hw_text(hw, "      esc(st.airtime || '') + ' · ' + num(st.active_days) + ' aktive Tage</div>' : '');");
    hw_text(hw, "  $('#streams').innerHTML = (st.streams || []).length");
    hw_text(hw, "    ? st.streams.slice(0, 12).map(s =>");
    hw_text(hw, "        '<div class=\"stream' + (s.is_live ? ' now' : '') + '\">' +");
    hw_text(hw, "        '<span class=\"when\">' + esc(String(s.day).slice(5)) + ' ' + esc(s.time || '') + '</span>' +");
    hw_text(hw, "        '<span class=\"t\">' + esc(s.title || '(ohne Titel)') + '</span>' +");
    hw_text(hw, "        '<span class=\"when\">' + esc(s.duration || '') + '</span></div>').join('')");
    hw_text(hw, "    : 'keine Daten';");
    hw_text(hw, "}");
    hw_text(hw, "");
    hw_text(hw, "function start(){");
    hw_text(hw, "  const user = clean($('#user').value);");
    hw_text(hw, "  if(!user){ $('#user').focus(); return; }");
    hw_text(hw, "  $('#user').value = user;");
    hw_text(hw, "  try{");
    hw_text(hw, "    localStorage.setItem('ttv.user', user);");
    hw_text(hw, "    localStorage.setItem('ttv.api', $('#api').value.trim());");
    hw_text(hw, "  }catch(e){}");
    hw_text(hw, "  mount(user);");
    hw_text(hw, "  fetchStatus(user);");
    hw_text(hw, "  if(timer) clearInterval(timer);");
    hw_text(hw, "  const every = parseInt($('#every').value, 10);");
    hw_text(hw, "  if(every > 0) timer = setInterval(() => fetchStatus(user), every * 1000);");
    hw_text(hw, "}");
    hw_text(hw, "");
    hw_text(hw, "$('#go').onclick = start;");
    hw_text(hw, "$('#user').addEventListener('keydown', e => { if(e.key === 'Enter') start(); });");
    hw_text(hw, "$('#every').addEventListener('change', start);");
    hw_text(hw, "$('#clear').onclick = () => {");
    hw_text(hw, "  if(timer) clearInterval(timer);");
    hw_text(hw, "  document.querySelectorAll('#player iframe').forEach(f => f.remove());");
    hw_text(hw, "  $('#ph').style.display = '';");
    hw_text(hw, "  $('#user').value = '';");
    hw_text(hw, "  $('#links').textContent = 'noch kein Konto gewählt';");
    hw_text(hw, "  $('#streams').textContent = '—';");
    hw_text(hw, "  $('#curUrl').textContent = 'tiktok.com/embed/live/@name';");
    hw_text(hw, "  setBadge(null);");
    hw_text(hw, "  try{ localStorage.removeItem('ttv.user'); }catch(e){}");
    hw_text(hw, "  $('#user').focus();");
    hw_text(hw, "};");
    hw_text(hw, "");
    hw_text(hw, "/* Nichts fest eingebaut — nur das zuletzt selbst eingegebene Konto. */");
    hw_text(hw, "try{");
    hw_text(hw, "  const savedApi = localStorage.getItem('ttv.api');");
    hw_text(hw, "  if(savedApi) $('#api').value = savedApi;");
    hw_text(hw, "  const savedUser = localStorage.getItem('ttv.user');");
    hw_text(hw, "  if(savedUser){ $('#user').value = savedUser; start(); }");
    hw_text(hw, "}catch(e){}");
    hw_tag_close(hw, "script");
}

static void write_body(HtmlWriter *hw) {
    hw_tag_open(hw, "body", NULL);
    hw_tag_open(hw, "div", "class=\"wrap\"");
    write_header(hw);
    write_row(hw);
    write_grid(hw);
    hw_tag_close(hw, "div");
    write_script(hw);
    hw_tag_close(hw, "body");
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output-file>\n", argv[0]);
        return 1;
    }

    FILE *fp = fopen(argv[1], "w");
    if (!fp) {
        perror("fopen");
        return 1;
    }

    HtmlWriter hw;
    hw_init(&hw, fp);

    hw_doctype(&hw);
    hw_tag_open(&hw, "html", "lang=\"de\"");
    write_head(&hw);
    write_body(&hw);
    hw_tag_close(&hw, "html");

    fclose(fp);
    return 0;
}
