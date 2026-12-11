<?php
// abstraction-provenance: {"artifact_sha256": "3e14065a589bf6a84a4049832db7557dcfa98a869194a5843f9dc6d7d014ccbb", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "php"}
// sync_clawhub_git.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py
/**
 * Bidirektionale ClawHub ↔ Git Synchronisation
 */

// Konfiguration
const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';
const BACKUP_DIR = '/home/openclaw/.openclaw/workspace/backups/sync';
const LOG_FILE = '/home/openclaw/.openclaw/workspace/logs/sync-agent.log';

// Verzeichnis anlegen (entspricht mkdir(parents=True, exist_ok=True))
function ensure_dir(string $dir): void
{
    if (!is_dir($dir)) {
        mkdir($dir, 0777, true);
    }
}

// Logging
function log_msg(string $message, string $level = 'INFO'): void
{
    $timestamp = date('Y-m-d H:i:s');
    $entry = "[{$timestamp}] [{$level}] {$message}";
    echo $entry . PHP_EOL;
    file_put_contents(LOG_FILE, $entry . "\n", FILE_APPEND);
}

// Rekursives Löschen eines Verzeichnisses (entspricht shutil.rmtree)
function remove_tree(string $dir): void
{
    if (is_link($dir) || is_file($dir)) {
        if (!unlink($dir)) {
            throw new RuntimeException("Cannot delete {$dir}");
        }
        return;
    }
    if (!is_dir($dir)) {
        return;
    }
    $items = scandir($dir);
    if ($items === false) {
        throw new RuntimeException("Cannot read directory {$dir}");
    }
    foreach ($items as $item) {
        if ($item === '.' || $item === '..') {
            continue;
        }
        remove_tree($dir . '/' . $item);
    }
    if (!rmdir($dir)) {
        throw new RuntimeException("Cannot remove directory {$dir}");
    }
}

// Rekursives Kopieren (entspricht shutil.copytree mit dirs_exist_ok=True)
function copy_tree(string $src, string $dst, array $ignore = []): void
{
    if (!is_dir($src)) {
        throw new RuntimeException("Source is not a directory: {$src}");
    }
    if (!is_dir($dst)) {
        if (!mkdir($dst, 0777, true) && !is_dir($dst)) {
            throw new RuntimeException("Cannot create directory {$dst}");
        }
    }
    $items = scandir($src);
    if ($items === false) {
        throw new RuntimeException("Cannot read directory {$src}");
    }
    foreach ($items as $item) {
        if ($item === '.' || $item === '..') {
            continue;
        }
        if (in_array($item, $ignore, true)) {
            continue;
        }
        $s = $src . '/' . $item;
        $d = $dst . '/' . $item;
        if (is_dir($s)) {
            copy_tree($s, $d, $ignore);
        } else {
            if (!copy($s, $d)) {
                throw new RuntimeException("Cannot copy {$s} to {$d}");
            }
        }
    }
}

// Validierung
function validate_skill(string $skill_dir): bool
{
    // Prüft Skill-Struktur - SKILL.md required, scripts/ optional
    if (!file_exists($skill_dir . '/SKILL.md')) {
        log_msg('Validation failed: ' . basename($skill_dir) . ' missing SKILL.md', 'ERROR');
        return false;
    }
    return true;
}

// Backup
function create_backup(string $source, string $skill_name): bool
{
    // Erstellt Backup eines Skills
    $timestamp = date('Ymd_His');
    $backup_path = BACKUP_DIR . '/' . $skill_name . '_' . $timestamp;

    // Backup verzeichnis löschen falls es existiert
    if (file_exists($backup_path)) {
        try {
            remove_tree($backup_path);
            log_msg("Removed existing backup: {$backup_path}");
        } catch (Throwable $e) {
            log_msg("Failed to remove existing backup {$backup_path}: " . $e->getMessage(), 'ERROR');
            return false;
        }
    }

    try {
        copy_tree($source, $backup_path);
        log_msg("Backup created: {$backup_path}");
        return true;
    } catch (Throwable $e) {
        log_msg('Backup failed: ' . $e->getMessage(), 'ERROR');
        return false;
    }
}

// Hash-Vergleich
function get_file_hash(string $file_path): string
{
    // SHA256-Hash einer Datei
    $ctx = hash_init('sha256');
    $f = fopen($file_path, 'rb');
    if ($f === false) {
        throw new RuntimeException("Cannot open file: {$file_path}");
    }
    while (!feof($f)) {
        $chunk = fread($f, 4096);
        if ($chunk === false || $chunk === '') {
            break;
        }
        hash_update($ctx, $chunk);
    }
    fclose($f);
    return hash_final($ctx);
}

// Relativer Pfad eines Verzeichnisses bezogen auf die Basis (entspricht Path.relative_to)
function relative_path(string $root, string $base): string
{
    if ($root === $base) {
        return '.';
    }
    $prefix = rtrim($base, '/') . '/';
    if (strpos($root, $prefix) === 0) {
        return substr($root, strlen($prefix));
    }
    return $root;
}

// Sammelt alle Dateien rekursiv (entspricht os.walk ohne Symlink-Verfolgung)
function collect_files(string $dir): array
{
    $files = [];
    $items = scandir($dir);
    if ($items === false) {
        return $files;
    }
    foreach ($items as $item) {
        if ($item === '.' || $item === '..') {
            continue;
        }
        $path = $dir . '/' . $item;
        if (is_dir($path)) {
            if (is_link($path)) {
                continue;
            }
            $files = array_merge($files, collect_files($path));
        } else {
            $files[] = $path;
        }
    }
    return $files;
}

