<?php
// abstraction-provenance: {"artifact_sha256": "85add2ff309ede3e0a1efed10338616d8a9e9695fcfb95bf3f655001b6adb174", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "php"}
// secret-scan.mjs — portiert nach php
// Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
$root = dirname(__DIR__);
$skipped = [
  "node_modules",
  ".next",
  ".git",
  ".pytest_cache",
  "__pycache__",
  "media-production/raw",
  "media-production/private",
];
$patterns = [
  '/sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}/',
  '/(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}/',
  '/ELEVENLABS_API_KEY\s*=\s*["\']?[A-Za-z0-9]{20,}/',
  '/WAVESPEED_API_KEY\s*=\s*["\']?[A-Za-z0-9]{20,}/',
];
$findings = [];

function walk($dir, $relative = "") {
  global $skipped, $patterns, $findings;
  
  $entries = scandir($dir);
  foreach ($entries as $entry) {
    if ($entry === '.' || $entry === '..') continue;
    
    $rel = $relative === "" ? $entry : $relative . DIRECTORY_SEPARATOR . $entry;
    
    $skipEntry = false;
    if ($entry === ".env" || (strpos($entry, ".env.") === 0 && $entry !== ".env.example")) {
      $skipEntry = true;
    } else {
      foreach ($skipped as $item) {
        if ($rel === $item || strpos($rel, $item . DIRECTORY_SEPARATOR) === 0 || in_array($item, explode(DIRECTORY_SEPARATOR, $rel))) {
          $skipEntry = true;
          break;
        }
      }
    }
    
    if ($skipEntry) continue;
    
    $target = $dir . DIRECTORY_SEPARATOR . $entry;
    if (is_dir($target)) {
      walk($target, $rel);
    } elseif (is_file($target) && filesize($target) < 2000000) {
      $content = file_get_contents($target);
      if ($content === false) $content = "";
      
      foreach ($patterns as $pattern) {
        if (preg_match($pattern, $content)) {
          $findings[] = $rel;
          break;
        }
      }
    }
  }
}

walk($root);

if (count($findings) > 0) {
  $uniqueFindings = array_unique($findings);
  fwrite(STDERR, "Secret-Scan fehlgeschlagen: " . implode(", ", $uniqueFindings) . "\n");
  exit(1);
}

echo "Secret-Scan bestanden.\n";
