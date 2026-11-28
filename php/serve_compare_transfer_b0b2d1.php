<?php
// abstraction-provenance: {"artifact_sha256": "edec5b49ea50cd07091e0754d86832f7f49546751b2a57af03ca373c7b48054c", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "php"}
// serve_compare_transfer.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
$COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
$TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
$HOST_IP = "89.58.15.220";
$PORT = "80";
$SELF_PATH = realpath(__FILE__);

// Finde alle Dateien im Vergleichsverzeichnis außer diesem Skript
$files = [];
$iterator = new RecursiveIteratorIterator(
    new RecursiveDirectoryIterator($COMPARE_DIR, RecursiveDirectoryIterator::SKIP_DOTS)
);
foreach ($iterator as $file) {
    if ($file->isFile() && $file->getPathname() !== $SELF_PATH) {
        $files[] = $file->getPathname();
    }
}
sort($files);

if (count($files) === 0) {
    echo "Keine Dateien in {$COMPARE_DIR} gefunden.\n";
    exit(1);
}

echo "\n";
echo "Bereitgestellte Dateien aus {$COMPARE_DIR}:\n";
foreach ($files as $src) {
    echo "- " . basename($src) . "\n";
}

echo "\n";
echo "Copy/Paste auf anderem Gateway (Download nach {$TRANSFER_DIR}):\n";
foreach ($files as $src) {
    $file = basename($src);
    echo "curl -fL --retry 3 --connect-timeout 10 -o {$TRANSFER_DIR}/{$file} http://{$HOST_IP}:{$PORT}/{$file}\n";
}

echo "\n";
echo "Server auf Port {$PORT} aktiv. Beenden mit STRG+C.\n";
echo "\n";

// Starte den HTTP-Server
chdir($COMPARE_DIR);
$command = "python3 -m http.server {$PORT} --bind 0.0.0.0";
passthru($command, $return_code);
exit($return_code);

?>
