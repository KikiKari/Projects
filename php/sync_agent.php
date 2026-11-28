<?php
// abstraction-provenance: {"artifact_sha256": "4bf10b5c8015d151c246f0e85eaf92f489dadfe3a99a2c6dba77507ddfb20766", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "php"}
// sync_agent.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
/**
 * Permanenter ClawHub ↔ Git Sync Agent
 * Multi-Node fähig, stündliche Ausführung
 */

// Include sync functions
require_once '/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.php';

const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';
const STATE_FILE = '/home/openclaw/.openclaw/workspace/db/sync_state.json';

// Root directory for backups
const BACKUP_ROOT = '/home/openclaw/.openclaw/workspace/backups/sync_agent';

function load_state() {
    /** Lädt den Sync-State */
    if (file_exists(STATE_FILE)) {
        $content = file_get_contents(STATE_FILE);
        return json_decode($content, true);
    }
    return ["sync_history" => [], "pending" => []];
}

function save_state($state) {
    /** Speichert den Sync-State */
    $dir = dirname(STATE_FILE);
    if (!is_dir($dir)) {
        mkdir($dir, 0755, true);
    }
    file_put_contents(STATE_FILE, json_encode($state, JSON_PRETTY_PRINT));
}

function get_all_skills() {
    /** Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen. */
    $clawhub_skills = [];
    $git_skills = [];
    
    // Get ClawHub skills
    if (is_dir(CLAWHUB_DIR)) {
        $iterator = new DirectoryIterator(CLAWHUB_DIR);
        foreach ($iterator as $fileinfo) {
            if ($fileinfo->isDir() && !$fileinfo->isDot() && 
                !str_starts_with($fileinfo->getFilename(), '.') && 
                !str_starts_with($fileinfo->getFilename(), '_') &&
                file_exists($fileinfo->getPathname() . '/SKILL.md')) {
                $clawhub_skills[] = $fileinfo->getFilename();
            }
        }
    }
    
    // Get Git skills
    if (is_dir(GIT_DIR)) {
        $iterator = new DirectoryIterator(GIT_DIR);
        foreach ($iterator as $fileinfo) {
            if ($fileinfo->isDir() && !$fileinfo->isDot() && 
                !str_starts_with($fileinfo->getFilename(), '.') && 
                !str_starts_with($fileinfo->getFilename(), '_') &&
                file_exists($fileinfo->getPathname() . '/SKILL.md')) {
                $git_skills[] = $fileinfo->getFilename();
            }
        }
    }
    
    return array_unique(array_merge($clawhub_skills, $git_skills));
}

function init_git_repo($skill_path, $skill_name) {
    /** Initialisiert Git-Repo wenn nötig */
    $git_dir = $skill_path . '/.git';
    if (!is_dir($git_dir)) {
        $cwd = getcwd();
        chdir($skill_path);
        exec('git init', $output, $return_var);
        exec('git add .', $output, $return_var);
        exec('git commit -m "Initial commit: ' . $skill_name . ' skill"', $output, $return_var);
        chdir($cwd);
        log_message("Git initialized for " . $skill_name);
    }
}

function backup_skill_dir($skill_path, $skill_name) {
    /** Creates a timestamped tar.gz backup of a skill directory. */
    if (!is_dir($skill_path)) {
        return;
    }
    $timestamp = date('YmdHis');
    $backup_dir = BACKUP_ROOT . '/' . $timestamp;
    if (!is_dir($backup_dir)) {
        mkdir($backup_dir, 0755, true);
    }
    $archive_name = $skill_name . '_' . $timestamp . '.tar.gz';
    $archive_path = $backup_dir . '/' . $archive_name;
    
    // Create tar.gz using system command
    $cwd = getcwd();
    chdir(dirname($skill_path));
    $skill_basename = basename($skill_path);
    exec('tar -czf ' . escapeshellarg($archive_path) . ' ' . escapeshellarg($skill_basename), $output, $return_var);
    chdir($cwd);
    
    log_message("Backup created for " . $skill_name . " at " . $archive_path);
}

