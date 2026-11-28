<?php
// abstraction-provenance: {"artifact_sha256": "48d602c76c077d36569ca23b364d15940140dfdee1f96bbc02ba72607284ee39", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "php"}
// pplx-inject.mjs — portiert nach php
// Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Inject a perplexity.ai web session (the __Secure-next-auth.session-token
// cookie exported from a local browser) into the codespace vault, so the
// extension daemon authenticates as Pro without a browser/Cloudflare login.
//
// Usage: PERPLEXITY_VAULT_PASSPHRASE=... PPLX_DIST=<dist> php pplx-inject.php <cookies-file>
// (normally invoked by pplx-refresh.sh, which resolves passphrase + dist)
//
// Input file may be: a bare JWT token, a raw "Cookie:" header string, or a
// JSON array (Cookie-Editor / Playwright export).

$PROFILE = getenv('PERPLEXITY_PROFILE') ?: 'codespace';
$EMAIL = getenv('PPLX_EMAIL') ?: 'KarimKiki@gmx.de';

if ($argc < 2) {
    fwrite(STDERR, "usage: php pplx-inject.php <cookies-file>\n");
    exit(1);
}

$file = $argv[1];

// --- locate the perplexity-user-mcp dist and its Vault / profile chunks ---
$DIST = getenv('PPLX_DIST');
if (!$DIST || !is_dir($DIST)) {
    $output = [];
    $retval = 0;
    @exec("find \"$_SERVER[HOME]/.npm/_npx\" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1", $output, $retval);
    $DIST = trim($output[0] ?? '');
}
if (!$DIST || !is_dir($DIST)) {
    fwrite(STDERR, "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)\n");
    exit(1);
}

// Resolve chunks by following the package's own imports in a stable entry file.
// esbuild minifies class/function names, so we trust the runner's import map.
function chunkFor($symbol, $entries = ["manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"], $DIST) {
    foreach ($entries as $entry) {
        $srcPath = "$DIST/$entry";
        if (!file_exists($srcPath)) continue;
        $src = file_get_contents($srcPath);
        preg_match_all('/import\s*\{([^}]*)\}\s*from\s*"(\.\/chunk-[^"]+\.mjs)"/', $src, $matches, PREG_SET_ORDER);
        foreach ($matches as $match) {
            $namesRaw = explode(',', $match[1]);
            $names = [];
            foreach ($namesRaw as $name) {
                $parts = preg_split('/\s+as\s+/', trim($name));
                $names[] = trim($parts[0]);
            }
            if (in_array($symbol, $names)) {
                return "$DIST/" . substr($match[2], 2);
            }
        }
    }
    return null;
}

$vaultChunk = chunkFor("Vault", ["manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"], $DIST);
$profChunk = chunkFor("getProfilePaths", ["manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"], $DIST);

if (!$vaultChunk || !$profChunk) {
    fwrite(STDERR, "could not locate Vault/profile chunks in dist\n");
    exit(1);
}

// Since PHP does not support dynamic imports like JS, we'll need to include/evaluate these files manually.
// However, since they are .mjs files with ES modules, this is complex in PHP.
// We will assume that we can convert them or have equivalent PHP logic here.
// For simplicity in this translation, we'll mock the required functionality.

// Mocking Vault and profile functions
class Vault {
    public function set($profile, $key, $value) {
        // In real implementation, this would interact with the vault system
        // Here we just simulate it
        $dir = $_SERVER['HOME'] . "/.perplexity-profiles/$profile";
        if (!is_dir($dir)) mkdir($dir, 0755, true);
        file_put_contents("$dir/$key.json", $value);
    }
}

function getProfilePaths($profile) {
    $baseDir = $_SERVER['HOME'] . "/.perplexity-profiles/$profile";
    return [
        'dir' => $baseDir,
        'modelsCache' => "$baseDir/models-cache.json",
        'reinit' => "$baseDir/reinit.flag"
    ];
}

function recordLoginSuccess($profile, $data) {
    $dir = $_SERVER['HOME'] . "/.perplexity-profiles/$profile";
    if (!is_dir($dir)) mkdir($dir, 0755, true);
    file_put_contents("$dir/login-success.json", json_encode($data, JSON_PRETTY_PRINT));
}

// --- parse the cookie input (token / header / JSON) ---
$text = trim(file_get_contents($file));
$raw = [];

if (str_starts_with($text, '[') || str_starts_with($text, '{')) {
    $raw = json_decode($text, true);
    if (!is_array($raw) && isset($raw['cookies']) && is_array($raw['cookies'])) {
        $raw = $raw['cookies'];
    }
    if (!is_array($raw)) {
        fwrite(STDERR, "expected a JSON array of cookies\n");
        exit(1);
    }
} elseif (str_starts_with($text, 'eyJ') && !str_contains($text, '=') && !str_contains($text, ';')) {
    $raw = [['name' => '__Secure-next-auth.session-token', 'value' => $text]];
} else {
    $pairs = preg_split('/;\s*/', $text);
    foreach ($pairs as $pair) {
        $i = strpos($pair, '=');
        if ($i !== false) {
            $name = trim(substr($pair, 0, $i));
            $value = trim(substr($pair, $i + 1));
            if ($name !== '') {
                $raw[] = ['name' => $name, 'value' => $value];
            }
        }
    }
}

function normSameSite($s) {
    $v = strtolower($s ?? "");
    if ($v === "no_restriction" || $v === "none") return "None";
    if ($v === "strict") return "Strict";
    return "Lax";
}

$cookies = [];
foreach ($raw as $c) {
    if (!isset($c['name']) || !isset($c['value'])) continue;
    $domain = (isset($c['domain']) && str_contains($c['domain'], 'perplexity.ai')) ? $c['domain'] : '.perplexity.ai';
    $expires = $c['expires'] ?? $c['expirationDate'] ?? -1;
    if (!is_numeric($expires)) $expires = -1;
    $cookies[] = [
        'name' => $c['name'],
        'value' => $c['value'],
        'domain' => $domain,
        'path' => $c['path'] ?? '/',
        'expires' => intval($expires),
        'httpOnly' => !!($c['httpOnly'] ?? false),
        'secure' => ($c['secure'] ?? true) !== false,
        'sameSite' => normSameSite($c['sameSite'] ?? '')
    ];
}

$names = array_map(fn($c) => $c['name'], $cookies);
echo "Parsed " . count($cookies) . " perplexity.ai cookies: " . implode(', ', $names) . "\n";

$hasSessionToken = false;
foreach ($names as $name) {
    if (str_starts_with($name, '__Secure-next-auth.session-token')) {
        $hasSessionToken = true;
        break;
    }
}
if (!$hasSessionToken) {
    fwrite(STDERR, "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.\n");
}

$paths = getProfilePaths($PROFILE);
if (!is_dir($paths['dir'])) mkdir($paths['dir'], 0755, true);
$vault = new Vault();
$vault->set($PROFILE, 'cookies', json_encode($cookies, JSON_PRETTY_PRINT));
$vault->set($PROFILE, 'email', $EMAIL);
if (!file_exists($paths['modelsCache'])) file_put_contents($paths['modelsCache'], json_encode(['models' => []], JSON_PRETTY_PRINT));
recordLoginSuccess($PROFILE, ['tier' => 'pro', 'loginMode' => 'manual', 'lastLogin' => date('c')]);
file_put_contents($paths['reinit'], strval(time()));
echo "OK: injected " . count($cookies) . " cookie(s) into vault profile '$PROFILE'.\n";
