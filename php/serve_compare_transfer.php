<?php
// abstraction-provenance: {"artifact_sha256": "893dd8c74403766a7176c29c92ef1c9f95a49666a892afbfbed5a1490641e43e", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "php"}
// serve_compare_transfer.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
$COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare";
$TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer";
$HOST_IP = "152.53.145.65";
$PORT = "80";
$SELF_PATH = __FILE__;

// Finde Dateien im Vergleichsverzeichnis
$files = [];
$iterator = new RecursiveIteratorIterator(
    new RecursiveDirectoryIterator($COMPARE_DIR, RecursiveDirectoryIterator::SKIP_DOTS)
);
foreach ($iterator as $file) {
    if ($file->isFile() && $file->getPathname() !== $SELF_PATH) {
        $files[] = $file->getPathname();
    }
}

// Sortiere Dateien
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

// Starte HTTP-Server
chdir($COMPARE_DIR);
$command = "python3 -m http.server {$PORT} --bind 0.0.0.0";
passthru($command, $return_code);
exit($return_code);

?>
