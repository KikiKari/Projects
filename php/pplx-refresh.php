<?php
// abstraction-provenance: {"artifact_sha256": "3d28a1dfceaee8b81e6f72800a54dc92e5ae0a2963546b1425fb62a37497a2cf", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "php"}
// pplx-refresh.sh — portiert nach php
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Refresh the codespace Perplexity session from a locally-exported cookie.
//
// Usage:
//   php pplx-refresh.php [cookie-file]
//
// cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
// __Secure-next-auth.session-token value (raw), or the whole Cookie header,
// or a JSON cookie export, into that file first.
//
// Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
//        -> trigger reinit -> verify authenticated.

$here = realpath(dirname(__FILE__));
$cfg = getenv('PERPLEXITY_CONFIG_DIR') ?: getenv('HOME') . '/.perplexity-mcp';
$profile = getenv('PERPLEXITY_PROFILE') ?: 'codespace';
$cookieFile = $argv[1] ?? getenv('HOME') . '/pplx-cookies.txt';

if (!file_exists($cookieFile) || filesize($cookieFile) === 0) {
    echo "✗ Cookie file empty/missing: $cookieFile\n";
    echo "  Export __Secure-next-auth.session-token from your local browser\n";
    echo "  (DevTools → Application → Cookies → www.perplexity.ai) into that file.\n";
    exit(1);
}

// 1. ensure the extension daemon has a usable browser (idempotent)
exec("bash \"$here/pplx-setup.sh\"", $setupOutput, $setupResult);
if ($setupResult !== 0) {
    echo "✗ Failed to setup browser\n";
    exit(1);
}

// 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
$lock = "$cfg/daemon.lock";
if (!file_exists($lock)) {
    echo "✗ no daemon.lock at $lock — is the extension running?\n";
    exit(1);
}

$lockData = json_decode(file_get_contents($lock), true);
$pid = $lockData['pid'] ?? null;

if (!$pid || !posix_kill($pid, 0)) {
    echo "✗ daemon pid $pid not running\n";
    exit(1);
}

// Read environment variables from process
$environPath = "/proc/$pid/environ";
if (!file_exists($environPath)) {
    echo "✗ Cannot access process environment\n";
    exit(1);
}

$envContent = file_get_contents($environPath);
$envLines = explode("\0", $envContent);
$pass = null;
foreach ($envLines as $line) {
    if (strpos($line, 'PERPLEXITY_VAULT_PASSPHRASE=') === 0) {
        $pass = substr($line, strlen('PERPLEXITY_VAULT_PASSPHRASE='));
        break;
    }
}

if (empty($pass)) {
    echo "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env\n";
    exit(1);
}

// 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
$home = getenv('HOME');
$npxDir = "$home/.npm/_npx";
$dist = null;

// Find the dist directory
$iterator = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($npxDir));
foreach ($iterator as $file) {
    if (strpos($file->getPathname(), 'perplexity-user-mcp/dist') !== false && is_dir($file->getPathname())) {
        $dist = $file->getPathname();
        break;
    }
}

if (empty($dist)) {
    // Try to populate npx cache
    exec("npx -y perplexity-user-mcp --version >/dev/null 2>&1", $output, $result);
    
    // Search again
    $iterator = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($npxDir));
    foreach ($iterator as $file) {
        if (strpos($file->getPathname(), 'perplexity-user-mcp/dist') !== false && is_dir($file->getPathname())) {
            $dist = $file->getPathname();
            break;
        }
    }
}

// 4. inject
$env = [
    'PERPLEXITY_VAULT_PASSPHRASE' => $pass,
    'PERPLEXITY_CONFIG_DIR' => $cfg,
    'PERPLEXITY_PROFILE' => $profile,
    'PPLX_DIST' => $dist
];

$cmd = "node \"$here/pplx-inject.mjs\" " . escapeshellarg($cookieFile);
foreach ($env as $key => $value) {
    $cmd = "$key=" . escapeshellarg($value) . " $cmd";
}

exec($cmd, $injectOutput, $injectResult);
if ($injectResult !== 0) {
    echo "✗ Failed to inject cookie\n";
    exit(1);
}

// 5. trigger daemon reinit
$reinitFile = "$cfg/profiles/$profile/.reinit";
if (!is_dir(dirname($reinitFile))) {
    mkdir(dirname($reinitFile), 0755, true);
}
file_put_contents($reinitFile, time());
echo "→ reinit triggered, waiting for daemon...\n";

// 6. verify
$statusFile = "$cfg/profiles/$profile/daemon-status.json";
for ($i = 1; $i <= 20; $i++) {
    sleep(1.5);
    
    $auth = '';
    $tier = '';
    
    if (file_exists($statusFile)) {
        $statusData = json_decode(file_get_contents($statusFile), true);
        $auth = $statusData['authenticated'] ?? '';
        $tier = $statusData['tier'] ?? '';
    }
    
    if ($auth === true) {
        echo "✅ authenticated — tier: $tier\n";
        exit(0);
    }
}

echo "⚠️  not authenticated yet. Check: tail -20 $cfg/daemon.log\n";
exit(1);
?>
