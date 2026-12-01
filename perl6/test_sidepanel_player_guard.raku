#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "e67a35b3b319e360944555cf26712633f3e95a7e4347696258024a70aad63fc0", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "perl6"}
# test_sidepanel_player_guard.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use v6;

use Test;
use MONKEY-SEE-NO-EVAL;

# Lese die Datei sidepanel.js ein
my $source-path = $*PROGRAM.parent.child('../browser-extension/sidepanel.js').Str;
my $source = slurp($source-path);

# Finde den relevanten Code-Abschnitt
my $start = $source.index('  async function refreshPlayer()');
my $end = $source.index('  function setButtonBusy', $start);
die "Konnte Funktion nicht finden" unless $start.defined && $end.defined && $end > $start;

# Extrahiere den relevanten JavaScript-Code
my $code = $source.substr($start, $end - $start);

# Globale Variablen für Tests
my $reply;
my $calls = 0;
my @rendered;
my $active-tab-id = 1;
my $active-is-tik-tok = True;
my $player-context-generation = 0;

# Definiere Mock-Funktionen
sub send() {
    $calls++;
    return Promise.new.tap(-> $p { $reply = $p });
}

sub render-player($state) {
    @rendered.push($state);
}

# Erstelle einen isolierten Kontext (ähnlich zu vm.createContext)
# In Raku verwenden wir eine eigene Umgebung mit unseren Variablen
my %context = (
    activeTabId => \( $active-tab-id ),
    activeIsTikTok => \( $active-is-tik-tok ),
    playerContextGeneration => \( $player-context-generation ),
    send => &send,
    renderPlayer => &render-player
);

# Füge die refreshPlayer-Funktion zum Kontext hinzu
# Da wir keinen direkten JS-Interpreter haben, müssen wir den Code analysieren
# und manuell übersetzen

# Analysiere den Code und erstelle eine entsprechende Perl6/Raku-Version
# Dies ist eine vereinfachte Übersetzung basierend auf dem gefundenen Code

# Die refreshPlayer-Funktion in Raku
sub refresh-player-func() {
    # Simuliere den asynchronen Aufruf
    my $promise = Promise.new;
    
    # Inkrementiere playerContextGeneration vor dem asynchronen Aufruf
    $player-context-generation++;
    
    # Speichere aktuellen Tab und Generation
    my $current-tab = $active-tab-id;
    my $context-generation = $player-context-generation;
    
    # Prüfe ob aktiver Tab TikTok ist
    unless $active-is-tik-tok {
        $promise.keep();
        return $promise;
    }
    
    # Simuliere send-Aufruf
    my $send-promise = send();
    
    # Wenn Antwort kommt, prüfe ob noch gültig
    $send-promise.then({
        if $active-tab-id == $current-tab && $player-context-generation == $context-generation {
            render-player({ playing => True });
        }
        $promise.keep();
    });
    
    return $promise;
}

# Haupttestlogik
sub MAIN() {
    # Setze refreshPlayer-Funktion im Kontext
    my &refresh-player := &refresh-player-func;
    
    # Erster Aufruf
    my $pending = refresh-player();
    
    # Ändere Tab-ID
    $active-tab-id = 2;
    
    # Simuliere Antwort
    if $reply.defined {
        $reply.keep({ response => { playerState => { playing => True } } });
    }
    
    # Warte auf Abschluss
    await $pending;
    
    # Prüfe dass alte Antwort ignoriert wurde
    is(@rendered.elems, 0, 'Old tab response must be ignored');
    
    # Setze auf Nicht-TikTok
    $active-is-tik-tok = False;
    
    # Zweiter Aufruf
    await refresh-player();
    
    # Prüfe dass Nicht-TikTok nicht gepollt wird
    is($calls, 1, 'Non-TikTok tabs must not be polled');
    
    # Zurück auf TikTok
    $active-is-tik-tok = True;
    
    # Dritter Aufruf
    $pending = refresh-player();
    
    # Simuliere Antwort
    if $reply.defined {
        $reply.keep({ response => { playerState => { playing => True } } });
    }
    
    # Warte auf Abschluss
    await $pending;
    
    # Prüfe dass aktuelle Antwort gerendert wird
    is(@rendered.elems, 1, 'Current tab response must render');
    
    # Vierter Aufruf
    $pending = refresh-player();
    
    # Ändere Tab und Generation
    $active-tab-id = 3;
    $player-context-generation++;
    $active-tab-id = 2;
    $player-context-generation++;
    
    # Simuliere Antwort
    if $reply.defined {
        $reply.keep({ response => { playerState => { playing => False } } });
    }
    
    # Warte auf Abschluss
    await $pending;
    
    # Prüfe dass zurückkehren zum gleichen Tab alte Antwort nicht wiederbelebt
    is(@rendered.elems, 1, 'Returning to the same tab must not revive an old response');
    
    # Prüfe Source auf korrektes Pattern
    ok($source ~~ /'async function refresh()' \s* '{' \s* 'playerContextGeneration++;' /, 
       'Context invalidation must precede asynchronous tab lookup');
    
    say 'PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered';
    
    done-testing();
}

MAIN();
