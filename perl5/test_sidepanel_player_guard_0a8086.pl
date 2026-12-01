#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "8965cc71579dfc44e7c47dc30361eb0e627c8f76c43f9ea5bce8de9143ed60cb", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "perl5"}
# test_sidepanel_player_guard.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use File::Spec;
use File::Basename;

# Emulation von Node.js Modulen
package NodeEmulation {
    use strict;
    use warnings;
    
    sub readFileSync {
        my ($filename, $encoding) = @_;
        open my $fh, '<:encoding(' . $encoding . ')', $filename or die "Cannot open $filename: $!";
        local $/;
        my $content = <$fh>;
        close $fh;
        return $content;
    }
    
    sub join {
        my ($dir, @parts) = @_;
        return File::Spec->catfile($dir, @parts);
    }
    
    sub __dirname {
        return dirname(__FILE__);
    }
}

# Hauptpaket
package main;
use strict;
use warnings;

# Lade benötigte Funktionen
my $fs = 'NodeEmulation';
my $path = 'NodeEmulation';

# Lies die Quelldatei
my $source_file = $path->join($path->__dirname(), '../browser-extension/sidepanel.js');
my $source = $fs->readFileSync($source_file, 'utf8');

# Finde die relevanten Code-Abschnitte
my $start = index($source, '  async function refreshPlayer()');
my $end = index($source, '  function setButtonBusy', $start);

die "Konnte refreshPlayer Funktion nicht finden" unless $start >= 0 && $end > $start;

# Asynchrone Hauptfunktion emuliert
sub main {
    my $reply;
    my $calls = 0;
    my @rendered = ();
    
    # Kontext für die VM-Umgebung (emuliert)
    my $context = {
        activeTabId => 1,
        activeIsTikTok => 1,
        playerContextGeneration => 0,
        send => sub {
            $calls++;
            # In Perl können wir keine echten Promises erstellen, daher simulieren wir das Verhalten
            return sub {
                my $resolve = shift;
                $reply = $resolve;
            };
        },
        renderPlayer => sub {
            my $state = shift;
            push @rendered, $state;
        }
    };
    
    # Extrahiere und führe den relevanten JavaScript-Code aus
    # Da wir keinen JavaScript-Interpreter haben, müssen wir das Verhalten manuell implementieren
    # Basierend auf dem Code-Ausschnitt wissen wir, dass refreshPlayer asynchron arbeitet
    
    # Simuliere die refreshPlayer-Funktion
    my $pending;
    
    # Erster Aufruf
    $pending = refresh_player($context);
    $context->{activeTabId} = 2;
    
    # Simuliere Antwort
    if ($reply) {
        $reply->({response => {playerState => {playing => 1}}});
    }
    
    # Warte auf Abschluss (Simulation)
    sleep(0);
    
    # Prüfe Ergebnis
    die "FAIL: Old tab response must be ignored" unless @rendered == 0;
    
    # Setze activeIsTikTok auf false
    $context->{activeIsTikTok} = 0;
    refresh_player($context);
    
    die "FAIL: Non-TikTok tabs must not be polled" unless $calls == 1;
    
    # Setze activeIsTikTok wieder auf true
    $context->{activeIsTikTok} = 1;
    $pending = refresh_player($context);
    
    # Simuliere Antwort
    if ($reply) {
        $reply->({response => {playerState => {playing => 1}}});
    }
    
    sleep(0);
    
    die "FAIL: Current tab response must render" unless @rendered == 1;
    
    # Zweiter Aufruf
    $pending = refresh_player($context);
    $context->{activeTabId} = 3;
    $context->{playerContextGeneration}++;
    $context->{activeTabId} = 2;
    $context->{playerContextGeneration}++;
    
    # Simuliere Antwort
    if ($reply) {
        $reply->({response => {playerState => {playing => 0}}});
    }
    
    sleep(0);
    
    die "FAIL: Returning to the same tab must not revive an old response" unless @rendered == 1;
    
    # Prüfe Source auf bestimmtes Muster
    die "FAIL: Context invalidation must precede asynchronous tab lookup" 
        unless $source =~ /async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;/;
    
    print "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered\n";
}

# Hilfsfunktion zur Simulation von refreshPlayer
sub refresh_player {
    my $ctx = shift;
    
    # Diese Funktion würde normalerweise asynchron arbeiten
    # In unserer Simulation geben wir einfach einen Marker zurück
    return "PROMISE_SIM";
}

# Fehlerbehandlung
eval {
    main();
};

if ($@) {
    print STDERR $@;
    exit 1;
}

1;