function sync_skill_bidirectional($skill_name, $dry_run = false) {
    /** Bidirektionale Synchronisation eines Skills */
    $clawhub_path = CLAWHUB_DIR . '/' . $skill_name;
    $git_path = GIT_DIR . '/' . $skill_name;

    // Fall 1: Nur in ClawHub → zu Git
    if (is_dir($clawhub_path) && !is_dir($git_path)) {
        log_message("NEW in ClawHub: " . $skill_name . " → syncing to Git");
        if (!$dry_run) {
            backup_skill_dir($clawhub_path, $skill_name . "_clawhub");
        }
        if (sync_to_git($skill_name, $dry_run)) {
            if (!$dry_run) {
                init_git_repo($git_path, $skill_name);
            }
            return "synced_to_git";
        }

    // Fall 2: Nur in Git → zu ClawHub
    } elseif (is_dir($git_path) && !is_dir($clawhub_path)) {
        log_message("NEW in Git: " . $skill_name . " → syncing to ClawHub");
        if (!$dry_run) {
            backup_skill_dir($git_path, $skill_name . "_git");
        }
        if (sync_to_clawhub($skill_name, $dry_run)) {
            return "synced_to_clawhub";
        }

    // Fall 3: In beiden vorhanden → Vergleiche Timestamps
    } elseif (is_dir($clawhub_path) && is_dir($git_path)) {
        // --- MODIFIZIERTE LOGIK: Robusterer Datei-Hash-Vergleich ---

        // Stelle sicher, dass beide als gültige Skills validiert werden
        if (!validate_skill($clawhub_path)) {
            log_message("Validation failed for ClawHub skill: " . $skill_name, "ERROR");
            return "error";
        }
        if (!validate_skill($git_path)) {
            log_message("Validation failed for Git skill: " . $skill_name, "ERROR");
            return "error";
        }

        // Berechne Hashes für clawhub und git
        $clawhub_hashes = get_hashes($clawhub_path);
        $git_hashes = get_hashes($git_path);

        if ($clawhub_hashes != $git_hashes) {
            log_message("Content difference detected for: " . $skill_name);

            // Einfache (aber oft ausreichende) Logik: Wenn clawhub neuer ist, lade hoch.
            // Eine detailliertere Strategie (z.B. welche Version von Git übernehmen)
            // könnte hier implementiert werden, falls nötig.
            // Für jetzt: Wenn sie sich unterscheiden, priorisieren wir ClawHub > Git
            // und aktualisieren Git.

            $clawhub_mtime = filemtime($clawhub_path);
            $git_mtime = filemtime($git_path);
            $direction = ($clawhub_mtime >= $git_mtime) ? "to-git" : "to-clawhub";
            log_message("UPDATE: " . $skill_name . " → syncing " . $direction);
            if (!$dry_run) {
                backup_skill_dir($clawhub_path, $skill_name . "_clawhub");
                backup_skill_dir($git_path, $skill_name . "_git");
            }
            $sync_func = ($direction == "to-git") ? "sync_to_git" : "sync_to_clawhub";
            if ($sync_func($skill_name, $dry_run)) {
                if (!$dry_run && $direction == "to-git") {
                    $cwd = getcwd();
                    chdir($git_path);
                    exec('git add .', $output, $return_var);
                    exec('git commit -m "Sync from ClawHub content diff: ' . date('Y-m-d H:i') . '"', $output, $return_var);
                    chdir($cwd);
                }
                return ($direction == "to-git") ? "updated_git" : "updated_clawhub";
            } else {
                log_message("Failed to sync " . $skill_name . " to Git after content diff", "ERROR");
                return "error";
            }
        } else {
            log_message("Content is identical for: " . $skill_name);
            return "no_change";
        }
    }

    return "no_change";
}

// --- Hinzufügen dieser Hilfsfunktion ---
function get_hashes($skill_dir) {
    /** Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner. */
    $hashes = [];
    $iterator = new RecursiveIteratorIterator(
        new RecursiveDirectoryIterator($skill_dir, RecursiveDirectoryIterator::SKIP_DOTS),
        RecursiveIteratorIterator::SELF_FIRST
    );
    
    foreach ($iterator as $file) {
        // Ignoriere .git Verzeichnisse
        if (strpos($file->getPathname(), '/.git/') !== false || 
            strpos($file->getPathname(), '\\.git\\') !== false) {
            continue;
        }
        
        if ($file->isFile()) {
            $relative_path = str_replace($skill_dir . DIRECTORY_SEPARATOR, '', $file->getPathname());
            $hashes[$relative_path] = get_file_hash($file->getPathname());
        }
    }
    return $hashes;
}

function main() {
    /** Hauptfunktion des Sync-Agents */
    global $argv;
    
    $dry_run = in_array('--dry-run', $argv);
    
    log_message("=== ClawHub ↔ Git Sync Agent gestartet ===");

    $state = load_state();
    $all_skills = get_all_skills();
    log_message("Gefundene Skills: " . count($all_skills));

    $results = [
        "synced_to_git" => [],
        "synced_to_clawhub" => [],
        "updated_git" => [],
        "updated_clawhub" => [],
        "no_change" => [],
        "errors" => []
    ];

    foreach (sorted($all_skills) as $skill) {
        try {
            $result = sync_skill_bidirectional($skill, $dry_run);
            $results[$result][] = $skill;
        } catch (Exception $e) {
            log_message("ERROR syncing " . $skill . ": " . $e->getMessage(), "ERROR");
            $results["errors"][] = $skill;
        }
    }

    // Zusammenfassung
    log_message("\n=== SYNC ZUSAMMENFASSUNG ===");
    log_message("Neu in Git: " . count($results['synced_to_git']) . " - " . json_encode($results['synced_to_git']));
    log_message("Neu in ClawHub: " . count($results['synced_to_clawhub']) . " - " . json_encode($results['synced_to_clawhub']));
    log_message("Git aktualisiert: " . count($results['updated_git']) . " - " . json_encode($results['updated_git']));
    log_message("ClawHub aktualisiert: " . count($results['updated_clawhub']) . " - " . json_encode($results['updated_clawhub']));
    log_message("Keine Änderung: " . count($results['no_change']));
    log_message("Fehler: " . count($results['errors']) . " - " . json_encode($results['errors']));

    // Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
    if (!$dry_run) {
        if (!isset($state["sync_history"])) {
            $state["sync_history"] = [];
        }
        $state["sync_history"][] = [
            "timestamp" => date('c'),
            "results" => $results
        ];
        // Nur letzte 100 Einträge behalten
        $state["sync_history"] = array_slice($state["sync_history"], -100);
        save_state($state);
    }

    log_message("=== Sync Agent beendet ===\n");
}

function sorted($array) {
    sort($array);
    return $array;
}

main();
