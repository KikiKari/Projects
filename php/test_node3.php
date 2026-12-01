<?php
// abstraction-provenance: {"artifact_sha256": "4bbe12bc0d50bb3e7c77dfd0a013ffe93d4fb4feded614cd9c4bdac5cdf07895", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "php"}
// test_node3.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
// Test Node 3 Connection
putenv('OPENCLAW_ALLOW_INSECURE_PRIVATE_WS=1');
echo "Starting node connection test...\n";

// Starte den Prozess mit Timeout
$descriptorspec = array(
   0 => array("pipe", "r"),  // stdin
   1 => array("pipe", "w"),  // stdout
   2 => array("pipe", "w")   // stderr
);

$process = proc_open('/usr/local/bin/openclaw node run --host 152.53.145.65 --port 18789', $descriptorspec, $pipes);

if (is_resource($process)) {
    // Setze Timeout auf 15 Sekunden
    $status = proc_get_status($process);
    $start = time();
    
    while ($status['running'] && (time() - $start) < 15) {
        sleep(1);
        $status = proc_get_status($process);
    }
    
    if ($status['running']) {
        // Timeout - beende Prozess
        proc_terminate($process);
        sleep(1);
        // Stelle sicher, dass der Prozess beendet ist
        if (proc_get_status($process)['running']) {
            proc_terminate($process, 9); // SIGKILL
        }
    }
    
    $exitCode = proc_close($process);
    echo "Exit code: " . $exitCode . "\n";
} else {
    echo "Failed to start process\n";
    echo "Exit code: 1\n";
}
?>
