<?php
// abstraction-provenance: {"artifact_sha256": "692e9bc054f7acd9f4e8dde3af29e911ee50322753a3325df7ba72cbafad6068", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "php"}
// sync_clawhub_git.py — portiert nach php
// Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
// auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
/**
 * Bidirektionale ClawHub ↔ Git Synchronisation
 */

// Konfiguration
// Pfade relativ zu diesem Repository auflösen, damit das Hilfsprogramm sowohl
// im gehosteten Workspace als auch in Umgebungen ohne /workspace-Mount funktioniert.
$WORKSPACE_ROOT = dirname(dirname(realpath(__FILE__)));
$CLAWHUB_DIR = $WORKSPACE_ROOT . '/skills';
$GIT_DIR = $WORKSPACE_ROOT . '/git/skills';
$BACKUP_DIR = $WORKSPACE_ROOT . '/backups/sync';
$LOG_FILE = $WORKSPACE_ROOT . '/logs/sync-agent.log';
$IGNORED_NAMES = ['.git', '.clawhub', 'node_modules', '__pycache__', '.pytest_cache'];
$RESERVED_SKILL_NAMES = ['github-clones', 'skills', 'backups', '.restore', 'git', 'Abstraktionen'];
$PRESERVED_TARGET_NAMES = $IGNORED_NAMES;

// Verzeichnisse erstellen
foreach ([$GIT_DIR, $BACKUP_DIR, dirname($LOG_FILE)] as $directory) {
    if (!is_dir($directory)) {
        mkdir($directory, 0777, true);
    }
}

// Logging
function sync_log($message, $level = 'INFO')
{
    global $LOG_FILE;

    $entry = '[' . date('Y-m-d H:i:s') . '] [' . $level . '] ' . $message;
    echo $entry . PHP_EOL;
    file_put_contents($LOG_FILE, $entry . PHP_EOL, FILE_APPEND);
}

// Validierung
function validate_skill($skill_dir)
{
    global $RESERVED_SKILL_NAMES;

    $skill_name = basename(rtrim($skill_dir, '/'));
    if (in_array($skill_name, $RESERVED_SKILL_NAMES, true)) {
        sync_log("Validation failed: {$skill_name} is reserved and must not be synced as a skill", 'ERROR');
        return false;
    }

    if (!file_exists($skill_dir . '/SKILL.md')) {
        sync_log("Validation failed: {$skill_name} missing SKILL.md", 'ERROR');
        return false;
    }

    return true;
}

function is_ignored_path($path)
{
    global $IGNORED_NAMES;

    $parts = array_filter(explode('/', trim(str_replace('\\', '/', $path), '/')), 'strlen');
    foreach ($parts as $part) {
        if (in_array($part, $IGNORED_NAMES, true)) {
            return true;
        }
    }

    return pathinfo($path, PATHINFO_EXTENSION) === 'pyc';
}

function is_generated_duplicate_path($root, $rel_path)
{
    $parts = array_values(array_filter(explode('/', trim($rel_path, '/')), 'strlen'));
    if (!$parts) {
        return false;
    }

    if ($parts[0] === basename(rtrim($root, '/'))) {
        return true;
    }

    for ($i = 1, $count = count($parts); $i < $count; $i++) {
        if ($parts[$i] === $parts[$i - 1]) {
            return true;
        }
    }

    return false;
}

/**
 * Yield files that should participate in sync comparisons.
 */
