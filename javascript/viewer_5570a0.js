#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "e349ac844833d515cb2f684e87d8c9a730019381110dffa1a9511fd609fd043f", "source_sha256": "5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", "target_language": "javascript"}
// viewer.html — portiert nach javascript
// Quelle: html, Projects@Telegram-Monitor:public/viewer.html
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

// Node.js v20+ required for DOM-like APIs and fetch support

import { writeFileSync } from 'fs';
import { JSDOM } from 'jsdom';

// Create DOM environment similar to browser
const dom = new JSDOM('<!DOCTYPE html><html><head></head><body></body></html>');
global.document = dom.window.document;
global.window = dom.window;

// Helper functions matching original behavior
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"]/g, c =>
  ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const num = n => n == null ? '?' : Number(n).toLocaleString('de-DE');
const clean = s => String(s || '').trim()
  .replace(/^https?:\/\/(www\.)?tiktok\.com\/@?/i, '')
  .replace(/\/live.*$/i, '').replace(/^@/, '').trim();

// Build HTML structure programmatically
function buildHTML() {
  // Create basic structure
  document.head.innerHTML = '';
  document.body.innerHTML = '';
  
  // Set document metadata
  document.documentElement.lang = 'de';
  document.title = 'TikTok Live Companion — Viewer';
  
  // Add meta tags
  const metaCharset = document.createElement('meta');
  metaCharset.setAttribute('charset', 'utf-8');
  document.head.appendChild(metaCharset);
  
  const metaViewport = document.createElement('meta');
  metaViewport.name = 'viewport';
  metaViewport.content = 'width=device-width, initial-scale=1';
  document.head.appendChild(metaViewport);
  
  // Add CSS styles
  const style = document.createElement('style');
  style.textContent = `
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
`;
  document.head.appendChild(style);
  
  // Create body content
  const wrap = document.createElement('div');
  wrap.className = 'wrap';
  document.body.appendChild(wrap);
  
  // Header section
  const header = document.createElement('header');
  
  const h1 = document.createElement('h1');
  h1.textContent = 'TikTok Live Companion — Viewer';
  header.appendChild(h1);
  
  const badgeSpan = document.createElement('span');
  badgeSpan.className = 'badge';
  badgeSpan.id = 'badge';
  
  const dotSpan = document.createElement('span');
  dotSpan.className = 'dot';
  badgeSpan.appendChild(dotSpan);
  
  const badgeTextSpan = document.createElement('span');
  badgeTextSpan.id = 'badgeText';
  badgeTextSpan.textContent = 'bereit';
  badgeSpan.appendChild(badgeTextSpan);
  
  header.appendChild(badgeSpan);
  
  const checkedSpan = document.createElement('span');
  checkedSpan.className = 'meta';
  checkedSpan.id = 'checked';
  header.appendChild(checkedSpan);
  
  wrap.appendChild(header);
  
  // Input row
  const rowDiv = document.createElement('div');
  rowDiv.className = 'row';
  
  const userInput = document.createElement('input');
  userInput.id = 'user';
  userInput.placeholder = '@name eingeben — beliebiges öffentliches Konto';
  userInput.setAttribute('autofocus', '');
  rowDiv.appendChild(userInput);
  
  const goButton = document.createElement('button');
  goButton.className = 'primary';
  goButton.id = 'go';
  goButton.textContent = 'Anzeigen';
  rowDiv.appendChild(goButton);
  
  const clearButton = document.createElement('button');
  clearButton.id = 'clear';
  clearButton.textContent = 'Leeren';
  rowDiv.appendChild(clearButton);
  
  const everySelect = document.createElement('select');
  everySelect.id = 'every';
  
  const option0 = document.createElement('option');
  option0.value = '0';
  option0.selected = true;
  option0.textContent = 'Status: nur manuell';
  everySelect.appendChild(option0);
  
  const option60 = document.createElement('option');
  option60.value = '60';
  option60.textContent = 'Status alle 60 s';
  everySelect.appendChild(option60);
  
  const option120 = document.createElement('option');
  option120.value = '120';
  option120.textContent = 'alle 2 min';
  everySelect.appendChild(option120);
  
  const option300 = document.createElement('option');
  option300.value = '300';
  option300.textContent = 'alle 5 min';
  everySelect.appendChild(option300);
  
  rowDiv.appendChild(everySelect);
  
  const apiInput = document.createElement('input');
  apiInput.id = 'api';
  apiInput.value = '';
  apiInput.placeholder = 'Monitor-Adresse (nur lokal)';
  apiInput.style.minWidth = '250px';
  rowDiv.appendChild(apiInput);
  
  wrap.appendChild(rowDiv);
  
  // Grid layout
  const gridDiv = document.createElement('div');
  gridDiv.className = 'grid';
  
  // Left column (player)
  const leftCol = document.createElement('div');
  
  const playerDiv = document.createElement('div');
  playerDiv.className = 'player';
  playerDiv.id = 'player';
  
  const phDiv = document.createElement('div');
  phDiv.className = 'ph';
  phDiv.id = 'ph';
  
  const tvIcon = document.createElement('div');
  tvIcon.style.fontSize = '34px';
  tvIcon.textContent = '📺';
  phDiv.appendChild(tvIcon);
  
  const phTextDiv = document.createElement('div');
  phTextDiv.id = 'phText';
  phTextDiv.innerHTML = 'Namen eintragen und „Anzeigen“ drücken —<br>der Player startet sofort.';
  phDiv.appendChild(phTextDiv);
  
  playerDiv.appendChild(phDiv);
  leftCol.appendChild(playerDiv);
  
  const hintP = document.createElement('p');
  hintP.className = 'hint';
  hintP.innerHTML = 
    'Eingebettet wird der offizielle TikTok-Live-Player ' +
    '<code id="curUrl">tiktok.com/embed/live/@name</code> — <b>keine Anmeldung, ' +
    'keine Geschenk- oder Kauf-Oberfläche</b>. Ist das Konto offline, zeigt der ' +
    'Rahmen eine Fehlerseite von TikTok; das ist das Offline-Zeichen.';
  leftCol.appendChild(hintP);
  
  gridDiv.appendChild(leftCol);
  
  // Right column (cards)
  const rightCol = document.createElement('div');
  
  // Links card
  const linksCard = document.createElement('div');
  linksCard.className = 'card';
  
  const linksH2 = document.createElement('h2');
  linksH2.textContent = 'Aufruf';
  linksCard.appendChild(linksH2);
  
  const linksMeta = document.createElement('div');
  linksMeta.className = 'meta';
  linksMeta.id = 'links';
  linksMeta.textContent = 'noch kein Konto gewählt';
  linksCard.appendChild(linksMeta);
  
  rightCol.appendChild(linksCard);
  
  // Status card
  const statusCard = document.createElement('div');
  statusCard.className = 'card';
  statusCard.style.marginTop = '12px';
  
  const statusH2 = document.createElement('h2');
  statusH2.textContent = 'Status';
  statusCard.appendChild(statusH2);
  
  const statusMeta = document.createElement('div');
  statusMeta.className = 'meta';
  statusMeta.id = 'status';
  statusMeta.textContent = 'Läuft gerade / seit wann / letzte Sendungen kommen aus dem lokalen Monitor. ' +
    'Ohne ihn zeigt diese Seite nur den Player — eine lokale Datei darf im ' +
    'Browser keine fremden Server abfragen.';
  statusCard.appendChild(statusMeta);
  
  const statusHint = document.createElement('div');
  statusHint.className = 'hint';
  statusHint.innerHTML = 
    'Diese Seite läuft im Web und bettet nur den offiziellen Player ein — das funktioniert ohne alles. ' +
    'Status, Verlauf und Meldungen kommen aus dem lokalen Monitor; dafür die Datei ' +
    '<code>TikTok-Live-Viewer.html</code> aus dem Projektordner nehmen. Ein Zugriff von dieser Web-Adresse ' +
    'auf deinen eigenen Rechner wird vom Browser in der Regel unterbunden.';
  statusCard.appendChild(statusHint);
  
  rightCol.appendChild(statusCard);
  
  // Streams card
  const streamsCard = document.createElement('div');
  streamsCard.className = 'card';
  streamsCard.style.marginTop = '12px';
  
  const streamsH2 = document.createElement('h2');
  streamsH2.textContent = 'Letzte Sendungen';
  streamsCard.appendChild(streamsH2);
  
  const streamsMeta = document.createElement('div');
  streamsMeta.className = 'meta';
  streamsMeta.id = 'streams';
  streamsMeta.textContent = '—';
  streamsCard.appendChild(streamsMeta);
  
  rightCol.appendChild(streamsCard);
  
  gridDiv.appendChild(rightCol);
  
  wrap.appendChild(gridDiv);
  
  // Add script logic
  const script = document.createElement('script');
  script.textContent = `
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"]/g, c =>
  ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const num = n => n == null ? '?' : Number(n).toLocaleString('de-DE');
const clean = s => String(s || '').trim()
  .replace(/^https?:\\/\\/(www\\.)?tiktok\\.com\\/@@?/i, '')
  .replace(/\\/live.*$/i, '').replace(/^@@/, '').trim();

let timer = null;

function embedUrl(user){
  return 'https://www.tiktok.com/embed/live/@@' + encodeURIComponent(user);
}

/* Player sofort einbetten — ohne jede Statusabfrage. */
function mount(user){
  const holder = $('#player');
  holder.querySelectorAll('iframe').forEach(f => f.remove());
  const f = document.createElement('iframe');
  f.src = embedUrl(user);
  f.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
  f.referrerPolicy = 'origin';
  f.title = 'TikTok Live von @@' + user;
  holder.appendChild(f);
  $('#ph').style.display = 'none';
  $('#curUrl').textContent = 'tiktok.com/embed/live/@@' + user;
  $('#links').innerHTML =
    '<div class="strong">@@' + esc(user) + '</div>' +
    '<div style="margin-top:6px">' +
    '<a href="https://www.tiktok.com/@@' + esc(user) + '/live" target="_blank" rel="noopener">Live-Seite</a> · ' +
    '<a href="https://www.tiktok.com/@@' + esc(user) + '" target="_blank" rel="noopener">Profil</a> · ' +
    '<a href="' + esc(embedUrl(user)) + '" target="_blank" rel="noopener">Player einzeln</a></div>';
}

function setBadge(live){
  $('#badge').className = 'badge' + (live === true ? ' live' : '');
  $('#badgeText').textContent = live === true ? 'LIVE'
    : (live === false ? 'offline' : 'Status unbekannt');
}

/* Status nur, wenn ein Monitor eingetragen ist. */
async function fetchStatus(user){
  const base = $('#api').value.trim().replace(/\\/\\/+$/, '');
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
  $('#curUrl').textContent = 'tiktok.com/embed/live/@@name';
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
`;
  document.body.appendChild(script);
  
  return dom.serialize();
}

// Main execution
if (process.argv.length !== 3) {
  console.error('Usage: node viewer.js <output-file>');
  process.exit(1);
}

const outputFile = process.argv[2];
const htmlContent = buildHTML();

writeFileSync(outputFile, htmlContent, 'utf8');
console.log(`HTML file generated: ${outputFile}`);
