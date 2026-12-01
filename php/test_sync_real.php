<?php
// abstraction-provenance: {"artifact_sha256": "bcd217f88a967136b23674e41d7eb46f8607762d2084f62fa29a2ed740d6b1a3", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "php"}
// test_sync_real.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
// auch in: OpenClaw@gateway2:scripts/test_sync_real.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
/**
 * Test echte Synchronisation
 */

// Füge den Pfad hinzu und importiere die benötigten Funktionen
set_include_path('/home/openclaw/.openclaw/workspace/scripts');
require_once 'sync_clawhub_git.php';

// Test: db-maintainer ClawHub → Git (ECHT)
echo "=== TEST: db-maintainer sync (REAL) ===\n";
$skill = "db-maintainer";
$result = sync_to_git($skill, false);
echo "Result: " . ($result ? 'SUCCESS' : 'FAILED') . "\n";

// Prüfe Ergebnis
$target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer";
if (file_exists($target)) {
    echo "\n✅ Git-Repo erstellt: $target\n";
    
    // Durchlaufe rekursiv das Verzeichnis und zeige die Struktur
    function listDir($dir, $level = 0) {
        $files = scandir($dir);
        foreach ($files as $file) {
            if ($file === '.' || $file === '..') {
                continue;
            }
            $path = $dir . '/' . $file;
            $indent = str_repeat(' ', 2 * $level);
            if (is_dir($path)) {
                echo "$indent$file/\n";
                listDir($path, $level + 1);
            } else {
                $subindent = str_repeat(' ', 2 * ($level + 1));
                echo "$subindent$file\n";
            }
        }
    }
    
    listDir($target);
}
?>