function walk_sync_files($root, $current, $rel_root = '')
{
    global $IGNORED_NAMES;

    $entries = @scandir($current);
    if ($entries === false) {
        return;
    }

    $dirs = [];
    $files = [];
    foreach ($entries as $entry) {
        if ($entry === '.' || $entry === '..') {
            continue;
        }

        $path = $current . '/' . $entry;
        if (is_dir($path)) {
            $dirs[] = $entry;
        } else {
            $files[] = $entry;
        }
    }

    $kept_dirs = [];
    foreach ($dirs as $directory) {
        if (in_array($directory, $IGNORED_NAMES, true) || str_starts_with($directory, '__pycache__')) {
            continue;
        }

        $rel_dir = $rel_root === '' ? $directory : $rel_root . '/' . $directory;
        if (is_generated_duplicate_path($root, $rel_dir)) {
            continue;
        }
        $kept_dirs[] = $directory;
    }

    if ($rel_root !== '' && is_ignored_path($rel_root)) {
        return;
    }

    foreach ($files as $file) {
        if (in_array($file, $IGNORED_NAMES, true) || str_ends_with($file, '.pyc')) {
            continue;
        }

        $file_path = $current . '/' . $file;
        $rel_path = $rel_root === '' ? $file : $rel_root . '/' . $file;

        if (is_ignored_path($rel_path)) {
            continue;
        }
        if (is_generated_duplicate_path($root, $rel_path)) {
            continue;
        }
        if ($file === 'SKILL.md' && $rel_path !== 'SKILL.md') {
            continue;
        }
        if (!is_file($file_path)) {
            continue;
        }

        yield [$file_path, $rel_path];
    }

    foreach ($kept_dirs as $directory) {
        $path = $current . '/' . $directory;
        if (is_link($path)) {
            continue;
        }

        $rel_dir = $rel_root === '' ? $directory : $rel_root . '/' . $directory;
        yield from walk_sync_files($root, $path, $rel_dir);
    }
}

function iter_sync_files($root)
{
    yield from walk_sync_files($root, $root);
}

function remove_path($path)
{
    if (is_dir($path) && !is_link($path)) {
        $entries = @scandir($path);
        if ($entries !== false) {
            foreach ($entries as $entry) {
                if ($entry !== '.' && $entry !== '..') {
                    remove_path($path . '/' . $entry);
                }
            }
        }
        return @rmdir($path);
    }

    return @unlink($path);
}

function reset_sync_target($target)
{
    global $PRESERVED_TARGET_NAMES;

    if (!is_dir($target)) {
        mkdir($target, 0777, true);
    }

    $entries = @scandir($target);
    if ($entries === false) {
        return;
    }

    foreach ($entries as $child) {
        if ($child === '.' || $child === '..' || in_array($child, $PRESERVED_TARGET_NAMES, true)) {
            continue;
        }
        remove_path($target . '/' . $child);
    }
}

function copy_file_with_metadata($source, $target)
{
    if (!@copy($source, $target)) {
        return false;
    }

    $stat = @stat($source);
    if ($stat !== false) {
        @chmod($target, $stat['mode'] & 0777);
        @touch($target, $stat['mtime'], $stat['atime']);
    }

    return true;
}

function copy_sync_files($source, $target)
{
    reset_sync_target($target);

    foreach (iter_sync_files($source) as [$src_file, $rel_path]) {
        $dest_file = $target . '/' . $rel_path;
        $parent = dirname($dest_file);
        if (!is_dir($parent)) {
            mkdir($parent, 0777, true);
        }
        copy_file_with_metadata($src_file, $dest_file);
    }
}

function copy_tree_for_backup($source, $target)
{
    global $IGNORED_NAMES;

    if (is_link($source)) {
        return @copy($source, $target);
    }

    if (is_dir($source)) {
        if (!is_dir($target) && !@mkdir($target, 0777, true)) {
            return false;
        }

        $entries = @scandir($source);
        if ($entries === false) {
            return false;
        }

        foreach ($entries as $entry) {
            if ($entry === '.' || $entry === '..') {
                continue;
            }
            if (in_array($entry, $IGNORED_NAMES, true) || str_ends_with($entry, '.pyc')) {
                continue;
            }

            if (!copy_tree_for_backup($source . '/' . $entry, $target . '/' . $entry)) {
                return false;
            }
        }

        return true;
    }

    return copy_file_with_metadata($source, $target);
}

// Backup
function create_backup($source, $skill_name)
{
    global $BACKUP_DIR;

    $timestamp = date('Ymd_His');
    $backup_path = $BACKUP_DIR . '/' . $skill_name . '_' . $timestamp;

    if (file_exists($backup_path)) {
        try {
            if (!remove_path($backup_path)) {
                throw new RuntimeException('Unable to remove existing backup');
            }
            sync_log("Removed existing backup: {$backup_path}");
        } catch (Throwable $e) {
            sync_log("Failed to remove existing backup {$backup_path}: {$e->getMessage()}", 'ERROR');
            return false;
        }
    }

    try {
        if (!copy_tree_for_backup($source, $backup_path)) {
            throw new RuntimeException('Unable to copy backup files');
        }
        sync_log("Backup created: {$backup_path}");
        return true;
    } catch (Throwable $e) {
        sync_log("Backup failed: {$e->getMessage()}", 'ERROR');
        return false;
    }
}

