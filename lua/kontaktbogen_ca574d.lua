#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "57c551b945a3dcda11629821acbbb1c77404b3356a8c55fa9e8af44c8157a3eb", "source_sha256": "ca574d779b67b58a38559123215e116d8c6e2ef4c122350bb69958e8a6423187", "target_language": "lua"}
-- kontaktbogen.html — portiert nach lua
-- Quelle: html, Onboarding@main:development/contactsheets/v1/kontaktbogen.html
-- Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

local output_path = arg[1]
if not output_path then
  io.stderr:write("Verwendung: lua kontaktbogen.lua AUSGABEDATEI\n")
  os.exit(1)
end

local function escape(value)
  return tostring(value)
    :gsub("&", "&amp;")
    :gsub("<", "&lt;")
    :gsub(">", "&gt;")
    :gsub('"', "&quot;")
    :gsub("'", "&#39;")
end

local styles = [=[
  :root{--bg:#FAF8F4;--ink:#1B1A17;--muted:#6E6A61;--line:#E5E1D8;--accent:#A8542F;--accent-2:#2E7D7B;--surface:#fff}
  *{box-sizing:border-box}
  body{margin:0;font-family:'Hanken Grotesk',system-ui,sans-serif;background:var(--bg);color:var(--ink);line-height:1.5}
  header{padding:2.5rem 2rem 1rem;border-bottom:1px solid var(--line);background:var(--surface);position:sticky;top:0;z-index:10}
  header h1{margin:0 0 .5rem;font-family:'Newsreader',Georgia,serif;font-weight:400;font-size:2.25rem}
  header p{margin:.25rem 0;color:var(--muted);max-width:80ch}
  .legend{display:flex;gap:1rem;flex-wrap:wrap;margin-top:.75rem;font-size:.8125rem}
  .pill{padding:.15rem .6rem;border-radius:999px;border:1px solid var(--line);background:#fff}
  .pill.pflicht{border-color:var(--accent);color:var(--accent);font-weight:600}
  .pill.auswahl{border-color:var(--accent-2);color:var(--accent-2);font-weight:600}
  main{padding:2rem;max-width:1400px;margin:0 auto}
  section{margin:2.5rem 0}
  section h2{font-family:'Newsreader',serif;font-weight:400;font-size:1.5rem;margin:0 0 .25rem;display:flex;align-items:center;gap:.75rem}
  section .sub{color:var(--muted);font-size:.875rem;margin:0 0 1.25rem}
  .grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:1rem}
  .card{background:var(--surface);border:1px solid var(--line);border-radius:10px;overflow:hidden;display:flex;flex-direction:column}
  .card .imgwrap{aspect-ratio:1;background:#f1eee7;display:flex;align-items:center;justify-content:center;overflow:hidden}
  .card img{width:100%;height:100%;object-fit:contain;background:#fff}
  .card .meta{padding:.6rem .75rem .75rem;font-size:.78125rem}
  .card .name{font-family:'JetBrains Mono',monospace;font-size:.6875rem;color:var(--muted);word-break:break-all;line-height:1.3;margin-bottom:.35rem}
  .card .dims{color:var(--muted);font-size:.6875rem;margin-bottom:.35rem}
  .card .prompt{color:var(--ink);font-size:.75rem;line-height:1.35;font-style:italic;border-top:1px solid var(--line);padding-top:.4rem;margin-top:.35rem;max-height:5.5em;overflow:hidden}
  .tag{display:inline-block;padding:.1rem .45rem;border-radius:999px;font-size:.6875rem;background:#F1EEE7;color:var(--muted);margin-right:.25rem}
  .tag.p{background:#F1E5DD;color:var(--accent)}
  .tag.a{background:#DEEDEC;color:var(--accent-2)}
]=]

local sections = {
  {
    id = "cat-seerose",
    title = "Seerosen (Pixabay/Unsplash)",
    status = "AUSWAHL nötig",
    status_class = "a",
    count = "5 Bilder",
    sub = "Kandidaten für 3D-Textur / Alpha",
    items = {
      {thumb="thumb_water_lily_01_pixabay_1510707_original.webp", name="water_lily_01_pixabay_1510707_original.jpg", dims="5184×3456 px · 1253 KB", source="examples"},
      {thumb="thumb_candidate-10-pixabay-4602155-wide-real-pond-lily-pads.webp", name="candidate-10-pixabay-4602155-wide-real-pond-lily-pads.jpg", dims="1280×960 px · 570 KB", source="pending-approval"},
      {thumb="thumb_candidate-11-pixabay-5904414-giant-water-lily-3d-depth.webp", name="candidate-11-pixabay-5904414-giant-water-lily-3d-depth.jpg", dims="1280×951 px · 495 KB", source="pending-approval"},
      {thumb="thumb_candidate-12-unsplash-Z9h4Fl6iCuU-pond-lily-pads.webp", name="candidate-12-unsplash-Z9h4Fl6iCuU-pond-lily-pads.jpg", dims="2400×1600 px · 425 KB", source="pending-approval"},
      {thumb="thumb_candidate-09-pixabay-6403860-red-water-lily-water-closeup.webp", name="candidate-09-pixabay-6403860-red-water-lily-water-closeup.jpg", dims="1280×853 px · 248 KB", source="pending-approval"},
    },
  },
  {
    id = "cat-wavespeed_hero",
    title = "WaveSpeed 4K Hero",
    status = "PFLICHT-Kandidat",
    status_class = "p",
    count = "2 Bilder",
    sub = "Bereits generierter Hero-Hintergrund",
    items = {
      {thumb="thumb_hero-meadow.webp", name="hero-meadow.png", dims="5504×3072 px · 18908 KB", source="media", prompt="Preserve the dense botanical meadow composition and teal, moss, cream and restrained amber palette. Create an elegant cinematic 4K landing-page background with realistic flowers, g..."},
      {thumb="thumb_hero-meadow.webp", name="hero-meadow.webp", dims="5504×3072 px · 836 KB", source="media", prompt="Preserve the dense botanical meadow composition and teal, moss, cream and restrained amber palette. Create an elegant cinematic 4K landing-page background with realistic flowers, g..."},
    },
  },
  {
    id = "cat-wavespeed_orb",
    title = "WaveSpeed 4K Glaskugel",
    status = "PFLICHT-Kandidat",
    status_class = "p",
    count = "2 Bilder",
    sub = "Referenz-Glaskugel für 3D-Material",
    items = {
      {thumb="thumb_glass-orb.webp", name="glass-orb.png", dims="4096×4096 px · 18805 KB", source="media", prompt="Preserve the transparent glass sphere as the single subject. Refine it into a premium luminous crystal orb in a botanical meadow, soft white and pale teal refractions, restrained h..."},
      {thumb="thumb_glass-orb.webp", name="glass-orb.webp", dims="4096×4096 px · 730 KB", source="media", prompt="Preserve the transparent glass sphere as the single subject. Refine it into a premium luminous crystal orb in a botanical meadow, soft white and pale teal refractions, restrained h..."},
    },
  },
  {
    id = "cat-wavespeed_projects",
    title = "WaveSpeed 4K Sektionen",
    status = "Vorhanden",
    status_class = "",
    count = "6 Bilder",
    sub = "Section-Backgrounds (Claude/Perplexity)",
    items = {
      {thumb="thumb_perplexity-projects.webp", name="perplexity-projects.png", dims="4800×3584 px · 21947 KB", source="media", prompt="Create an abstract premium visual for research, weather and computer-vision projects. Fine observation grids, atmospheric map contours, optical glass details, teal and pale blue ac..."},
      {thumb="thumb_claude-projects.webp", name="claude-projects.png", dims="4800×3584 px · 20711 KB", source="media", prompt="Create an abstract premium visual for a family of automation, security and publishing tools. Layered paper-like systems, fine technical lines, small warm copper accents, botanical ..."},
      {thumb="thumb_og-projects.webp", name="og-projects.png", dims="5504×3072 px · 18199 KB", source="media", prompt="Create a strong social preview image: luminous glass orb floating above a cinematic botanical meadow, quiet technical linework inside the sphere, ivory, moss, teal and copper palet..."},
      {thumb="thumb_perplexity-projects.webp", name="perplexity-projects.webp", dims="4800×3584 px · 1805 KB", source="media", prompt="Create an abstract premium visual for research, weather and computer-vision projects. Fine observation grids, atmospheric map contours, optical glass details, teal and pale blue ac..."},
      {thumb="thumb_claude-projects.webp", name="claude-projects.webp", dims="4800×3584 px · 1114 KB", source="media", prompt="Create an abstract premium visual for a family of automation, security and publishing tools. Layered paper-like systems, fine technical lines, small warm copper accents, botanical ..."},
      {thumb="thumb_og-projects.webp", name="og-projects.webp", dims="5504×3072 px · 819 KB", source="media", prompt="Create a strong social preview image: luminous glass orb floating above a cinematic botanical meadow, quiet technical linework inside the sphere, ivory, moss, teal and copper palet..."},
    },
  },
  {
    id = "cat-wavespeed_section",
    title = "WaveSpeed 4K Zusatz",
    status = "Vorhanden",
    status_class = "",
    count = "4 Bilder",
    sub = "CTA / Feature-Spotlight",
    items = {
      {thumb="thumb_feature-spotlight.webp", name="feature-spotlight.png", dims="4800×3584 px · 18688 KB", source="media", prompt="Combine the botanical meadow and glass sphere into a polished editorial technology image. The glass orb reveals subtle scientific line patterns and biodiversity details, balanced n..."},
      {thumb="thumb_cta-background.webp", name="cta-background.png", dims="5504×3072 px · 15543 KB", source="media", prompt="Transform the botanical meadow into a very light, spacious call-to-action background. Soft radial teal, amber and copper blooms around empty central space, subtle organic detail, h..."},
      {thumb="thumb_feature-spotlight.webp", name="feature-spotlight.webp", dims="4800×3584 px · 1315 KB", source="media", prompt="Combine the botanical meadow and glass sphere into a polished editorial technology image. The glass orb reveals subtle scientific line patterns and biodiversity details, balanced n..."},
      {thumb="thumb_cta-background.webp", name="cta-background.webp", dims="5504×3072 px · 730 KB", source="media", prompt="Transform the botanical meadow into a very light, spacious call-to-action background. Soft radial teal, amber and copper blooms around empty central space, subtle organic detail, h..."},
    },
  },
  {
    id = "cat-studio_variant",
    title = "Studio-Varianten Glaskugel",
    status = "Referenz",
    status_class = "",
    count = "8 Bilder",
    sub = "Beleuchtungsstudien für Glas",
    items = {
      {thumb="thumb_var6_flat_lay.webp", name="var6_flat_lay.png", dims="1672×941 px · 3173 KB", source="examples"},
      {thumb="thumb_var8_natural_light_outdoor.webp", name="var8_natural_light_outdoor.png", dims="1672×941 px · 2481 KB", source="examples"},
      {thumb="thumb_var5_closeup_detail.webp", name="var5_closeup_detail.png", dims="1672×941 px · 1863 KB", source="examples"},
      {thumb="thumb_var4_dramatic_lighting.webp", name="var4_dramatic_lighting.png", dims="1672×941 px · 1573 KB", source="examples"},
      {thumb="thumb_var2_studio_white2.webp", name="var2_studio_white2.png", dims="1672×941 px · 1285 KB", source="examples"},
      {thumb="thumb_var1_studio_white.webp", name="var1_studio_white.png", dims="1672×941 px · 1259 KB", source="examples"},
      {thumb="thumb_var8_natural_light_outdoor.webp", name="var8_natural_light_outdoor.jpg", dims="1672×941 px · 800 KB", source="7634afec188f40caa502423fce3ef2ea"},
      {thumb="thumb_var4_dramatic_lighting.webp", name="var4_dramatic_lighting.jpg", dims="1672×941 px · 386 KB", source="7634afec188f40caa502423fce3ef2ea"},
    },
  },
  {
    id = "cat-glasobjekt",
    title = "Glasobjekt-Referenz",
    status = "Referenz",
    status_class = "",
    count = "2 Bilder",
    sub = "Materialstudie Glas",
    items = {
      {thumb="thumb_element_01_glass_bowl.webp", name="element_01_glass_bowl.png", dims="1024×1024 px · 1485 KB", source="examples"},
      {thumb="thumb_element_01_glass_bowl.webp", name="element_01_glass_bowl.jpg", dims="1024×1024 px · 126 KB", source="7634afec188f40caa502423fce3ef2ea"},
    },
  },
  {
    id = "cat-perle",
    title = "Perlen/Beads",
    status = "Referenz",
    status_class = "",
    count = "4 Bilder",
    sub = "Materialstudie klein/rund",
    items = {
      {thumb="thumb_element_02_beads_group.webp", name="element_02_beads_group.png", dims="1024×1024 px · 1751 KB", source="examples"},
      {thumb="thumb_element_03_single_bead.webp", name="element_03_single_bead.png", dims="1024×1024 px · 1473 KB", source="examples"},
      {thumb="thumb_element_02_beads_group.webp", name="element_02_beads_group.jpg", dims="1024×1024 px · 284 KB", source="7634afec188f40caa502423fce3ef2ea"},
      {thumb="thumb_element_03_single_bead.webp", name="element_03_single_bead.jpg", dims="1024×1024 px · 127 KB", source="7634afec188f40caa502423fce3ef2ea"},
    },
  },
  {
    id = "cat-peonie_ref",
    title = "Pfingstrosen-Kompositionen",
    status = "Referenz",
    status_class = "",
    count = "4 Bilder",
    sub = "Referenz-Look; nicht direkt nutzbar",
    items = {
      {thumb="thumb_comp_02_peonies_warm.webp", name="comp_02_peonies_warm.png", dims="1024×1536 px · 2500 KB", source="examples"},
      {thumb="thumb_comp_01_peonies_dark.webp", name="comp_01_peonies_dark.png", dims="1024×1535 px · 2124 KB", source="examples"},
      {thumb="thumb_comp_02_peonies_warm.webp", name="comp_02_peonies_warm.jpg", dims="1024×1536 px · 761 KB", source="7634afec188f40caa502423fce3ef2ea"},
      {thumb="thumb_comp_01_peonies_dark.webp", name="comp_01_peonies_dark.jpg", dims="1024×1535 px · 642 KB", source="7634afec188f40caa502423fce3ef2ea"},
    },
  },
  {
    id = "cat-feder",
    title = "Feder",
    status = "Referenz",
    status_class = "",
    count = "1 Bilder",
    sub = "Referenz Element",
    items = {
      {thumb="thumb_element_04_feather.webp", name="element_04_feather.png", dims="1024×1536 px · 2384 KB", source="examples"},
    },
  },
  {
    id = "cat-ref_unsplash",
    title = "Unsplash Referenzen",
    status = "Referenz",
    status_class = "",
    count = "3 Bilder",
    sub = "Ästhetik-Referenz",
    items = {
      {thumb="thumb_katya-azimova-j945b6ttc7s-unsplash.webp", name="katya-azimova-j945b6ttc7s-unsplash.jpg", dims="4659×6989 px · 8535 KB", source="examples"},
      {thumb="thumb_anita-austvika-GnO2S8c7slQ-unsplash.webp", name="anita-austvika-GnO2S8c7slQ-unsplash.jpg", dims="4912×7360 px · 7049 KB", source="examples"},
      {thumb="thumb_salvus-CiH1lH1u4dc-unsplash.webp", name="salvus-CiH1lH1u4dc-unsplash.jpg", dims="3840×2160 px · 530 KB", source="examples"},
    },
  },
  {
    id = "cat-sonstiges",
    title = "Sonstiges",
    status = "",
    status_class = "",
    count = "1 Bilder",
    sub = "",
    items = {
      {thumb="thumb_candidate-08-pixabay-1510707-original.webp", name="candidate-08-pixabay-1510707-original.jpg", dims="5184×3456 px · 1253 KB", source="pending-approval"},
    },
  },
  {
    id = "cat-globe_frame",
    title = "Weltkugel-Frames",
    status = "Vorhanden (Frames)",
    status_class = "",
    count = "9 Bilder",
    sub = "Bereits verwendet in globe-hero",
    items = {
      {no_thumb=true, name="frame-02.png", dims="?×? px · 98 KB", source="media"},
      {no_thumb=true, name="frame-01.png", dims="?×? px · 92 KB", source="media"},
      {no_thumb=true, name="frame-04.png", dims="?×? px · 86 KB", source="media"},
      {no_thumb=true, name="frame-05.png", dims="?×? px · 73 KB", source="media"},
      {no_thumb=true, name="frame-03.png", dims="?×? px · 71 KB", source="media"},
      {no_thumb=true, name="frame-06.png", dims="?×? px · 37 KB", source="media"},
      {no_thumb=true, name="frame-09.png", dims="?×? px · 37 KB", source="media"},
      {no_thumb=true, name="frame-08.png", dims="?×? px · 29 KB", source="media"},
      {no_thumb=true, name="frame-07.png", dims="?×? px · 27 KB", source="media"},
    },
  },
  {
    id = "cat-screenshot",
    title = "Screenshots",
    status = "Referenz",
    status_class = "",
    count = "4 Bilder",
    sub = "Referenz aus Anhang",
    items = {
      {no_thumb=true, name="image-3.jpg", dims="?×? px · 121 KB", source="7634afec188f40caa502423fce3ef2ea"},
      {no_thumb=true, name="image-4.jpg", dims="?×? px · 118 KB", source="7634afec188f40caa502423fce3ef2ea"},
      {no_thumb=true, name="image-2.jpg", dims="?×? px · 109 KB", source="7634afec188f40caa502423fce3ef2ea"},
      {no_thumb=true, name="image.jpg", dims="?×? px · 104 KB", source="7634afec188f40caa502423fce3ef2ea"},
    },
  },
}

local output = {}
local function add(text)
  output[#output + 1] = text
end

local function render_card(item)
  add('<div class="card"><div class="imgwrap">')
  if item.no_thumb then
    add('<div style="color:#999">kein Thumbnail</div>')
  else
    add('<img src="thumbs/' .. escape(item.thumb) .. '" alt="' .. escape(item.name) .. '" loading="lazy">')
  end
  add('</div><div class="meta"><div class="name">' .. escape(item.name) .. '</div>')
  add('<div class="dims">' .. escape(item.dims) .. ' · <code>' .. escape(item.source) .. '</code></div>')
  if item.prompt then
    add('<div class="prompt">' .. escape(item.prompt) .. '</div>')
  end
  add('</div></div>')
end

add('<!DOCTYPE html><html lang="de"><head><meta charset="utf-8"><title>Kontaktbogen — Project-Landingpage Assets</title><style>')
add(styles)
add('</style></head><body><header><h1>Kontaktbogen — Project-Landingpage Bildbestand</h1>')
add('<p>Alle vorhandenen HighRes-Bilder aus deiner Design-Referenz, dem laufenden Codex-Repo und den Anhängen. Kategorisiert nach Verwendungszweck. Bitte markiere pro Kategorie welche Assets in die finale Umsetzung sollen und wo du Erweiterung wünschst.</p>')
add('<div class="legend"><span class="pill pflicht">PFLICHT — muss ins finale Design</span>')
add('<span class="pill auswahl">AUSWAHL nötig — mehrere Kandidaten</span>')
add('<span class="pill">Referenz — nur Ästhetik, nicht direkt verwendet</span>')
add('<span class="pill">Vorhanden — schon im Repo eingebaut</span></div></header><main>')

for _, section in ipairs(sections) do
  add('<section id="' .. escape(section.id) .. '"><h2>' .. escape(section.title) .. ' <span class="tag ' .. escape(section.status_class) .. '">' .. escape(section.status) .. '</span> <span class="tag">' .. escape(section.count) .. '</span></h2>')
  add('<p class="sub">' .. escape(section.sub) .. '</p><div class="grid">')
  for _, item in ipairs(section.items) do
    render_card(item)
  end
  add('</div></section>')
end

add('</main></body></html>')

local file, err = io.open(output_path, "wb")
if not file then
  io.stderr:write("Kann Ausgabedatei nicht öffnen: " .. tostring(err) .. "\n")
  os.exit(1)
end

local ok, write_err = file:write(table.concat(output))
if not ok then
  file:close()
  io.stderr:write("Fehler beim Schreiben der Ausgabedatei: " .. tostring(write_err) .. "\n")
  os.exit(1)
end

local close_ok, close_err = file:close()
if not close_ok then
  io.stderr:write("Fehler beim Schliessen der Ausgabedatei: " .. tostring(close_err) .. "\n")
  os.exit(1)
end
