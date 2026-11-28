<?php
// abstraction-provenance: {"artifact_sha256": "86da272d3caed068c62b07cfd04d899dcab656b32c1650930e1c0ddf2039617e", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "php"}
// post-nodes-report.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Pfade
$DASHBOARD_PATH = __DIR__ . '/../dashboards/nodes-overview.md';
$REPORT_LOG = __DIR__ . '/../logs/nodes-report.log';

// Farbcodes
$C = [
  'green' => "\033[32m",
  'yellow' => "\033[33m",
  'red' => "\033[31m",
  'reset' => "\033[0m"
];

function postReport() {
  global $DASHBOARD_PATH, $REPORT_LOG, $C;

  // Inhalt der Dashboard-Datei lesen
  if (!file_exists($DASHBOARD_PATH)) {
    echo $C['red'] . "❌ Fehler beim Lesen der Dashboard-Datei:" . $C['reset'] . " Datei nicht gefunden\n";
    return;
  }

  $content = file_get_contents($DASHBOARD_PATH);
  if ($content === false) {
    echo $C['red'] . "❌ Fehler beim Lesen der Dashboard-Datei:" . $C['reset'] . " Unbekannter Fehler\n";
    return;
  }

  // JSON-kodieren und Zeilenumbrüche escapen
  $jsonContent = json_encode($content);
  $escapedContent = str_replace("\n", "\\n", $jsonContent);

  // Nachricht über OpenClaw senden
  $messageCmd = "openclaw message send --target=main --message \"$(echo {$escapedContent})\"";

  $descriptorspec = [
    0 => ["pipe", "r"],
    1 => ["pipe", "w"],
    2 => ["pipe", "w"]
  ];

  $process = proc_open($messageCmd, $descriptorspec, $pipes);

  if (is_resource($process)) {
    fclose($pipes[0]);
    $output = stream_get_contents($pipes[1]);
    $errorOutput = stream_get_contents($pipes[2]);
    fclose($pipes[1]);
    fclose($pipes[2]);
    $return_value = proc_close($process);

    if ($return_value === 0) {
      echo $C['green'] . "✅ Report erfolgreich im 'main'-Channel gepostet." . $C['reset'] . "\n";
      file_put_contents($REPORT_LOG, "[" . date('c') . "] Report posted.\n", FILE_APPEND);
    } else {
      echo $C['red'] . "❌ Fehler beim Senden der Nachricht:" . $C['reset'] . " " . $errorOutput . "\n";
      file_put_contents($REPORT_LOG, "[" . date('c') . "] Failed to post: " . $errorOutput . "\n", FILE_APPEND);
    }
  } else {
    echo $C['red'] . "❌ Fehler beim Starten des Prozesses." . $C['reset'] . "\n";
    file_put_contents($REPORT_LOG, "[" . date('c') . "] Failed to start process.\n", FILE_APPEND);
  }
}

// Hauptausführung
echo $C['yellow'] . "📤 Sende Nodes-Übersicht in 'main'..." . $C['reset'] . "\n";
postReport();