// Hash-Vergleich
function get_file_hash($file_path)
{
    if (!is_file($file_path)) {
        return '';
    }

    try {
        $hash = @hash_file('sha256', $file_path);
        if ($hash === false) {
            throw new RuntimeException('Unable to read file');
        }
        return $hash;
    } catch (Throwable $e) {
        sync_log("Failed to hash {$file_path}: {$e->getMessage()}", 'ERROR');
        return '';
    }
}

function perform_sync($source, $target, $skill_name, $dry_run)
{
    if (!validate_skill($source)) {
        return false;
    }

    if (!$dry_run && file_exists($target)) {
        create_backup($target, $skill_name);
    }

    $changes = [];
    foreach (iter_sync_files($source) as [$src_file, $rel_path]) {
        $tgt_file = $target . '/' . $rel_path;
        if (!file_exists($tgt_file)) {
            $changes[] = "ADD {$rel_path}";
        } elseif (get_file_hash($src_file) !== get_file_hash($tgt_file)) {
            $changes[] = "UPDATE {$rel_path}";
        }
    }

    if ($dry_run) {
        sync_log('DRY-RUN: ' . $skill_name . ' - ' . count($changes) . ' changes');
        foreach ($changes as $change) {
            sync_log('  ' . $change);
        }
        return true;
    }

    sync_log('SYNC: ' . $skill_name . ' - Applying ' . count($changes) . ' changes');
    copy_sync_files($source, $target);
    sync_log("SYNC: {$skill_name} - Complete");
    return true;
}

// Sync Richtung ClawHub → Git
function sync_to_git($skill_name, $dry_run = true)
{
    global $CLAWHUB_DIR, $GIT_DIR;

    return perform_sync(
        $CLAWHUB_DIR . '/' . $skill_name,
        $GIT_DIR . '/' . $skill_name,
        $skill_name,
        $dry_run
    );
}

// Sync Richtung Git → ClawHub
function sync_to_clawhub($skill_name, $dry_run = true)
{
    global $GIT_DIR, $CLAWHUB_DIR;

    return perform_sync(
        $GIT_DIR . '/' . $skill_name,
        $CLAWHUB_DIR . '/' . $skill_name,
        $skill_name,
        $dry_run
    );
}

function print_usage()
{
    $script = basename($_SERVER['argv'][0] ?? 'sync_clawhub_git.php');
    fwrite(STDERR, "usage: {$script} --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]\n");
}

function main()
{
    $skill = null;
    $direction = null;
    $dry_run = false;
    $force = false;
    $argv = $_SERVER['argv'] ?? [];

    for ($i = 1, $count = count($argv); $i < $count; $i++) {
        $arg = $argv[$i];

        if ($arg === '--skill') {
            if (!isset($argv[$i + 1])) {
                print_usage();
                exit(2);
            }
            $skill = $argv[++$i];
        } elseif ($arg === '--direction') {
            if (!isset($argv[$i + 1])) {
                print_usage();
                exit(2);
            }
            $direction = $argv[++$i];
        } elseif ($arg === '--dry-run') {
            $dry_run = true;
        } elseif ($arg === '--force') {
            $force = true;
        } else {
            print_usage();
            exit(2);
        }
    }

    if ($skill === null || $direction === null || !in_array($direction, ['to-git', 'to-clawhub'], true)) {
        print_usage();
        exit(2);
    }

    sync_log("Starting sync: {$skill} ({$direction})");

    if ($direction === 'to-git') {
        $success = sync_to_git($skill, $dry_run);
    } else {
        $success = sync_to_clawhub($skill, $dry_run);
    }

    if (!$success) {
        sync_log('Sync failed', 'ERROR');
        exit(1);
    }

    sync_log('Sync completed');
}

if (isset($_SERVER['SCRIPT_FILENAME']) && realpath($_SERVER['SCRIPT_FILENAME']) === realpath(__FILE__)) {
    main();
}
