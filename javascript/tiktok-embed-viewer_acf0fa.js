#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "6b16705ad390e56fe27965f9e3966c3483ec20663e98f2889c901a51da310819", "source_sha256": "acf0fac539f0a8aaf291ce2cdb6ca15cda4a6a1087f02b8e0c2854bd81fa82b3", "target_language": "javascript"}
// tiktok-embed-viewer.html — portiert nach javascript
// Quelle: html, Projects@Telegram-Monitor:plugin/tiktok-embed-viewer.html
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

function createHTMLDocument() {
  const doc = {
    doctype: '<!DOCTYPE html>',
    html: {
      lang: 'de',
      head: {
        meta: [
          { charset: 'utf-8' },
          { name: 'viewport', content: 'width=device-width, initial-scale=1' }
        ],
        title: 'TikTok Live — Embed-Viewer',
        style: `:root{
    --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
    --accent:#25f4ee; --accent2:#fe2c55; --ok:#22c55e; --off:#6b7280;
    color-scheme: dark;
  }
  @media (prefers-color-scheme: light){
    :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }
  }
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
  .wrap{max-width:1120px;margin:0 auto;padding:16px}
  header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:14px}
  h1{font-size:17px;margin:0;font-weight:650}
  .badge{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:700;
         padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}
  .badge.live{background:var(--accent2);color:#fff}
  .badge .dot{width:7px;height:7px;border-radius:50%;background:currentColor}
  .badge.live .dot{animation:pulse 1.6s infinite}
  @keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}
  input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);
                      background:var(--card);color:var(--text);padding:8px 11px}
  button{cursor:pointer;font-weight:600}
  button.primary{background:var(--accent2);border-color:var(--accent2);color:#fff}
  .row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:12px}
  .grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(260px,1fr);gap:14px}
  @media (max-width:860px){ .grid{grid-template-columns:1fr} }
  .card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}
  .player{position:relative;width:100%;aspect-ratio:9/16;max-height:78vh;background:#000;
          border-radius:12px;overflow:hidden;border:1px solid var(--line)}
  .player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}
  .placeholder{position:absolute;inset:0;display:flex;flex-direction:column;gap:8px;
               align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:24px}
  h2{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);
     margin:0 0 8px;font-weight:650}
  .meta{color:var(--muted);font-size:13px}
  .stream{display:flex;gap:10px;padding:7px 0;border-bottom:1px solid var(--line);font-size:13.5px}
  .stream:last-child{border-bottom:0}
  .stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}
  .stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .stream.now{color:var(--accent2);font-weight:600}
  .note{font-size:12.5px;color:var(--muted);margin-top:10px;line-height:1.45}
  a{color:var(--accent2)} a:hover{text-decoration:underline}
  .err{background:#3a1d22;border:1px solid #5c2a33;color:#ffb4c0;padding:9px 12px;
       border-radius:8px;font-size:13px;margin-bottom:10px}
  @media (prefers-color-scheme: light){ .err{background:#fdeceb;border-color:#f5c6c2;color:#b91c1c} }`
      },
      body: {
        div: [
          {
            class: 'wrap',
            children: [
              {
                tag: 'header',
                children: [
                  { tag: 'h1', text: 'TikTok Live — Embed-Viewer' },
                  {
                    tag: 'span',
                    class: 'badge',
                    id: 'badge',
                    children: [
                      { tag: 'span', class: 'dot' },
                      { tag: 'span', id: 'badgeText', text: 'unbekannt' }
                    ]
                  },
                  { tag: 'span', class: 'meta', id: 'checked' }
                ]
              },
              {
                tag: 'div',
                class: 'row',
                children: [
                  { tag: 'input', id: 'user', placeholder: '@name', style: 'min-width:180px' },
                  { tag: 'button', class: 'primary', id: 'go', text: 'Anzeigen' },
                  {
                    tag: 'select',
                    id: 'every',
                    children: [
                      { tag: 'option', value: '60', text: 'Status alle 60 s' },
                      { tag: 'option', value: '120', text: 'alle 2 min', selected: true },
                      { tag: 'option', value: '300', text: 'alle 5 min' },
                      { tag: 'option', value: '0', text: 'nur manuell' }
                    ]
                  },
                  {
                    tag: 'label',
                    class: 'meta',
                    children: [
                      { tag: 'input', type: 'checkbox', id: 'notify' },
                      { tag: 'span', text: ' bei Livegang benachrichtigen' }
                    ]
                  },
                  {
                    tag: 'label',
                    class: 'meta',
                    children: [
                      { tag: 'input', type: 'checkbox', id: 'autoplay', checked: true },
                      { tag: 'span', text: ' Player automatisch laden' }
                    ]
                  },
                  { tag: 'button', id: 'force', text: 'Player trotzdem laden' }
                ]
              },
              { tag: 'div', id: 'error' },
              {
                tag: 'div',
                class: 'grid',
                children: [
                  {
                    tag: 'div',
                    children: [
                      {
                        tag: 'div',
                        class: 'player',
                        id: 'player',
                        children: [
                          {
                            tag: 'div',
                            class: 'placeholder',
                            id: 'placeholder',
                            children: [
                              { tag: 'div', style: 'font-size:34px', text: '📺' },
                              { tag: 'div', id: 'phText', text: 'Konto eingeben und „Anzeigen“ drücken.' }
                            ]
                          }
                        ]
                      },
                      {
                        tag: 'p',
                        class: 'note',
                        children: [
                          { tag: 'span', text: 'Eingebettet wird der offizielle TikTok-Live-Player (' },
                          { tag: 'code', text: 'tiktok.com/embed/live/@name' },
                          { tag: 'span', text: '). Er ist auf reines Zuschauen ausgelegt: ' },
                          { tag: 'b', text: 'keine Anmeldung, keine Geschenk- oder Kauf-Oberfläche' },
                          { tag: 'span', text: '. Damit entfallen die kostenpflichtigen Aktionen, die im normalen Frontend erreichbar wären — brauchbar für Mitschauen ohne Konto und ohne Kaufrisiko.' }
                        ]
                      }
                    ]
                  },
                  {
                    tag: 'div',
                    children: [
                      {
                        tag: 'div',
                        class: 'card',
                        children: [
                          { tag: 'h2', text: 'Status' },
                          { tag: 'div', id: 'status', class: 'meta', text: '—' }
                        ]
                      },
                      {
                        tag: 'div',
                        class: 'card',
                        style: 'margin-top:12px',
                        children: [
                          { tag: 'h2', text: 'Letzte Sendungen' },
                          { tag: 'div', id: 'streams', class: 'meta', text: '—' }
                        ]
                      },
                      {
                        tag: 'div',
                        class: 'card',
                        style: 'margin-top:12px',
                        children: [
                          { tag: 'h2', text: 'Datenquelle' },
                          {
                            tag: 'div',
                            class: 'meta',
                            id: 'source',
                            children: [
                              { tag: 'span', text: 'Statusdaten über den lokalen Monitor (' },
                              { tag: 'code', text: '/api/tiktok/status' },
                              { tag: 'span', text: ') oder direkt von der öffentlichen Profilseite eines Aufzeichnungsdienstes. Kein Konto, keine Umgehung von Zugangskontrollen.' }
                            ]
                          }
                        ]
                      }
                    ]
                  }
                ]
              }
            ]
          }
        ]
      }
    }
  };

  return doc;
}

