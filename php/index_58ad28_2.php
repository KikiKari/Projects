<?php
// abstraction-provenance: {"artifact_sha256": "40ce07531f743f7a6c371c884c0a8cefa4927c707b33a801dbcc2cbbaa5a1824", "source_sha256": "58ad2830d3e11b79c54044cfe5a82e7e3fd2a9b1ca1f65c546ff6e92e821c6f3", "target_language": "php"}
// index.html — portiert nach php
// Quelle: html, Projects@Telegram-Monitor:public/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

function element(string $tag, array $children = [], array $attributes = []): array
{
    return [
        'tag' => $tag,
        'attributes' => $attributes,
        'children' => $children,
    ];
}

function rawContent(string $content): array
{
    return ['raw' => $content];
}

function renderNode(string|array $node): string
{
    if (is_string($node)) {
        return htmlspecialchars($node, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    if (array_key_exists('raw', $node)) {
        return $node['raw'];
    }

    $attributes = '';
    foreach ($node['attributes'] as $name => $value) {
        $attributes .= ' ' . $name . '="' .
            htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8') .
            '"';
    }

    $children = '';
    foreach ($node['children'] as $child) {
        $children .= renderNode($child);
    }

    return '<' . $node['tag'] . $attributes . '>' .
        $children .
        '</' . $node['tag'] . '>';
}

function generateIndex(string $outputPath): void
{
    $css = <<<'CSS'
  :root{
    --bg:#ffffff; --soft:#f6f7f9; --line:#e3e6ea; --text:#16191d; --muted:#5f6773;
    --tg:#2481cc; --tg-soft:#e8f2fb; --tt:#fe2c55;
    --ok:#15803d; --ok-soft:#e7f6ec; --warn:#b45309; --warn-soft:#fdf3e3;
    color-scheme: light;
  }
  @media (prefers-color-scheme: dark){
    :root{ --bg:#0f1115; --soft:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
           --tg-soft:#132a3d; --ok-soft:#12261a; --warn-soft:#2c2110; color-scheme: dark; }
  }
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font:16px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
  .wrap{max-width:820px;margin:0 auto;padding:0 20px 72px}
  header{padding:64px 0 40px;border-bottom:1px solid var(--line);margin-bottom:8px}
  h1{font-size:34px;line-height:1.2;margin:0 0 12px;letter-spacing:-.02em}
  .lede{font-size:18px;color:var(--muted);margin:0 0 22px;max-width:60ch}
  h2{font-size:13px;margin:44px 0 14px;text-transform:uppercase;letter-spacing:.06em;
     color:var(--muted);font-weight:650}
  h3{font-size:17px;margin:26px 0 6px}
  p{margin:0 0 14px;max-width:68ch}
  .badges{display:flex;gap:7px;flex-wrap:wrap;margin-bottom:22px}
  .badge{font-size:12px;font-weight:650;padding:4px 11px;border-radius:99px;
         background:var(--soft);color:var(--muted);border:1px solid var(--line)}
  .badge.on{background:var(--ok-soft);color:var(--ok);border-color:transparent}
  .cta{display:flex;gap:10px;flex-wrap:wrap}
  .btn{display:inline-block;font-weight:650;font-size:15px;padding:11px 20px;
       border-radius:9px;text-decoration:none;border:1px solid var(--line);
       background:var(--bg);color:var(--text)}
  .btn.primary{background:var(--tg);border-color:var(--tg);color:#fff}
  .btn:hover{border-color:var(--tg)}
  .grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(230px,1fr));gap:14px}
  .card{border:1px solid var(--line);border-radius:12px;padding:16px 18px;background:var(--bg)}
  .card h3{margin-top:0;font-size:15.5px}
  .card p{font-size:14px;color:var(--muted);margin:0}
  ol.steps{list-style:none;counter-reset:s;padding:0;margin:0}
  ol.steps li{counter-increment:s;position:relative;padding:0 0 20px 40px;
              border-left:2px solid var(--line);margin-left:11px}
  ol.steps li:last-child{border-left-color:transparent;padding-bottom:0}
  ol.steps li::before{content:counter(s);position:absolute;left:-13px;top:0;
       width:24px;height:24px;border-radius:50%;background:var(--tg);color:#fff;
       display:flex;align-items:center;justify-content:center;font-size:12px;font-weight:700}
  ol.steps b{display:block;margin-bottom:3px}
  ol.steps p{font-size:14.5px;color:var(--muted);margin:0 0 8px}
  code{background:var(--soft);padding:2px 7px;border-radius:5px;font-size:13.5px;
       font-family:ui-monospace,SFMono-Regular,Menlo,monospace;word-break:break-word}
  pre{background:var(--soft);border:1px solid var(--line);border-radius:10px;
      padding:13px 15px;overflow-x:auto;margin:0 0 14px}
  pre code{background:none;padding:0;font-size:13.5px;line-height:1.7}
  table{width:100%;border-collapse:collapse;font-size:14.5px;margin:0 0 16px}
  th,td{text-align:left;padding:9px 11px;border-bottom:1px solid var(--line);vertical-align:top}
  th{color:var(--muted);font-size:12px;text-transform:uppercase;letter-spacing:.04em;font-weight:650}
  .note{border-left:3px solid var(--warn);background:var(--warn-soft);
        border-radius:0 9px 9px 0;padding:13px 16px;margin:0 0 16px;font-size:14.5px}
  .note b{display:block;margin-bottom:3px}
  a{color:var(--tg)}
  footer{margin-top:52px;padding-top:22px;border-top:1px solid var(--line);
         font-size:13.5px;color:var(--muted)}
CSS;

    $viewerLink = element('a', ['Live-Viewer öffnen'], ['href' => '/viewer']);

    $page = element('html', [
        element('head', [
            element('meta', [], ['charset' => 'utf-8']),
            element('meta', [], [
                'name' => 'viewport',
                'content' => 'width=device-width, initial-scale=1',
            ]),
            element('title', ['Telegram Monitor — lokaler Beobachtungs-Companion']),
            element('meta', [], [
                'name' => 'description',
                'content' => 'Beobachtet öffentliche Telegram-Kanäle und TikTok-Konten auf dem eigenen Rechner und meldet den Livegang. Keine Cloud, keine Anmeldung.',
            ]),
            element('meta', [], [
                'name' => 'theme-color',
                'content' => '#2481cc',
            ]),
            element('meta', [], [
                'property' => 'og:title',
                'content' => 'Telegram Monitor',
            ]),
            element('meta', [], [
                'property' => 'og:description',
                'content' => 'Lokaler Beobachtungs-Companion. Docker, PWA, Meldung beim Livegang.',
            ]),
            element('meta', [], [
                'property' => 'og:type',
                'content' => 'website',
            ]),
            element('style', [rawContent($css)]),
        ]),
        element('body', [
            element('div', [
                element('header', [
                    element('h1', ['Telegram Monitor']),
                    element('p', [
                        'Beobachtet öffentliche Telegram-Kanäle und TikTok-Konten auf ',
                        'deinem eigenen Rechner und meldet sich, wenn jemand live geht. Keine Cloud, ',
                        'kein Konto, keine App-Installation auf dem Telefon nötig.',
                    ], ['class' => 'lede']),
                    element('div', [
                        element('span', ['Standardbibliothek'], ['class' => 'badge on']),
                        element('span', ['Docker'], ['class' => 'badge on']),
                        element('span', ['installierbar als App'], ['class' => 'badge on']),
                        element('span', ['Browser-Erweiterung'], ['class' => 'badge on']),
                        element('span', ['Windows · macOS · Linux'], ['class' => 'badge']),
                    ], ['class' => 'badges']),
                    element('div', [
                        element('a', ['Quelltext auf GitHub'], [
                            'class' => 'btn primary',
                            'href' => 'https://github.com/KikiKari/Projects/tree/Telegram-Monitor',
                        ]),
                        $viewerLink = element('a', ['Live-Viewer öffnen'], [
                            'class' => 'btn',
                            'href' => '/viewer',
                        ]),
                    ], ['class' => 'cta']),
                ]),

                element('h2', ['Was es tut']),
                element('div', [
                    element('div', [
                        element('h3', ['Beobachten']),
                        element('p', [
                            'Fragt jeden Kanal im eingestellten Turnus ab und sammelt den Verlauf auf ',
                            'der Platte — neueste Beiträge oben, anders als in Telegram selbst.',
                        ]),
                    ], ['class' => 'card']),
                    element('div', [
                        element('h3', ['Erkennen']),
                        element('p', [
                            'Vergleicht den Zustand mit dem letzten Durchlauf. Gemeldet wird nur ein ',
                            'echter Wechsel; ein fehlgeschlagener Abruf gilt nicht als „offline".',
                        ]),
                    ], ['class' => 'card']),
                    element('div', [
                        element('h3', ['Melden']),
                        element('p', [
                            'Drei Wege gleichzeitig: Ereignisprotokoll, Systemmeldung und Webhook. ',
                            'Fällt einer aus, steht der Wechsel trotzdem mit Zeitstempel fest.',
                        ]),
                    ], ['class' => 'card']),
                ], ['class' => 'grid']),

                element('h2', ['Drei Zugänge, ein Monitor']),
                element('table', [
                    element('tr', [
                        element('th', ['Zugang']),
                        element('th', ['wofür']),
                    ]),
                    element('tr', [
                        element('td', [element('b', ['Installierte App'])]),
                        element('td', [
                            'Vollständige Oberfläche mit allen Reitern, eigenes Fenster ohne ',
                            'Adressleiste, Symbol im Startmenü',
                        ]),
                    ]),
                    element('tr', [
                        element('td', [element('b', ['Browser-Erweiterung'])]),
                        element('td', [
                            'Meldung beim Livegang, ohne dass ein Tab offen sein muss',
                        ]),
                    ]),
                    element('tr', [
                        element('td', [element('b', ['Live-Viewer'])]),
                        element('td', [
                            'Bettet den offiziellen Player ein — ohne Anmeldung, ohne Geschenk-',
                            ' oder Kauf-Oberfläche. ',
                            element('a', ['Hier direkt ausprobieren.'], ['href' => '/viewer']),
                        ]),
                    ]),
                ]),

                element('h2', ['Einrichten']),
                element('ol', [
                    element('li', [
                        element('b', ['Repository holen']),
                        element('p', [
                            'Branch ',
                            element('code', ['Telegram-Monitor']),
                            ' auschecken.',
                        ]),
                        element('pre', [
                            element('code', [
                                "git clone -b Telegram-Monitor https://github.com/KikiKari/Projects.git\n",
                                'cd Projects',
                            ]),
                        ]),
                    ]),
                    element('li', [
                        element('b', ['Dauerhaft starten']),
                        element('p', [
                            'Bindet an ',
                            element('code', ['127.0.0.1:8765']),
                            ', der Verlauf liegt im Volume ',
                            element('code', ['monitor-data']),
                            ' und überlebt jedes Neubauen. Unter Windows genügt ein Doppelklick auf ',
                            element('code', ['Telegram Monitor - Docker.cmd']),
                            '.',
                        ]),
                        element('pre', [
                            element('code', ['docker compose up -d --build']),
                        ]),
                    ]),
                    element('li', [
                        element('b', ['Ohne Docker']),
                        element('p', [
                            'Der Kern braucht nur die Standardbibliothek — nichts zu installieren.',
                        ]),
                        element('pre', [
                            element('code', ['python server.py --poll-interval 120']),
                        ]),
                    ]),
                    element('li', [
                        element('b', ['Als App einrichten']),
                        element('p', [
                            'In der geöffneten Oberfläche auf ',
                            element('b', ['Als App installieren']),
                            ' klicken. Danach liegt der Monitor als eigenes Programm im Startmenü.',
                        ]),
                    ]),
                    element('li', [
                        element('b', ['Aufs Telefon bringen']),
                        element('p', [
                            'Über das eigene VPN freigeben, dann die ',
                            element('code', ['https']),
                            '-Adresse auf dem Telefon öffnen und dort installieren. Eine ',
                            element('code', ['.apk']),
                            ' gibt es nicht und wird auch nicht gebraucht.',
                        ]),
                        element('pre', [
                            element('code', ['tailscale serve --bg 8765']),
                        ]),
                    ]),
                ], ['class' => 'steps']),

                element('h2', ['Was hier nicht läuft']),
                element('div', [
                    element('b', ['Diese Seite ist nur die Visitenkarte.']),
                    'Der Monitor selbst läuft ',
                    element('i', ['nicht']),
                    ' im Web. Sein Kern ist ein Hintergrundprozess, der dauerhaft abfragt und Zustand auf die Platte schreibt — beides gibt es in einer serverlosen Umgebung nicht. Ausgeliefert werden hier nur diese Seite und der Viewer, der ohnehin ohne Server auskommt. Beobachtet wird auf deinem Rechner.',
                ], ['class' => 'note']),

                element('h2', ['Grenzen']),
                element('p', [
                    'Gelesen wird ausschließlich, was öffentlich abrufbar ist. Anmeldeschranken ',
                    'und Zugriffssperren werden nicht umgangen — wo es offizielle Einbettungen ',
                    'gibt, werden die genommen. Private Telegram-Konten liefern nur Name und Bio; ',
                    'das ist eine Einschränkung von Telegram, kein Fehler.',
                ]),
                element('p', [
                    'Der Turnus bleibt höflich: ein bis fünf Minuten. Sekundentakt bringt selten ',
                    'mehr Information und handelt eine Sperre ein.',
                ]),

                element('footer', [
                    'Läuft lokal, gehört dir. Das wiederverwendbare Muster dahinter steckt im Skill ',
                    element('code', ['lokaler-companion']),
                    '.',
                ]),
            ], ['class' => 'wrap']),
        ]),
    ], ['lang' => 'de']);

    $html = "<!DOCTYPE html>\n" . renderNode($page) . "\n";

    if (file_put_contents($outputPath, $html) === false) {
        throw new RuntimeException('Die HTML-Datei konnte nicht geschrieben werden: ' . $outputPath);
    }
}

if (PHP_SAPI === 'cli') {
    if (!isset($argv[1])) {
        throw new InvalidArgumentException('Bitte den Ausgabepfad als ersten Parameter angeben.');
    }

    generateIndex($argv[1]);
}
