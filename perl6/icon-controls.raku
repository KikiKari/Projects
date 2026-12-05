#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "6e389ce716e50cbadde9af8adb0affbafae87310a9948aa10627afd2576cece6", "source_sha256": "fce23ec10c43acef00ba36b3975889539f87b908bd4cfce77616443d2b5f569e", "target_language": "perl6"}
# icon-controls.css — portiert nach perl6
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/icon-controls.css
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/browser-extension/icon-controls.css
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/browser-extension/icon-controls.css
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/browser-extension/icon-controls.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use v6;

# Namensliste der Icons, fuer die je Stil eine Variable erzeugt wird.
my @icon-names = <
    auto-chat-refresh-counter
    browser
    captions
    chat-counter
    fullscreen
    mute
    off
    on
    pip
    play
    player
    protection-slider
    recommendation-counter
    report
    reset
    settings
    status
    stop
    unmute
    volume-slider
>;

# Verfuegbare Icon-Stile.
my @icon-styles = <plastisch glass linear>;

# Erzeugt eine einzelne CSS-Variablendeklaration fuer ein Icon.
sub icon-declaration(Str $style, Str $name --> Str) {
    '--icon-' ~ $name ~ ':url("icons/' ~ $style ~ '/' ~ $name ~ '.png");';
}

# Erzeugt den Regelblock html[data-icon-style="..."] { ... }.
sub style-block(Str $style --> Str) {
    my $declarations = @icon-names.map({ icon-declaration($style, $_) }).join;
    'html[data-icon-style="' ~ $style ~ '"] {' ~ $declarations ~ '}';
}

# Erzeugt die Zuordnung eines Icon-Namens auf die Steuerelement-Variable.
sub control-rule(Str $name --> Str) {
    '[data-control-icon="' ~ $name ~ '"] { --control-icon:var(--icon-' ~ $name ~ '); }';
}

# Feste Regeln, die unabhaengig vom Icon-Stil gelten.
my @base-rules =
    'button[data-control-icon]::before,.control-icon::before { content:""; display:inline-block; width:32px; height:32px; flex:0 0 32px; background:var(--control-icon) center/contain no-repeat; vertical-align:middle; margin-inline-end:0; pointer-events:none; }',
    'button[data-control-icon] { min-height:44px; min-width:44px; font-size:0; display:inline-flex; align-items:center; justify-content:center; }',
    'button[data-control-icon][hidden] { display:none; }',
    'input[type="checkbox"] { appearance:none; -webkit-appearance:none; width:44px; height:44px; min-width:44px; border:0; background:var(--icon-off) center/40px no-repeat; cursor:pointer; vertical-align:middle; }',
    'input[type="checkbox"]:checked { background-image:var(--icon-on); }',
    'input[type="checkbox"]:focus-visible,button[data-control-icon]:focus-visible { outline:2px solid #1769df; outline-offset:2px; }',
    'input[type="checkbox"]:disabled { opacity:.45; cursor:default; }',
    '.control-icon { display:inline-flex; align-items:center; }',
    'input[type="range"] { min-height:32px; }',
    '.icon-style-setting { display:flex; align-items:center; gap:8px; }';

# Dokument zusammensetzen.
my @lines;

for @icon-styles -> $style {
    @lines.push: style-block($style);
}

@lines.append: @base-rules;
@lines.push: '';

for @icon-names -> $name {
    @lines.push: control-rule($name);
}

my $css = @lines.join("\n") ~ "\n";

# Zielpfad aus dem Aufrufparameter, sonst Standardname.
my $target = @*ARGS.elems ?? @*ARGS[0] !! 'icon-controls.css';
$target.IO.spurt($css);
