#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2f44f01b4407ea3b32abd1442e2e13d7b617cf5b86fd7bcbaa5bbcacd3dd3cd1", "source_sha256": "57e3e28b7c96948ea289f7d9401b6d0bf990d118129de570394784d35e23cf4c", "target_language": "ruby"}
# index.html — portiert nach ruby
# Quelle: html, Projects@tagesstatus-live-public:tagesstatus-live-public/index.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require "json"

class Raw
  attr_reader :value

  def initialize(value)
    @value = value
  end
end

class Element
  VOID_ELEMENTS = %w[area base br col embed hr img input link meta param source track wbr].freeze

  def initialize(name, attributes = {}, children = [])
    @name = name
    @attributes = attributes
    @children = children.flatten
  end

  def to_html
    attrs = @attributes.map do |key, value|
      next if value.nil?

      %( #{key}="#{escape(value.to_s)}")
    end.compact.join

    opening = "<#{@name}#{attrs}>"
    return opening if VOID_ELEMENTS.include?(@name)

    "#{opening}#{@children.map { |child| render(child) }.join}</#{@name}>"
  end

  private

  def render(child)
    case child
    when Element then child.to_html
    when Raw then child.value
    else escape(child.to_s)
    end
  end

  def escape(value)
    value.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub('"', "&quot;")
  end
end

def element(name, attributes = {}, *children)
  Element.new(name, attributes, children)
end

def raw(value)
  Raw.new(value)
end

metadata = {
  name: "Tagesstatus Live Public",
  schemaVersion: 1,
  description: "Öffentliche, umgebungs-unabhängige Status-Seite ohne eingebettete Keys. Fragt Tokens beim Öffnen ab (nur localStorage), zeigt ohne Key keine Daten. Holt Daten per direktem Browser-Abruf (GitHub, OpenRouter, OpenAI, Anthropic, Tailscale, ClawHub) — funktioniert voll nur gehostet/lokal außerhalb der Sandbox; CORS-geschützte Quellen brauchen ggf. einen Proxy.",
  mcpTools: [],
  mcpServerNames: []
}

css = <<~'CSS'
  :root { color-scheme: light; }
  * { box-sizing: border-box; }
  body { margin:0; font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; background:#f7f7f5; color:#1d1c1a; }
  .wrap { max-width:880px; margin:0 auto; padding:20px 16px 60px; }
  h1 { font-size:22px; margin:0 0 2px; }
  .sub { color:#6b6a66; font-size:13px; margin-bottom:16px; }
  .bar { display:flex; gap:10px; align-items:center; margin-bottom:16px; flex-wrap:wrap; }
  button { font-size:13px; font-weight:600; padding:7px 13px; border:1px solid #d9d8d3; border-radius:8px; background:#fff; cursor:pointer; }
  button:hover { background:#f2f1ec; }
  button.primary { background:#1d1c1a; color:#fff; border-color:#1d1c1a; }
  .note { background:#fffdf4; border:1px solid #f0e9c8; border-radius:10px; padding:12px 14px; font-size:13px; color:#4a4734; margin-bottom:16px; line-height:1.5; }
  .section { background:#fff; border:1px solid #e8e7e3; border-radius:12px; margin-bottom:14px; overflow:hidden; }
  .section > h2 { font-size:15px; margin:0; padding:13px 16px; border-bottom:1px solid #efeee9; display:flex; align-items:center; gap:9px; }
  .section > h2 .badge { margin-left:auto; font-size:12px; font-weight:600; background:#efeee9; color:#5a5852; padding:2px 9px; border-radius:20px; }
  .body { padding:8px 16px 14px; font-size:14px; }
  .muted { color:#8a8884; }
  .err { color:#c0392b; }
  .kv { display:flex; justify-content:space-between; padding:4px 0; border-bottom:1px solid #f4f3ee; }
  .kv:last-child { border:none; }
  .kv .k { color:#6b6a66; } .kv .v { font-weight:600; }
  a { color:#2b5cc4; text-decoration:none; } a:hover { text-decoration:underline; }
  /* settings modal */
  .modal { position:fixed; inset:0; background:rgba(0,0,0,.35); display:none; align-items:flex-start; justify-content:center; padding:40px 16px; overflow:auto; }
  .modal.open { display:flex; }
  .card { background:#fff; border-radius:14px; max-width:560px; width:100%; padding:20px; }
  .card h3 { margin:0 0 4px; font-size:17px; }
  .card p.hint { margin:0 0 16px; font-size:12px; color:#8a8884; }
  .field { margin-bottom:12px; }
  .field label { display:block; font-size:12px; font-weight:600; color:#5a5852; margin-bottom:3px; }
  .field input { width:100%; font-size:13px; padding:7px 9px; border:1px solid #d9d8d3; border-radius:7px; font-family:ui-monospace,Menlo,monospace; }
  .field .desc { font-size:11px; color:#a8a6a1; margin-top:2px; }
  .actions { display:flex; gap:10px; justify-content:flex-end; margin-top:8px; }
  .warn { background:#fdf3f3; border:1px solid #f3d9d9; color:#9a3b3b; border-radius:8px; padding:10px 12px; font-size:12px; margin-bottom:14px; }
CSS

javascript = <<~'JAVASCRIPT'
  const LS = "tsl_public_keys";
  const esc = s => (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
  function getKeys(){ try { return JSON.parse(localStorage.getItem(LS)||"{}"); } catch(e){ return {}; } }
  function setKeys(o){ localStorage.setItem(LS, JSON.stringify(o)); }

  // ---- Modal ----
  const modal = document.getElementById("modal");
  function openCfg(){
    const k = getKeys();
    f_ghrepo.value=k.ghrepo||""; f_ghtoken.value=k.ghtoken||""; f_or.value=k.or||"";
    f_oai.value=k.oai||""; f_anth.value=k.anth||""; f_ts.value=k.ts||""; f_tsnet.value=k.tsnet||""; f_clawhub.value=k.clawhub||"";
    modal.classList.add("open");
  }
  function closeCfg(){ modal.classList.remove("open"); }
  cfgBtn.onclick=openCfg; cancelBtn.onclick=closeCfg;
  saveBtn.onclick=()=>{ setKeys({ ghrepo:f_ghrepo.value.trim(), ghtoken:f_ghtoken.value.trim(), or:f_or.value.trim(), oai:f_oai.value.trim(), anth:f_anth.value.trim(), ts:f_ts.value.trim(), tsnet:f_tsnet.value.trim(), clawhub:f_clawhub.value.trim() }); closeCfg(); loadAll(); };
  clearBtn.onclick=()=>{ if(confirm("Alle hinterlegten Keys löschen?")){ localStorage.removeItem(LS); loadAll(); } };
  reloadBtn.onclick=()=>loadAll();

  // ---- Sections scaffold ----
  const SECTIONS = [
    {id:"github", title:"GitHub — PRs & Branches"},
    {id:"openrouter", title:"OpenRouter — Verbrauch & Guthaben"},
    {id:"openai", title:"OpenAI — Kosten (30 Tage)"},
    {id:"anthropic", title:"Claude / Anthropic — Kosten (30 Tage)"},
    {id:"tailscale", title:"Tailscale — Geräte"},
    {id:"clawhub", title:"ClawHub — meine Skills"},
    {id:"perplexity", title:"Perplexity — Hinweis"}
  ];
  function scaffold(){
    document.getElementById("sections").innerHTML = SECTIONS.map(s =>
      '<div class="section"><h2>'+esc(s.title)+'<span class="badge" id="b-'+s.id+'">–</span></h2>'+
      '<div class="body" id="c-'+s.id+'"><span class="muted">…</span></div></div>').join("");
  }
  function setB(id,v){ const e=document.getElementById("b-"+id); if(e) e.textContent=v; }
  function render(id,html){ const e=document.getElementById("c-"+id); if(e) e.innerHTML=html; }
  const noKey = id => { setB(id,"–"); render(id,'<span class="muted">Kein Token hinterlegt — keine Daten.</span>'); };

  async function fetchJson(url, headers){
    const r = await fetch(url, { headers: headers||{} });
    const txt = await r.text();
    let data=null; try { data = JSON.parse(txt); } catch(e){}
    if(!r.ok) throw new Error("HTTP "+r.status+(data&&data.error?(" · "+(data.error.message||data.error)) : ""));
    return data;
  }

  async function loadGitHub(){
    const k=getKeys(); const repo=k.ghrepo||"";
    if(!repo){ noKey("github"); return; }
    try {
      const h = k.ghtoken ? {Authorization:"Bearer "+k.ghtoken, Accept:"application/vnd.github+json"} : {Accept:"application/vnd.github+json"};
      const [prs, br] = await Promise.all([
        fetchJson("https://api.github.com/repos/"+repo+"/pulls?state=open&per_page=20", h),
        fetchJson("https://api.github.com/repos/"+repo+"/branches?per_page=100", h)
      ]);
      setB("github", (prs||[]).length);
      let html = (prs&&prs.length) ? prs.map(p=>'<div class="kv"><span class="k"><a href="'+esc(p.html_url)+'" target="_blank">#'+p.number+' '+esc(p.title)+'</a></span><span class="v">'+esc((p.user&&p.user.login)||"")+'</span></div>').join("") : '<span class="muted">Keine offenen PRs.</span>';
      if(br&&br.length) html+='<div class="kv"><span class="k">Branches</span><span class="v">'+br.length+'</span></div>';
      render("github", html);
    } catch(e){ setB("github","!"); render("github",'<span class="err">'+esc(e.message)+'</span>'); }
  }
  async function loadOpenRouter(){
    const k=getKeys(); if(!k.or){ noKey("openrouter"); return; }
    try {
      const d = await fetchJson("https://openrouter.ai/api/v1/key", {Authorization:"Bearer "+k.or});
      const x = (d&&d.data)||{};
      setB("openrouter","ok");
      render("openrouter",
        '<div class="kv"><span class="k">Verbraucht (gesamt)</span><span class="v">'+esc(x.usage)+'</span></div>'+
        '<div class="kv"><span class="k">Heute / Woche / Monat</span><span class="v">'+esc(x.usage_daily)+' / '+esc(x.usage_weekly)+' / '+esc(x.usage_monthly)+'</span></div>'+
        '<div class="kv"><span class="k">Limit / Rest</span><span class="v">'+esc(x.limit==null?"∞":x.limit)+' / '+esc(x.limit_remaining==null?"∞":x.limit_remaining)+'</span></div>');
    } catch(e){ setB("openrouter","!"); render("openrouter",'<span class="err">'+esc(e.message)+'</span>'); }
  }
  function iso30(){ const d=new Date(); d.setDate(d.getDate()-30); return d.toISOString().slice(0,10); }
  async function loadOpenAI(){
    const k=getKeys(); if(!k.oai){ noKey("openai"); return; }
    try {
      const start = Math.floor((Date.now()-30*864e5)/1000);
      const d = await fetchJson("https://api.openai.com/v1/organization/costs?start_time="+start+"&limit=30", {Authorization:"Bearer "+k.oai});
      let total=0; (d&&d.data||[]).forEach(b=>(b.results||[]).forEach(r=>{ total += (r.amount&&r.amount.value)||0; }));
      setB("openai","ok");
      render("openai",'<div class="kv"><span class="k">Kosten 30 Tage (USD)</span><span class="v">'+total.toFixed(2)+'</span></div>');
    } catch(e){ setB("openai","!"); render("openai",'<span class="err">'+esc(e.message)+' (oft CORS/Admin-Key nötig)</span>'); }
  }
  async function loadAnthropic(){
    const k=getKeys(); if(!k.anth){ noKey("anthropic"); return; }
    try {
      const d = await fetchJson("https://api.anthropic.com/v1/organizations/cost_report?starting_at="+iso30(), {"x-api-key":k.anth,"anthropic-version":"2023-06-01"});
      setB("anthropic","ok");
      render("anthropic",'<div class="kv"><span class="k">Cost-Report</span><span class="v">'+esc(JSON.stringify(d).slice(0,80))+'…</span></div>');
    } catch(e){ setB("anthropic","!"); render("anthropic",'<span class="err">'+esc(e.message)+' (Browser-CORS oft blockiert)</span>'); }
  }
  async function loadTailscale(){
    const k=getKeys(); if(!k.ts){ noKey("tailscale"); return; }
    try {
      const net = k.tsnet||"-";
      const d = await fetchJson("https://api.tailscale.com/api/v2/tailnet/"+encodeURIComponent(net)+"/devices", {Authorization:"Bearer "+k.ts});
      const dev = (d&&d.devices)||[];
      setB("tailscale", dev.length);
      render("tailscale", dev.length ? dev.map(x=>'<div class="kv"><span class="k">'+esc(x.hostname||x.name)+'</span><span class="v">'+(x.lastSeen?esc(x.lastSeen.slice(0,10)):"")+'</span></div>').join("") : '<span class="muted">Keine Geräte.</span>');
    } catch(e){ setB("tailscale","!"); render("tailscale",'<span class="err">'+esc(e.message)+' (Browser-CORS oft blockiert)</span>'); }
  }
  async function loadClawHub(){
    const k=getKeys(); const slugs=(k.clawhub||"").split(",").map(s=>s.trim()).filter(Boolean);
    if(!slugs.length){ noKey("clawhub"); return; }
    const rows=[]; let okc=0, total=0;
    for(const slug of slugs){
      try {
        const d = await fetchJson("https://clawhub.ai/api/v1/skills/"+encodeURIComponent(slug));
        const sk=(d&&d.skill)||{}; const ver=(d&&d.latestVersion&&d.latestVersion.version)||(sk.tags&&sk.tags.latest)||"?";
        const dl=(sk.stats&&(sk.stats.downloads!=null?sk.stats.downloads:sk.stats.downloadsAllTime));
        const verdict=(d&&d.moderation&&d.moderation.verdict)|| (d&&d.moderation&&d.moderation.isSuspicious?"suspicious":"clean");
        total+=(dl||0);
        rows.push('<div class="kv"><span class="k"><a href="https://clawhub.ai/'+esc(sk.ownerHandle||"")+'/'+esc(slug)+'" target="_blank">'+esc(sk.displayName||slug)+'</a> · v'+esc(ver)+'</span><span class="v">'+(dl!=null?dl+' DL':'')+' · '+esc(verdict)+'</span></div>');
        okc++;
      } catch(e){ rows.push('<div class="kv"><span class="k">'+esc(slug)+'</span><span class="v err">'+esc(e.message)+'</span></div>'); }
    }
    setB("clawhub", okc+"/"+slugs.length);
    render("clawhub", rows.join("") + (total?'<div class="kv"><span class="k">Downloads gesamt</span><span class="v">'+total+'</span></div>':''));
  }
  function loadPerplexity(){
    setB("perplexity","i");
    render("perplexity",'<span class="muted">Perplexity bietet keinen Verbrauchs-/Credits-Endpunkt. Credits nur im Dashboard sichtbar — daher hier keine Live-Daten.</span>');
  }

  function loadAll(){
    scaffold();
    const k=getKeys();
    document.getElementById("sub").textContent = Object.values(k).some(Boolean) ? "Eigenständige Version · "+(new Date()).toLocaleString("de-DE") : "Eigenständige Version · keine Keys hinterlegt — klicke „Keys eingeben".";
    loadGitHub(); loadOpenRouter(); loadOpenAI(); loadAnthropic(); loadTailscale(); loadClawHub(); loadPerplexity();
  }

  scaffold();
  if(!Object.values(getKeys()).some(Boolean)) openCfg();
  loadAll();
JAVASCRIPT

bar = element(
  "div", { class: "bar" },
  element("button", { class: "primary", id: "cfgBtn" }, "🔑 Keys eingeben / verwalten"),
  element("button", { id: "reloadBtn" }, "↻ Aktualisieren"),
  element("button", { id: "clearBtn" }, "Keys löschen")
)

note = element(
  "div", { class: "note" },
  "Diese Seite ist ",
  element("b", {}, "nicht"),
  " mit einer Umgebung verbunden und enthält ",
  element("b", {}, "keine"),
  " eingebetteten Keys. Beim ersten Öffnen fragt sie deine Tokens ab; sie werden nur lokal im Browser (localStorage) gespeichert. Ohne hinterlegten Key zeigt der jeweilige Abschnitt „keine Daten\". Daten werden direkt per Browser-Abruf bei den Anbietern geholt — das funktioniert nur außerhalb eingeschränkter Sandboxes (also als gehostete/lokale Datei)."
)

warning = element(
  "div", { class: "warn" },
  "Sicherheit: Keys liegen im Klartext im Browser dieses Geräts. Manche Anbieter (OpenAI, Anthropic, Tailscale) blockieren Browser-Abrufe per CORS bzw. raten von Client-seitigen Keys ab — dort kann statt Daten ein CORS-/401-Fehler erscheinen. Für solche Quellen ist ein kleiner Server-Proxy nötig."
)

field = lambda do |label, input_id, placeholder, description = nil, extra_inputs = []|
  children = [
    element("label", {}, label),
    element("input", { id: input_id, placeholder: placeholder })
  ]
  extra_inputs.each do |attributes|
    children << element("input", attributes)
  end
  children << element("div", { class: "desc" }, description) if description
  element("div", { class: "field" }, *children)
end

fields = [
  field.call("GitHub Repo (owner/repo)", "f_ghrepo", "KikiKari/OpenClaw", "Öffentliche Repos gehen ohne Token."),
  field.call("GitHub Token (optional, für privat/Codespaces)", "f_ghtoken", "github_pat_… oder ghp_…"),
  field.call("OpenRouter API Key", "f_or", "sk-or-v1-…", "Verbrauch & Restguthaben."),
  field.call("OpenAI Admin Key", "f_oai", "sk-admin-…", "Org-Kosten (CORS evtl. blockiert)."),
  field.call("Anthropic Admin Key", "f_anth", "sk-ant-admin…", "Claude Kosten/Nutzung (CORS evtl. blockiert)."),
  field.call(
    "Tailscale API Token + Tailnet",
    "f_ts",
    "tskey-api-…",
    "Geräte/Status (CORS evtl. blockiert).",
    [{ id: "f_tsnet", placeholder: "Tailnet, z.B. example.org oder -", style: "margin-top:6px" }]
  ),
  field.call(
    "ClawHub Skill-Slugs (kommagetrennt)",
    "f_clawhub",
    "cluster-gateway, mcp-tool-utils, json-utils",
    "Öffentliche ClawHub-API je Skill (kein Token nötig, CORS erlaubt) — Version, Downloads, Scan-Status."
  )
]

actions = element(
  "div", { class: "actions" },
  element("button", { id: "cancelBtn" }, "Abbrechen"),
  element("button", { class: "primary", id: "saveBtn" }, "Speichern & laden")
)

modal = element(
  "div", { class: "modal", id: "modal" },
  element(
    "div", { class: "card" },
    element("h3", {}, "Zugangsdaten"),
    element("p", { class: "hint" }, "Leer lassen = Quelle wird übersprungen. Speicherung nur lokal (localStorage)."),
    *fields,
    actions
  )
)

body = element(
  "body", {},
  element(
    "div", { class: "wrap" },
    element("h1", {}, "Tagesstatus Live — Public"),
    element("div", { class: "sub", id: "sub" }, "Eigenständige Version · keine Daten ohne hinterlegte Keys"),
    bar,
    note,
    warning,
    element("div", { id: "sections" })
  ),
  modal,
  element("script", {}, raw(javascript))
)

document = [
  "<!DOCTYPE html>",
  element(
    "script",
    { type: "application/json", id: "cowork-artifact-meta" },
    raw(JSON.pretty_generate(metadata))
  ),
  element(
    "html",
    { lang: "de" },
    element(
      "head", {},
      element("meta", { charset: "utf-8" }),
      element("meta", { name: "viewport", content: "width=device-width, initial-scale=1" }),
      element("title", {}, "Tagesstatus Live — Public"),
      element("style", {}, raw(css))
    ),
    body
  )
].map { |part| part.is_a?(String) ? part : part.to_html }.join("\n") + "\n"

output_path = ARGV.fetch(0) do
  abort "Verwendung: ruby #{File.basename($PROGRAM_NAME)} AUSGABEDATEI"
end

File.write(output_path, document, mode: "w", encoding: "UTF-8")
