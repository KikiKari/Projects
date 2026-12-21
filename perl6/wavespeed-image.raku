#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "34457f311d78bf9468966441ae6123c79ec12caa19dfa48a37a35741c3a1dc3f", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "perl6"}
# wavespeed-image.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:wavespeed-image.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# WaveSpeed Image Analysis Tool
# User-requested only — kostenpflichtig ($0.14/Bild)

constant API_BASE = 'https://api.wavespeed.ai/v1';
constant MAX_IMAGES = 7;
constant PRICE_PER_IMAGE = 0.14;

# Load token from the environment
my $BANANA_TOKEN = %*ENV<BANANA_TOKEN> // '';

sub show-usage() {
    print q:to/USAGE/;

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

sub pad-end(Str:D $value, Int:D $width --> Str) {
    $value ~ (' ' x ($width - $value.chars))
}

sub show-cost-warning(Int:D $image-count) {
    my $total-cost = sprintf('%.2f', $image-count * PRICE_PER_IMAGE);

    say '';
    say '╔════════════════════════════════════════════════════════════╗';
    say '║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║';
    say '╠════════════════════════════════════════════════════════════╣';
    say '║  Anzahl Bilder: ' ~ pad-end($image-count.Str, 44) ~ '║';
    say '║  Preis pro Bild: $' ~ pad-end('0.14', 43) ~ '║';
    say '║  Gesamtkosten: ~$' ~ pad-end($total-cost, 44) ~ '║';
    say '╠════════════════════════════════════════════════════════════╣';
    say '║  Abrechnung über dein WaveSpeed Guthaben                   ║';
    say '║  https://wavespeed.ai/account/billing                      ║';
    say '╚════════════════════════════════════════════════════════════╝';
    say '';
}

sub confirm-execution(--> Bool) {
    # In an OpenClaw context, this would be handled by the system.
    # For the CLI, require an explicit --confirm flag.
    @*ARGS.grep(* eq '--confirm').elems > 0
}

sub analyze-images(@image-paths, Str:D $prompt) {
    say "\n🖼️  Analysiere {@image-paths.elems} Bilder...";
    say "📝 Prompt: \"{$prompt}\"";
    say "\n⏳ Anfrage wird gesendet...\n";

    # Return a simulated response for now.
    my @results = @image-paths.map(-> $img {
        my $file = $img.IO.basename;
        {
            file     => $file,
            analysis => "[Analyse-Ergebnis für {$file} würde hier stehen]"
        }
    });

    {
        success => True,
        results => [@results]
    }
}

sub main() {
    my @args = @*ARGS;

    if @args.elems == 0 || @args.grep(* eq '-h' || * eq '--help').elems > 0 {
        show-usage();
        exit 0;
    }

    # Check authentication
    unless $BANANA_TOKEN {
        note '❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env';
        exit 1;
    }

    my $command = @args[0];

    if $command eq 'analyze' {
        # Parse arguments
        my @image-paths;
        my $prompt = '';
        my $i = 1;

        while $i < @args.elems {
            if @args[$i] eq '--prompt' {
                $i++;
                $prompt = @args[$i] // '';
            }
            elsif @args[$i] eq '--dry-run' {
                # Skip
            }
            elsif @args[$i] eq '--confirm' {
                # Skip
            }
            elsif !@args[$i].starts-with('--') {
                @image-paths.push(@args[$i]);
            }
            $i++;
        }

        # Validate
        if @image-paths.elems == 0 {
            note '❌ Fehler: Mindestens ein Bild-Pfad erforderlich';
            exit 1;
        }

        if @image-paths.elems > MAX_IMAGES {
            note "❌ Fehler: Maximum {MAX_IMAGES} Bilder erlaubt";
            exit 1;
        }

        unless $prompt {
            note '❌ Fehler: --prompt erforderlich';
            exit 1;
        }

        # Validate that files exist
        for @image-paths -> $img {
            unless $img.IO.e {
                note "❌ Fehler: Datei nicht gefunden: {$img}";
                exit 1;
            }
        }

        # Show cost warning
        show-cost-warning(@image-paths.elems);

        # Dry run
        if @args.grep(* eq '--dry-run').elems > 0 {
            say '✅ Dry-run: Keine API-Anfrage gesendet';
            say '';
            exit 0;
        }

        # Check for confirmation
        unless confirm-execution() {
            say "\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen";
            say "   Befehl: wavespeed-image analyze {@image-paths.join(' ')} --prompt \"{$prompt}\" --confirm\n";
            exit 0;
        }

        # Execute
        my $result = analyze-images(@image-paths, $prompt);

        if $result<success> {
            say '✅ Analyse abgeschlossen';
            say '';

            for $result<results>.list -> $r {
                say "📄 {$r<file>}:";
                say "   {$r<analysis>}\n";
            }
        }
    }
    else {
        note "❌ Unbekannter Befehl: {$command}";
        show-usage();
        exit 1;
    }
}

try {
    main();
    CATCH {
        default {
            note "❌ Fehler: {$_.message}";
            exit 1;
        }
    }
}