function generateHTML(doc) {
  let html = doc.doctype + '\n';
  html += '<html lang="' + doc.html.lang + '">\n';
  html += '<head>\n';
  doc.html.head.meta.forEach(meta => {
    if (meta.charset) {
      html += '  <meta charset="' + meta.charset + '">\n';
    } else {
      html += '  <meta name="' + meta.name + '" content="' + meta.content + '">\n';
    }
  });
  html += '  <title>' + doc.html.head.title + '</title>\n';
  html += '  <style>\n    ' + doc.html.head.style.split('\n').join('\n    ') + '\n  </style>\n';
  html += '</head>\n';
  html += '<body>\n';
  
  function buildElement(element, indent = '  ') {
    if (element.text && !element.children) {
      return indent + element.text + '\n';
    }
    
    let attrs = '';
    Object.keys(element).forEach(key => {
      if (key !== 'tag' && key !== 'children' && key !== 'text' && key !== 'class' && key !== 'id' && key !== 'style' && key !== 'placeholder' && key !== 'src' && key !== 'allow' && key !== 'referrerPolicy' && key !== 'title' && key !== 'type' && key !== 'value' && key !== 'selected' && key !== 'checked') {
        attrs += ' ' + key + '="' + element[key] + '"';
      }
    });
    
    if (element.class) attrs += ' class="' + element.class + '"';
    if (element.id) attrs += ' id="' + element.id + '"';
    if (element.style) attrs += ' style="' + element.style + '"';
    if (element.placeholder) attrs += ' placeholder="' + element.placeholder + '"';
    if (element.type) attrs += ' type="' + element.type + '"';
    if (element.value) attrs += ' value="' + element.value + '"';
    if (element.selected) attrs += ' selected';
    if (element.checked) attrs += ' checked';
    
    if (element.text && !element.children) {
      return indent + '<' + (element.tag || 'div') + attrs + '>' + element.text + '</' + (element.tag || 'div') + '>\n';
    }
    
    let result = indent + '<' + (element.tag || 'div') + attrs;
    if (!element.children && !element.text) {
      result += '>\n';
    } else {
      result += '>\n';
      if (element.text && !element.children) {
        result += indent + '  ' + element.text + '\n';
      }
      if (element.children) {
        element.children.forEach(child => {
          result += buildElement(child, indent + '  ');
        });
      }
      result += indent + '</' + (element.tag || 'div') + '>\n';
    }
    return result;
  }
  
  doc.html.body.div.forEach(div => {
    html += buildElement(div);
  });
  
  html += '  <script src="./tiktok-companion.js"></script>\n';
  html += '  <script>\n';
  html += '    // Standalone-Betrieb: Parameter aus der URL (?user=creator&api=http://127.0.0.1:8765)\n';
  html += '    const params = new URLSearchParams(location.search);\n';
  html += '    window.TTC = new TikTokCompanion({\n';
  html += '      apiBase: params.get(\'api\') || \'http://127.0.0.1:8765\',\n';
  html += '      onState: renderState,\n';
  html += '      onError: msg => {\n';
  html += '        const box = document.getElementById(\'error\');\n';
  html += '        if(!msg){ box.innerHTML = \'\'; return; }\n';
  html += '        const local = location.protocol === \'file:\';\n';
  html += '        box.innerHTML = \'<div class="err"><b>Status nicht abrufbar.</b><br>\' + esc(msg) +\n';
  html += '          \'<br><br>Der Browser lässt aus dieser Seite heraus keinen direkten Abruf \' +\n';
  html += '          \'fremder Server zu\' + (local ? \' (lokale Datei, Herkunft &quot;null&quot;)\' : \'\') + \'. Zwei Wege:\' +\n';
  html += '          \'<br>&#x2022; <b>Monitor starten</b> &#x2014; im Projektordner <code>python server.py</code>, \' +\n';
  html += '          \'dann hier neu laden. Er liefert den Status und erlaubt den Zugriff ausdr&#xFC;cklich.\' +\n';
  html += '          \'<br>&#x2022; <b>Als Erweiterung laden</b> &#x2014; mit <code>host_permissions</code> f&#xFC;r \' +\n';
  html += '          \'<code>streamrecorder.io</code>, siehe plugin/README.md.\' +\n';
  html += '          \'<br><br>Der Player unten funktioniert unabh&#xE4;ngig davon: &bdquo;Player trotzdem laden&rdquo;.</div>\';\n';
  html += '      }\n';
  html += '    });\n\n';
  html += '    const $ = s => document.querySelector(s);\n';
  html += '    const esc = s => String(s ?? \'\').replace(/[&<>"]/g, c =>\n';
  html += '      ({\'&\':\'&amp;\',\'<\':\'&lt;\',\'>\':\'&gt;\',\'"\':\'&quot;\'}[c]));\n\n';
  html += '    function renderState(st){\n';
  html += '      const live = st.live === true;\n';
  html += '      $(\'#badge\').className = \'badge\' + (live ? \' live\' : \'\');\n';
  html += '      $(\'#badgeText\').textContent = live ? \'LIVE\' : (st.live === false ? \'offline\' : \'unbekannt\');\n';
  html += '      $(\'#checked\').textContent = st.checked_at\n';
  html += '        ? \'gepr&#xFC;ft \' + new Date(st.checked_at).toLocaleTimeString(\'de-DE\') : \'\';\n\n';
  html += '      $(\'#status\').innerHTML =\n';
  html += '        (st.title ? \'<div style="color:var(--text);font-weight:600">\' + esc(st.title) + \'</div>\' : \'\') +\n';
  html += '        (st.started_at ? \'<div>Beginn \' + esc(st.started_at.replace(\'T\', \' \')) +\n';
  html += '          (st.since ? \' &#xB7; seit ca. \' + esc(st.since) : \'\') + \'</div>\' : \'\') +\n';
  html += '        (st.last_seen ? \'<div>zuletzt gesehen \' + esc(st.last_seen) + \'</div>\' : \'\') +\n';
  html += '        (st.streams_total ? \'<div>\' + st.streams_total + \' Sendungen &#xB7; \' +\n';
  html += '          esc(st.airtime || \'\') + \' Sendezeit &#xB7; \' + (st.active_days || \'?\') + \' aktive Tage</div>\' : \'\') +\n';
  html += '        \'<div style="margin-top:8px"><a href="\' + esc(st.profile_url || \'#\') +\n';
  html += '          \'" target="_blank" rel="noopener">Profil</a> &#xB7; <a href="\' +\n';
  html += '          esc(st.live_url || \'#\') + \'" target="_blank" rel="noopener">Live-Seite</a></div>\';\n\n';
  html += '      $(\'#streams\').innerHTML = (st.streams || []).length\n';
  html += '        ? st.streams.slice(0, 10).map(s =>\n';
  html += '            \'<div class="stream\' + (s.is_live ? \' now\' : \'\') + \'">\' +\n';
  html += '            \'<span class="when">\' + esc(s.day.slice(5)) + \' \' + esc(s.time || \'\') + \'</span>\' +\n';
  html += '            \'<span class="t">\' + esc(s.title || \'(ohne Titel)\') + \'</span>\' +\n';
  html += '            \'<span class="when">\' + esc(s.duration || \'\') + \'</span></div>\').join(\'\')\n';
  html += '        : \'keine Daten\';\n\n';
  html += '      const wantPlayer = live && $(\'#autoplay\').checked;\n';
  html += '      const holder = $(\'#player\');\n';
  html += '      if(wantPlayer && !holder.querySelector(\'iframe\')){\n';
  html += '        const f = document.createElement(\'iframe\');\n';
  html += '        f.src = st.embed_url;\n';
  html += '        f.allow = \'autoplay; encrypted-media; picture-in-picture\';\n';
  html += '        f.referrerPolicy = \'origin\';\n';
  html += '        f.title = \'TikTok Live von @\' + st.username;\n';
  html += '        holder.appendChild(f);\n';
  html += '        $(\'#placeholder\').style.display = \'none\';\n';
  html += '      } else if(!live){\n';
  html += '        holder.querySelectorAll(\'iframe\').forEach(f => f.remove());\n';
  html += '        $(\'#placeholder\').style.display = \'\';\n';
  html += '        $(\'#phText\').textContent = st.username\n';
  html += '          ? \'@\' + st.username + \' ist gerade offline.\'\n';
  html += '          : \'Konto eingeben und &bdquo;Anzeigen&rdquo; dr&#xFC;cken.\';\n';
  html += '      }\n';
  html += '    }\n\n';
  html += '    $(\'#go\').onclick = () => {\n';
  html += '      const u = $(\'#user\').value.trim().replace(/^@/, \'\');\n';
  html += '      if(!u) return;\n';
  html += '      document.querySelectorAll(\'#player iframe\').forEach(f => f.remove());\n';
  html += '      localStorage.setItem(\'ttc.user\', u);\n';
  html += '      window.TTC.watch(u, parseInt($(\'#every\').value, 10));\n';
  html += '    };\n';
  html += '    $(\'#user\').addEventListener(\'keydown\', e => { if(e.key === \'Enter\') $(\'#go\').click(); });\n';
  html += '    $(\'#force\').onclick = () => {\n';
  html += '      const u = $(\'#user\').value.trim().replace(/^@/, \'\');\n';
  html += '      if(!u) return;\n';
  html += '      const holder = $(\'#player\');\n';
  html += '      holder.querySelectorAll(\'iframe\').forEach(f => f.remove());\n';
  html += '      const f = document.createElement(\'iframe\');\n';
  html += '      f.src = TikTokCompanion.embedUrl(u);\n';
  html += '      f.allow = \'autoplay; encrypted-media; picture-in-picture\';\n';
  html += '      f.referrerPolicy = \'origin\';\n';
  html += '      f.title = \'TikTok Live von @\' + u;\n';
  html += '      holder.appendChild(f);\n';
  html += '      $(\'#placeholder\').style.display = \'none\';\n';
  html += '    };\n';
  html += '    $(\'#every\').addEventListener(\'change\', () => $(\'#go\').click());\n';
  html += '    $(\'#notify\').addEventListener(\'change\', async e => {\n';
  html += '      window.TTC.notifyOnLive = e.target.checked;\n';
  html += '      if(e.target.checked && \'Notification\' in window && Notification.permission === \'default\'){\n';
  html += '        await Notification.requestPermission();\n';
  html += '      }\n';
  html += '    });\n\n';
  html += '    const saved = params.get(\'user\') || localStorage.getItem(\'ttc.user\');\n';
  html += '    if(saved){ $(\'#user\').value = saved; $(\'#go\').click(); }\n';
  html += '  </script>\n';
  html += '</body>\n';
  html += '</html>';
  
  return html;
}

function main() {
  const outputFile = process.argv[2] || 'tiktok-embed-viewer.html';
  const doc = createHTMLDocument();
  const html = generateHTML(doc);
  
  fs.writeFileSync(outputFile, html, 'utf8');
  console.log(`HTML file generated: ${outputFile}`);
}

main();