// Änderungen zwischen Quelle und Ziel ermitteln
function detect_changes(string $source, string $target): array
{
    $changes = [];
    foreach (collect_files($source) as $src_file) {
        $rel_dir = relative_path(dirname($src_file), $source);
        $rel = $rel_dir . '/' . basename($src_file);
        $tgt_file = $target . '/' . $rel;

        // Vergleich
        if (!file_exists($tgt_file)) {
            $changes[] = "ADD {$rel}";
        } elseif (get_file_hash($src_file) !== get_file_hash($tgt_file)) {
            $changes[] = "UPDATE {$rel}";
        }
    }
    return $changes;
}

// Sync Richtung ClawHub → Git
function sync_to_git(string $skill_name, bool $dry_run = true): bool
{
    // Synchronisiert ClawHub Skill zu Git
    $source = CLAWHUB_DIR . '/' . $skill_name;
    $target = GIT_DIR . '/' . $skill_name;

    if (!validate_skill($source)) {
        return false;
    }

    // Backup vor Änderungen (nur wenn target existiert)
    if (!$dry_run && file_exists($target)) {
        create_backup($target, $skill_name);
    }

    // Änderungen erkennen
    $changes = detect_changes($source, $target);

    // Dry-Run Report
    if ($dry_run) {
        log_msg("DRY-RUN: {$skill_name} - " . count($changes) . ' changes');
        foreach ($changes as $change) {
            log_msg("  {$change}");
        }
        return true;
    }

    // Echte Synchronisation
    log_msg("SYNC: {$skill_name} - Applying " . count($changes) . ' changes');
    copy_tree($source, $target, ['.git']);
    log_msg("SYNC: {$skill_name} - Complete");
    return true;
}

// Sync Richtung Git → ClawHub
function sync_to_clawhub(string $skill_name, bool $dry_run = true): bool
{
    // Synchronisiert Git Skill zu ClawHub
    $source = GIT_DIR . '/' . $skill_name;
    $target = CLAWHUB_DIR . '/' . $skill_name;

    if (!validate_skill($source)) {
        return false;
    }

    // Backup vor Änderungen (nur wenn target existiert)
    if (!$dry_run && file_exists($target)) {
        create_backup($target, $skill_name);
    }

    // Änderungen erkennen (gleiche Logik wie oben)
    $changes = detect_changes($source, $target);

    // Dry-Run Report
    if ($dry_run) {
        log_msg("DRY-RUN: {$skill_name} - " . count($changes) . ' changes');
        foreach ($changes as $change) {
            log_msg("  {$change}");
        }
        return true;
    }

    // Echte Synchronisation
    log_msg("SYNC: {$skill_name} - Applying " . count($changes) . ' changes');
    copy_tree($source, $target, ['.git']);
    log_msg("SYNC: {$skill_name} - Complete");
    return true;
}

// Kommandozeilenargumente parsen
function parse_args(array $argv): array
{
    $args = [
        'skill' => null,
        'direction' => null,
        'dry-run' => false,
        'force' => false,
    ];

    $i = 1;
    $n = count($argv);
    while ($i < $n) {
        $arg = $argv[$i];

        if ($arg === '--skill' || $arg === '--direction') {
            if ($i + 1 >= $n) {
                fwrite(STDERR, "error: argument {$arg}: expected one argument\n");
                exit(2);
            }
            $args[substr($arg, 2)] = $argv[$i + 1];
            $i += 2;
            continue;
        }

        if (strpos($arg, '--skill=') === 0) {
            $args['skill'] = substr($arg, strlen('--skill='));
            $i++;
            continue;
        }

        if (strpos($arg, '--direction=') === 0) {
            $args['direction'] = substr($arg, strlen('--direction='));
            $i++;
            continue;
        }

        if ($arg === '--dry-run') {
            $args['dry-run'] = true;
            $i++;
            continue;
        }

        if ($arg === '--force') {
            $args['force'] = true;
            $i++;
            continue;
        }

        if ($arg === '-h' || $arg === '--help') {
            fwrite(STDOUT, "usage: sync_clawhub_git.php --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]\n");
            fwrite(STDOUT, "\nBidirektionaler Sync ClawHub ↔ Git\n");
            exit(0);
        }

        fwrite(STDERR, "error: unrecognized arguments: {$arg}\n");
        exit(2);
    }

    if ($args['skill'] === null) {
        fwrite(STDERR, "error: the following arguments are required: --skill\n");
        exit(2);
    }

    if ($args['direction'] === null) {
        fwrite(STDERR, "error: the following arguments are required: --direction\n");
        exit(2);
    }

    if (!in_array($args['direction'], ['to-git', 'to-clawhub'], true)) {
        fwrite(STDERR, "error: argument --direction: invalid choice: '{$args['direction']}' (choose from 'to-git', 'to-clawhub')\n");
        exit(2);
    }

    return $args;
}

// Hauptfunktion
function main(array $argv): void
{
    $args = parse_args($argv);

    log_msg("Starting sync: {$args['skill']} ({$args['direction']})");

    if ($args['direction'] === 'to-git') {
        $success = sync_to_git($args['skill'], $args['dry-run']);
    } else {
        $success = sync_to_clawhub($args['skill'], $args['dry-run']);
    }

    if (!$success) {
        log_msg('Sync failed', 'ERROR');
        exit(1);
    }

    log_msg('Sync completed');
}

// Erstelle Verzeichnisse
ensure_dir(GIT_DIR);
ensure_dir(BACKUP_DIR);
ensure_dir(dirname(LOG_FILE));

main($argv);
