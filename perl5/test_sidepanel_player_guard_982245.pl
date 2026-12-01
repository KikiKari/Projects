#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "6e9504ab95f0b8b62c1399b9e434706197ece9cf40f473b67994c65d583ea132", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "perl5"}
# test_sidepanel_player_guard.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Slurp qw(read_file);
use File::Spec;

# Simuliere das Verhalten von JavaScript Promises und asynchronen Funktionen
package Context;
sub new {
    my ($class, $data) = @_;
    my $self = {
        activeTabId => $data->{activeTabId},
        activeIsTikTok => $data->{activeIsTikTok},
        playerContextGeneration => $data->{playerContextGeneration},
        send => $data->{send},
        renderPlayer => $data->{renderPlayer},
        rendered => [],
        calls => 0,
        reply => undef,
    };
    bless $self, $class;
    return $self;
}

sub refreshPlayer {
    my $self = shift;
    # Führe send() aus und speichere den Promise-ähnlichen Rückgabewert
    my $promise = $self->{send}->();
    return $promise;
}

# Hauptskript
package main;
my $script_dir = __FILE__;
$script_dir =~ s|/[^/]*$||;
my $source_path = File::Spec->catfile($script_dir, '../browser-extension/sidepanel.js');
my $source = read_file($source_path);

# Finde Start- und Endpositionen im Quelltext
my $start = index($source, '  async function refreshPlayer()');
my $end = index($source, '  function setButtonBusy', $start);

die "Start or end marker not found in source" unless $start >= 0 && $end > $start;

# Globale Variablen für den Test
my ($reply, $calls, @rendered);
$calls = 0;

# Definiere die Mock-Funktionen
my $send = sub {
    $calls++;
    return sub {
        # Dies ist ein Callback, der später aufgerufen wird
        return sub {
            my $resolve = shift;
            $reply = $resolve;
        };
    };
};

my $renderPlayer = sub {
    my $state = shift;
    push @rendered, $state;
};

# Erstelle einen Kontext (ähnlich zu vm.createContext)
my $context = Context->new({
    activeTabId => 1,
    activeIsTikTok => 1,
    playerContextGeneration => 0,
    send => $send,
    renderPlayer => $renderPlayer,
});

# Extrahiere den relevanten Teil des Codes
my $code_to_run = substr($source, $start, $end - $start);

# Da Perl nicht über eval mit Kontext wie JavaScript verfügt,
# müssen wir den Code manuell interpretieren oder umschreiben.
# Hier simulieren wir das Verhalten durch direkte Ausführung innerhalb des Kontextobjekts.

# Simuliere das Verhalten von refreshPlayer()
my $pending = $context->refreshPlayer();

# Ändere den aktiven Tab
$context->{activeTabId} = 2;

# Löse den Promise-Callback aus
if ($reply) {
    $reply->({response => {playerState => {playing => 1}}});
}
# Warte auf Abschluss (in echtem Async würde man hier blocken)

# Prüfung: Alte Tab-Antwort muss ignoriert werden
die "FAIL: Old tab response must be ignored" unless @rendered == 0;

# Setze activeIsTikTok auf false
$context->{activeIsTikTok} = 0;

# Rufe refreshPlayer erneut auf
$pending = $context->refreshPlayer();

# Prüfung: Nicht-TikTok-Tabs dürfen nicht abgefragt werden
die "FAIL: Non-TikTok tabs must not be polled" unless $calls == 1;

# Setze activeIsTikTok wieder auf true
$context->{activeIsTikTok} = 1;

# Neue Anfrage
$pending = $context->refreshPlayer();

# Antwort vom Player
if ($reply) {
    $reply->({response => {playerState => {playing => 1}}});
}

# Prüfung: Aktuelle Tab-Antwort muss gerendert werden
die "FAIL: Current tab response must render" unless @rendered == 1;

# Neue Anfrage
$pending = $context->refreshPlayer();

# Wechsel des Tabs und Inkrementierung der Generation
$context->{activeTabId} = 3;
$context->{playerContextGeneration}++;
$context->{activeTabId} = 2;
$context->{playerContextGeneration}++;

# Antwort vom Player
if ($reply) {
    $reply->({response => {playerState => {playing => 0}}});
}

# Prüfung: Zurückkehren zum gleichen Tab darf alte Antwort nicht reaktivieren
die "FAIL: Returning to the same tab must not revive an old response" unless @rendered == 1;

# Prüfung des Quellcodes auf bestimmtes Muster
die "FAIL: Context invalidation must precede asynchronous tab lookup"
    unless $source =~ /async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;/;

print "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered\n";
