#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "32ae51fa451479abd51ac4fae9d7684b56b676a78b42366289b81ff793287657", "source_sha256": "52b3516148b12072bbff77599a6faac284607fbc005a73f93c2b7f4f349cf6f1", "target_language": "perl6"}
# test_multinode_fallback.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:scripts/test_multinode_fallback.py
# auch in: OpenClaw@gateway2:scripts/test_multinode_fallback.py
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# Testet Multi-Node Fallback-Logik des db-maintainer
# Simuliert: Worker-Node nicht erreichbar → Fallback auf lokal

use v6.d;

my $WORKSPACE = "/home/openclaw/.openclaw/workspace".IO;

sub check-node-reachable($node-id) returns Bool {
    # Prüft ob Node erreichbar ist
    try {
        my $proc = run('openclaw', 'nodes', 'status', :out, :err, :w);
        my $result = $proc.out.slurp(:close);
        return $result.contains($node-id) && $result.contains('connected');
    }
    CATCH {
        return False;
    }
}

sub spawn-on-node($node-id, $task) returns Bool {
    # Versucht Task auf Node auszuführen
    say "Versuche Task auf Node {$node-id} zu starten...";
    try {
        # Simuliert: openclaw agent spawn --node {$node-id}
        my $proc = run('echo', "Spawned on {$node-id}: {$task}", :out, :err, :w);
        my $result = $proc.out.slurp(:close).chomp;
        say "✅ Erfolgreich delegiert an {$node-id}";
        return True;
    }
    CATCH {
        say "❌ Node {$node-id} nicht erreichbar: $!";
        return False;
    }
}

sub execute-locally($task) returns Bool {
    # Führt Task lokal aus (Fallback)
    say "🔄 Fallback: Führe Task lokal aus...";
    try {
        if $task eq 'db_maintainer' {
            my $script = $WORKSPACE.add('skills').add('db-maintainer').add('scripts').add('db_maintainer.py');
            my $proc = run('python3', $script, :out, :err, :w);
            my $stdout = $proc.out.slurp(:close);
            my $stderr = $proc.err.slurp(:close);
            if $proc.exitcode == 0 {
                say "✅ Lokale Ausführung erfolgreich";
                return True;
            } else {
                say "❌ Fehler: " ~ $stderr.substr(0, 200);
                return False;
            }
        }
        return False;
    }
    CATCH {
        say "❌ Lokale Ausführung fehlgeschlagen: $!";
        return False;
    }
}

sub MAIN() {
    say "=" x 60;
    say "MULTI-NODE FALLBACK TEST";
    say "=" x 60;
    say "";

    # Konfiguration
    my $primary-node = 'v2202603104722445775';  # Node 2
    my $task = 'db_maintainer';

    say "Primärer Node: {$primary-node}";
    say "Task: {$task}";
    say "";

    # 1. Prüfe Node-Erreichbarkeit
    say "--- 1. Prüfe Node-Erreichbarkeit ---";
    if check-node-reachable($primary-node) {
        say "✅ Node {$primary-node} ist erreichbar";

        # 2. Versuche Delegation
        say "\n--- 2. Versuche Delegation ---";
        if spawn-on-node($primary-node, $task) {
            say "\n✅ MULTI-NODE: Task erfolgreich delegiert";
            exit 0;
        } else {
            say "\n⚠️ Delegation fehlgeschlagen, aktiviere Fallback...";
        }
    } else {
        say "❌ Node {$primary-node} nicht erreichbar";
        say "🔄 Fallback wird aktiviert...";
    }

    # 3. Lokale Ausführung (Fallback)
    say "\n--- 3. Lokale Ausführung (Fallback) ---";
    if execute-locally($task) {
        say "\n✅ FALLBACK: Task lokal erfolgreich ausgeführt";
        exit 0;
    } else {
        say "\n❌ FEHLER: Weder Delegation noch Fallback erfolgreich";
        exit 1;
    }
}
