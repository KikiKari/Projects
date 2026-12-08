#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "e1335edf8ba612883078754a4e9bb339201c7608996ba6a28e8140d8fc57e7c9", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "perl6"}
# 3d_8fe323.css — portiert nach perl6
# Quelle: css, Projects@abstractions:css/3d_8fe323.css
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

# 3d_8fe323.css — Generator (portiert von CSS nach Raku)
# Quelle: html, Projects@abstractions:public/3d.html
#
# Erzeugt das Stylesheet vollstaendig aus Datenstrukturen
# (Design-Tokens, Regeln, Media-Queries) und schreibt es in
# die per Parameter angegebene Zieldatei.

# ---------------------------------------------------------------------------
# Datenmodell des Stylesheets
# ---------------------------------------------------------------------------

# Gemeinsames Interface: jeder Baustein kann sich als CSS-Text rendern.
role Baustein {
    method render(Int $ebene = 0 --> Str) { ... }
}

# Ein CSS-Kommentar: /* text */
class Kommentar does Baustein {
    has Str $.text;

    method render(Int $ebene = 0 --> Str) {
        ('  ' x $ebene) ~ '/* ' ~ $.text ~ ' */'
    }
}

# Eine Regel: Selektor mit einer Liste von Deklarationen der Form "eigenschaft:wert".
class Regel does Baustein {
    has Str  $.selektor;
    has List @.deklarationen;

    method render(Int $ebene = 0 --> Str) {
        my $einrueck   = '  ' x $ebene;
        my $einrueck2 = '  ' x ($ebene + 1);
        my @zeilen     = $einrueck ~ $.selektor ~ ' {';
        @zeilen.push: $einrueck2 ~ $_ ~ ';' for @.deklarationen;
        @zeilen.push: $einrueck ~ '}';
        @zeilen.join("\n")
    }
}

# Eine Media-Query mit verschachtelten Regeln.
class Media does Baustein {
    has Str  $.bedingung;
    has List @.regeln;

    method render(Int $ebene = 0 --> Str) {
        my $kopf  = ('  ' x $ebene) ~ '@media (' ~ $.bedingung ~ ') {';
        my @koerper = @.regeln.map(*.render($ebene + 1));
        @koerper.push: ('  ' x $ebene) ~ '}';
        ($kopf, |@koerper).join("\n")
    }
}

# --- Bequemliche Konstruktoren ------------------------------------------------

sub regel(Str $selektor, *@deklarationen --> Regel) {
    Regel.new(:$selektor, :@deklarationen)
}

sub media(Str $bedingung, *@regeln --> Media) {
    Media.new(:$bedingung, :@regeln)
}

# Aus Farb-Tokens (Name => Wert) die Custom-Property-Deklarationen bauen.
sub token-deklarationen(@palette --> List) {
    @palette.map: { '--' ~ .key ~ ':' ~ .value }
}

# ---------------------------------------------------------------------------
# Inhalt des Stylesheets
# ---------------------------------------------------------------------------

# Kopfzeilen des Dokuments (Provenance und Herkunft).
sub kopf-kommentare(--> List) {
    (
        Kommentar.new(text =>
            'abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "css"}'),
        Kommentar.new(text => '3d.html — portiert nach css'),
        Kommentar.new(text => 'Quelle: html, Projects@abstractions:public/3d.html'),
        Kommentar.new(text => 'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'),
    )
}

# Farbtokens der Hell-Variante (Design-Tokens als Daten, nicht als Literal).
sub palette-hell(--> List) {
    (
        bg          => '#fbfaf7',
        panel       => '#fff',
        line        => '#e6e3dc',
        text        => '#16191d',
        muted       => '#5f6773',
        ac          => '#0f766e',
        buehne      => '#0e1420',
        'buehne-line' => '#1d2739',
    )
}

# Farbtokens der Dunkel-Variante (wird in der Dark-Media-Query uebers
