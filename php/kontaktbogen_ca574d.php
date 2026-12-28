<?php
// abstraction-provenance: {"artifact_sha256": "ad8b79de40ac15302117e12047df13bc1abcaf98034c887ea41ecd9a01ae7ae1", "source_sha256": "ca574d779b67b58a38559123215e116d8c6e2ef4c122350bb69958e8a6423187", "target_language": "php"}
// kontaktbogen.html — portiert nach php
// Quelle: html, Onboarding@main:development/contactsheets/v1/kontaktbogen.html
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py
function esc(string $value): string
{
    return htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function renderAsset(array $asset): string
{
    [$thumbnail, $name, $dimensions, $source, $prompt] = $asset;

    $html = "      <div class=\"card\">\n";
    $html .= "        <div class=\"imgwrap\">";
    if ($thumbnail === null) {
        $html .= '<div style="color:#999">kein Thumbnail</div>';
    } else {
        $html .= '<img src="' . esc($thumbnail) . '" alt="' . esc($name) . '" loading="lazy">';
    }
    $html .= "</div>\n";
    $html .= "        <div class=\"meta\">\n";
    $html .= '          <div class="name">' . esc($name) . "</div>\n";
    $html .= '          <div class="dims">' . esc($dimensions) . ' · <code>' . esc($source) . "</code></div>\n";
    if ($prompt !== null) {
        $html .= '          <div class="prompt">' . esc($prompt) . "</div>\n";
    }
    $html .= "        </div>\n";
    $html .= "      </div>\n";

    return $html;
}

function renderSection(array $section): string
{
    [$id, $title, $status, $statusClass, $count, $description, $assets] = $section;

    $html = '<section id="' . esc($id) . '"><h2>' . esc($title) . ' ';
    $html .= '<span class="tag ' . esc($statusClass) . '">' . esc($status) . '</span> ';
    $html .= '<span class="tag">' . esc($count) . '</span></h2>';
    $html .= '<p class="sub">' . esc($description) . "</p><div class=\"grid\">\n";
    foreach ($assets as $asset) {
        $html .= renderAsset($asset);
    }
    $html .= '</div></section>';

    return $html;
}

$sections = [
    [
        'cat-seerose', 'Seerosen (Pixabay/Unsplash)', 'AUSWAHL nötig', 'a', '5 Bilder',
        'Kandidaten für 3D-Textur / Alpha',
        [
            ['thumbs/thumb_water_lily_01_pixabay_1510707_original.webp', 'water_lily_01_pixabay_1510707_original.jpg', '5184×3456 px · 1253 KB', 'examples', null],
            ['thumbs/thumb_candidate-10-pixabay-4602155-wide-real-pond-lily-pads.webp', 'candidate-10-pixabay-4602155-wide-real-pond-lily-pads.jpg', '1280×960 px · 570 KB', 'pending-approval', null],
            ['thumbs/thumb_candidate-11-pixabay-5904414-giant-water-lily-3d-depth.webp', 'candidate-11-pixabay-5904414-giant-water-lily-3d-depth.jpg', '1280×951 px · 495 KB', 'pending-approval', null],
            ['thumbs/thumb_candidate-12-unsplash-Z9h4Fl6iCuU-pond-lily-pads.webp', 'candidate-12-unsplash-Z9h4Fl6iCuU-pond-lily-pads.jpg', '2400×1600 px · 425 KB', 'pending-approval', null],
            ['thumbs/thumb_candidate-09-pixabay-6403860-red-water-lily-water-closeup.webp', 'candidate-09-pixabay-6403860-red-water-lily-water-closeup.jpg', '1280×853 px · 248 KB', 'pending-approval', null],
        ],
    ],
    [
        'cat-wavespeed_hero', 'WaveSpeed 4K Hero', 'PFLICHT-Kandidat', 'p', '2 Bilder',
        'Bereits generierter Hero-Hintergrund',
        [
            ['thumbs/thumb_hero-meadow.webp', 'hero-meadow.png', '5504×3072 px · 18908 KB', 'media', 'Preserve the dense botanical meadow composition and teal, moss, cream and restrained amber palette. Create an elegant cinematic 4K landing-page background with realistic flowers, g...'],
            ['thumbs/thumb_hero-meadow.webp', 'hero-meadow.webp', '5504×3072 px · 836 KB', 'media', 'Preserve the dense botanical meadow composition and teal, moss, cream and restrained amber palette. Create an elegant cinematic 4K landing-page background with realistic flowers, g...'],
        ],
    ],
    [
        'cat-wavespeed_orb', 'WaveSpeed 4K Glaskugel', 'PFLICHT-Kandidat', 'p', '2 Bilder',
        'Referenz-Glaskugel für 3D-Material',
        [
            ['thumbs/thumb_glass-orb.webp', 'glass-orb.png', '4096×4096 px · 18805 KB', 'media', 'Preserve the transparent glass sphere as the single subject. Refine it into a premium luminous crystal orb in a botanical meadow, soft white and pale teal refractions, restrained h...'],
            ['thumbs/thumb_glass-orb.webp', 'glass-orb.webp', '4096×4096 px · 730 KB', 'media', 'Preserve the transparent glass sphere as the single subject. Refine it into a premium luminous crystal orb in a botanical meadow, soft white and pale teal refractions, restrained h...'],
        ],
    ],
    [
        'cat-wavespeed_projects', 'WaveSpeed 4K Sektionen', 'Vorhanden', '', '6 Bilder',
        'Section-Backgrounds (Claude/Perplexity)',
        [
            ['thumbs/thumb_perplexity-projects.webp', 'perplexity-projects.png', '4800×3584 px · 21947 KB', 'media', 'Create an abstract premium visual for research, weather and computer-vision projects. Fine observation grids, atmospheric map contours, optical glass details, teal and pale blue ac...'],
            ['thumbs/thumb_claude-projects.webp', 'claude-projects.png', '4800×3584 px · 20711 KB', 'media', 'Create an abstract premium visual for a family of automation, security and publishing tools. Layered paper-like systems, fine technical lines, small warm copper accents, botanical ...'],
            ['thumbs/thumb_og-projects.webp', 'og-projects.png', '5504×3072 px · 18199 KB', 'media', 'Create a strong social preview image: luminous glass orb floating above a cinematic botanical meadow, quiet technical linework inside the sphere, ivory, moss, teal and copper palet...'],
            ['thumbs/thumb_perplexity-projects.webp', 'perplexity-projects.webp', '4800×3584 px · 1805 KB', 'media', 'Create an abstract premium visual for research, weather and computer-vision projects. Fine observation grids, atmospheric map contours, optical glass details, teal and pale blue ac...'],
            ['thumbs/thumb_claude-projects.webp', 'claude-projects.webp', '4800×3584 px · 1114 KB', 'media', 'Create an abstract premium visual for a family of automation, security and publishing tools. Layered paper-like systems, fine technical lines, small warm copper accents, botanical ...'],
            ['thumbs/thumb_og-projects.webp', 'og-projects.webp', '5504×3072 px · 819 KB', 'media', 'Create a strong social preview image: luminous glass orb floating above a cinematic botanical meadow, quiet technical linework inside the sphere, ivory, moss, teal and copper palet...'],
        ],
    ],
    [
        'cat-wavespeed_section', 'WaveSpeed 4K Zusatz', 'Vorhanden', '', '4 Bilder',
        'CTA / Feature-Spotlight',
        [
            ['thumbs/thumb_feature-spotlight.webp', 'feature-spotlight.png', '4800×3584 px · 18688 KB', 'media', 'Combine the botanical meadow and glass sphere into a polished editorial technology image. The glass orb reveals subtle scientific line patterns and biodiversity details, balanced n...'],
            ['thumbs/thumb_cta-background.webp', 'cta-background.png', '5504×3072 px · 15543 KB', 'media', 'Transform the botanical meadow into a very light, spacious call-to-action background. Soft radial teal, amber and copper blooms around empty central space, subtle organic detail, h...'],
            ['thumbs/thumb_feature-spotlight.webp', 'feature-spotlight.webp', '4800×3584 px · 1315 KB', 'media', 'Combine the botanical meadow and glass sphere into a polished editorial technology image. The glass orb reveals subtle scientific line patterns and biodiversity details, balanced n...'],
            ['thumbs/thumb_cta-background.webp', 'cta-background.webp', '5504×3072 px · 730 KB', 'media', 'Transform the botanical meadow into a very light, spacious call-to-action background. Soft radial teal, amber and copper blooms around empty central space, subtle organic detail, h...'],
        ],
    ],
    [
        'cat-studio_variant', 'Studio-Varianten Glaskugel', 'Referenz', '', '8 Bilder',
        'Beleuchtungsstudien für Glas',
        [
            ['thumbs/thumb_var6_flat_lay.webp', 'var6_flat_lay.png', '1672×941 px · 3173 KB', 'examples', null],
            ['thumbs/thumb_var8_natural_light_outdoor.webp', 'var8_natural_light_outdoor.png', '1672×941 px · 2481 KB', 'examples', null],
            ['thumbs/thumb_var5_closeup_detail.webp', 'var5_closeup_detail.png', '1672×941 px · 1863 KB', 'examples', null],
            ['thumbs/thumb_var4_dramatic_lighting.webp', 'var4_dramatic_lighting.png', '1672×941 px · 1573 KB', 'examples', null],
            ['thumbs/thumb_var2_studio_white2.webp', 'var2_studio_white2.png', '1672×941 px · 1285 KB', 'examples', null],
            ['thumbs/thumb_var1_studio_white.webp', 'var1_studio_white.png', '1672×941 px · 1259 KB', 'examples', null],
            ['thumbs/thumb_var8_natural_light_outdoor.webp', 'var8_natural_light_outdoor.jpg', '1672×941 px · 800 KB', '7634afec188f40caa502423fce3ef2ea', null],
            ['thumbs/thumb_var4_dramatic_lighting.webp', 'var4_dramatic_lighting.jpg', '1672×941 px · 386 KB', '7634afec188f40caa502423fce3ef2ea', null],
        ],
    ],
    [
        'cat-glasobjekt', 'Glasobjekt-Referenz', 'Referenz', '', '2 Bilder',
        'Materialstudie Glas',
        [
            ['thumbs/thumb_element_01_glass_bowl.webp', 'element_01_glass_bowl.png', '1024×1024 px · 1485 KB', 'examples', null],
            ['thumbs/thumb_element_01_glass_bowl.webp', 'element_01_glass_bowl.jpg', '1024×1024 px · 126 KB', '7634afec188f40caa502423fce3ef2ea', null],
        ],
    ],
    [
        'cat-perle', 'Perlen/Beads', 'Referenz', '', '4 Bilder',
        'Materialstudie klein/rund',
        [
            ['thumbs/thumb_element_02_beads_group.webp', 'element_02_beads_group.png', '1024×1024 px · 1751 KB', 'examples', null],
            ['thumbs/thumb_element_03_single_bead.webp', 'element_03_single_bead.png', '1024×1024 px · 1473 KB', 'examples', null],
            ['thumbs/thumb_element_02_beads_group.webp', 'element_02_beads_group.jpg', '1024×1024 px · 284 KB', '7634afec188f40caa502423fce3ef2ea', null],
            ['thumbs/thumb_element_03_single_bead.webp', 'element_03_single_bead.jpg', '1024×1024 px · 127 KB', '7634afec188f40caa502423fce3ef2ea', null],
        ],
    ],
    [
        'cat-peonie_ref', 'Pfingstrosen-Kompositionen', 'Referenz', '', '4 Bilder',
        'Referenz-Look; nicht direkt nutzbar',
        [
            ['thumbs/thumb_comp_02_peonies_warm.webp', 'comp_02_peonies_warm.png', '1024×1536 px · 2500 KB', 'examples', null],
            ['thumbs/thumb_comp_01_peonies_dark.webp', 'comp_01_peonies_dark.png', '1024×1535 px · 2124 KB', 'examples', null],
            ['thumbs/thumb_comp_02_peonies_warm.webp', 'comp_02_peonies_warm.jpg', '1024×1536 px · 761 KB', '7634afec188f40caa502423fce3ef2ea', null],
            ['thumbs/thumb_comp_01_peonies_dark.webp', 'comp_01_peonies_dark.jpg', '1024×1535 px · 642 KB', '7634afec188f40caa502423fce3ef2ea', null],
        ],
    ],
    [
        'cat-feder', 'Feder', 'Referenz', '', '1 Bilder',
        'Referenz Element',
        [
            ['thumbs/thumb_element_04_feather.webp', 'element_04_feather.png', '1024×1536 px · 2384 KB', 'examples', null],
        ],
    ],
    [
        'cat-ref_unsplash', 'Unsplash Referenzen', 'Referenz', '', '3 Bilder',
        'Ästhetik-Referenz',
        [
            ['thumbs/thumb_katya-azimova-j945b6ttc7s-unsplash.webp', 'katya-azimova-j945b6ttc7s-unsplash.jpg', '4659×6989 px · 8535 KB', 'examples', null],
            ['thumbs/thumb_anita-austvika-GnO2S8c7slQ-unsplash.webp', 'anita-austvika-GnO2S8c7slQ-unsplash.jpg', '4912×7360 px · 7049 KB', 'examples', null],
            ['thumbs/thumb_salvus-CiH1lH1u4dc-unsplash.webp', 'salvus-CiH1lH1u4dc-unsplash.jpg', '3840×2160 px · 530 KB', 'examples', null],
        ],
    ],
    [
        'cat-sonstiges', 'Sonstiges', '', '', '1 Bilder',
        '',
        [
            ['thumbs/thumb_candidate-08-pixabay-1510707-original.webp', 'candidate-08-pixabay-1510707-original.jpg', '5184×3456 px · 1253 KB', 'pending-approval', null],
        ],
    ],
    [
        'cat-globe_frame', 'Weltkugel-Frames', 'Vorhanden (Frames)', '', '9 Bilder',
        'Bereits verwendet in globe-hero',
        [
            [null, 'frame-02.png', '?×? px · 98 KB', 'media', null],
            [null, 'frame-01.png', '?×? px · 92 KB', 'media', null],
            [null, 'frame-04.png', '?×? px · 86 KB', 'media', null],
            [null, 'frame-05.png', '?×? px · 73 KB', 'media', null],
            [null, 'frame-03.png', '?×? px · 71 KB', 'media', null],
            [null, 'frame-06.png', '?×? px · 37 KB', 'media', null],
            [null, 'frame-09.png', '?×? px · 37 KB', 'media', null],
            [null, 'frame-08.png', '?×? px · 29 KB', 'media', null],
            [null, 'frame-07.png', '?×? px · 27 KB', 'media', null],
        ],
    ],
    [
        'cat-screenshot', 'Screenshots', 'Referenz', '', '4 Bilder',
        'Referenz aus Anhang',
        [
            [null, 'image-3.jpg', '?×? px · 121 KB', '7634afec188f40caa502423fce3ef2ea', null],
            [null, 'image-4.jpg', '?×? px · 118 KB', '7634afec188f40caa502423fce3ef2ea', null],
            [null, 'image-2.jpg', '?×? px · 109 KB', '7634afec188f40caa502423fce3ef2ea', null],
            [null, 'image.jpg', '?×? px · 104 KB', '7634afec188f40caa502423fce3ef2ea', null],
        ],
    ],
];

$css = <<<'CSS'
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
CSS;

$html = "<!DOCTYPE html>\n";
$html .= "<html lang=\"de\"><head><meta charset=\"utf-8\"><title>Kontaktbogen — Project-Landingpage Assets</title>\n";
$html .= "<style>\n" . $css . "\n</style></head>\n<body>\n";
$html .= "<header>\n";
$html .= "  <h1>Kontaktbogen — Project-Landingpage Bildbestand</h1>\n";
$html .= "  <p>Alle vorhandenen HighRes-Bilder aus deiner Design-Referenz, dem laufenden Codex-Repo und den Anhängen. Kategorisiert nach Verwendungszweck. Bitte markiere pro Kategorie welche Assets in die finale Umsetzung sollen und wo du Erweiterung wünschst.</p>\n";
$html .= "  <div class=\"legend\">\n";
$html .= "    <span class=\"pill pflicht\">PFLICHT — muss ins finale Design</span>\n";
$html .= "    <span class=\"pill auswahl\">AUSWAHL nötig — mehrere Kandidaten</span>\n";
$html .= "    <span class=\"pill\">Referenz — nur Ästhetik, nicht direkt verwendet</span>\n";
$html .= "    <span class=\"pill\">Vorhanden — schon im Repo eingebaut</span>\n";
$html .= "  </div>\n";
$html .= "</header>\n<main>\n";

foreach ($sections as $section) {
    $html .= renderSection($section);
}

$html .= "</main></body></html>\n";

$outputPath = $argv[1] ?? null;
if ($outputPath === null || $outputPath === '') {
    fwrite(STDERR, "Bitte einen Ausgabepfad als Parameter angeben.\n");
    exit(1);
}

if (file_put_contents($outputPath, $html) === false) {
    fwrite(STDERR, "Die HTML-Datei konnte nicht geschrieben werden: " . $outputPath . "\n");
    exit(1);
}
