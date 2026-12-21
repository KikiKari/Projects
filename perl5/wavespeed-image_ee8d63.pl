#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "335d19e4e98aad2bb599bfcaefa82a0f7e6fbed3fb4e415a9b2aa5e3e6eef2a2", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "perl5"}
# wavespeed-image.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:wavespeed-image.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';
use Encode qw(decode FB_DEFAULT);
use File::Basename qw(basename);

# WaveSpeed Image Analysis Tool
# Nur auf ausdrücklichen Wunsch des Nutzers — kostenpflichtig ($0.14/Bild)

my $API_BASE = 'https://api.wavespeed.ai/v1';
my $MAX_IMAGES = 7;
my $PRICE_PER_IMAGE = 0.14;

# Token aus der Umgebung laden
my $BANANA_TOKEN = $ENV{BANANA_TOKEN};

@ARGV = map { decode('UTF-8', $_, FB_DEFAULT) } @ARGV;

sub show_usage {
    print <<'USAGE';

Usage: wavespeed-image <command> [options]

Commands:
  analyze <image...>    Analyze one or more images

Options:
  --prompt <text>       Analysis prompt (required)
  --dry-run             Show cost without executing
  -h, --help            Show this help

Examples:
  wavespeed-image analyze photo.jpg --prompt "What's in this image?"
  wavespeed-image analyze img1.jpg img2.jpg --prompt "Compare these"

USAGE
}

sub show_cost_warning {
    my ($image_count) = @_;
    my $total_cost = sprintf('%.2f', $image_count * $PRICE_PER_IMAGE);

    print "\n";
    print "╔════════════════════════════════════════════════════════════╗\n";
    print "║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║\n";
    print "╠════════════════════════════════════════════════════════════╣\n";
    printf "║  Anzahl Bilder: %-44s║\n", $image_count;
    printf "║  Preis pro Bild: \$%-43s║\n", $PRICE_PER_IMAGE;
    printf "║  Gesamtkosten: ~\$%-44s║\n", $total_cost;
    print "╠════════════════════════════════════════════════════════════╣\n";
    print "║  Abrechnung über dein WaveSpeed Guthaben                   ║\n";
    print "║  https://wavespeed.ai/account/billing                      ║\n";
    print "╚════════════════════════════════════════════════════════════╝\n";
    print "\n";
}

sub confirm_execution {
    return scalar grep { $_ eq '--confirm' } @ARGV;
}

sub analyze_images {
    my ($image_paths, $prompt) = @_;

    print "\n🖼️  Analysiere " . scalar(@{$image_paths}) . " Bilder...\n";
    print "📝 Prompt: \"$prompt\"\n";
    print "\n⏳ Anfrage wird gesendet...\n\n";

    # In diesem Kontext wird der eigentliche API-Aufruf nicht ausgeführt.
    # Stattdessen wird eine simulierte Antwort zurückgegeben.
    return {
        success => 1,
        results => [
            map {
                my $file = basename($_);
                {
                    file     => $file,
                    analysis => "[Analyse-Ergebnis für $file würde hier stehen]",
                }
            } @{$image_paths}
        ],
    };
}

sub main {
    my @args = @ARGV;

    if (!@args || grep { $_ eq '-h' || $_ eq '--help' } @args) {
        show_usage();
        exit 0;
    }

    # Authentifizierung prüfen
    if (!$BANANA_TOKEN) {
        print STDERR "❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env\n";
        exit 1;
    }

    my $command = $args[0];

    if ($command eq 'analyze') {
        # Argumente verarbeiten
        my @image_paths;
        my $prompt = '';
        my $i = 1;

        while ($i < @args) {
            if ($args[$i] eq '--prompt') {
                $i++;
                $prompt = defined $args[$i] ? $args[$i] : '';
            }
            elsif ($args[$i] eq '--dry-run') {
                # Überspringen
            }
            elsif ($args[$i] eq '--confirm') {
                # Überspringen
            }
            elsif ($args[$i] !~ /^--/) {
                push @image_paths, $args[$i];
            }
            $i++;
        }

        # Eingaben validieren
        if (!@image_paths) {
            print STDERR "❌ Fehler: Mindestens ein Bild-Pfad erforderlich\n";
            exit 1;
        }

        if (@image_paths > $MAX_IMAGES) {
            print STDERR "❌ Fehler: Maximum $MAX_IMAGES Bilder erlaubt\n";
            exit 1;
        }

        if (!$prompt) {
            print STDERR "❌ Fehler: --prompt erforderlich\n";
            exit 1;
        }

        # Prüfen, ob die Dateien existieren
        for my $image (@image_paths) {
            if (!-e $image) {
                print STDERR "❌ Fehler: Datei nicht gefunden: $image\n";
                exit 1;
            }
        }

        # Kostenhinweis anzeigen
        show_cost_warning(scalar @image_paths);

        # Probelauf
        if (grep { $_ eq '--dry-run' } @args) {
            print "✅ Dry-run: Keine API-Anfrage gesendet\n\n";
            exit 0;
        }

        # Bestätigung prüfen
        if (!confirm_execution()) {
            print "\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen\n";
            print '   Befehl: wavespeed-image analyze '
                . join(' ', @image_paths)
                . " --prompt \"$prompt\" --confirm\n\n";
            exit 0;
        }

        # Ausführen
        my $result = analyze_images(\@image_paths, $prompt);

        if ($result->{success}) {
            print "✅ Analyse abgeschlossen\n\n";
            for my $entry (@{$result->{results}}) {
                print "📄 $entry->{file}:\n";
                print "   $entry->{analysis}\n\n";
            }
        }
    }
    else {
        print STDERR "❌ Unbekannter Befehl: $command\n";
        show_usage();
        exit 1;
    }
}

my $ok = eval {
    main();
    1;
};

if (!$ok) {
    my $error = $@;
    chomp $error;
    $error =~ s/\s+at\s+\S+\s+line\s+\d+\.?\z//;
    print STDERR "❌ Fehler: $error\n";
    exit 1;
}
