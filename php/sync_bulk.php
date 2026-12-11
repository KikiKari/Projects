<?php
// abstraction-provenance: {"artifact_sha256": "5d1e5a006c7ed1575efaaadad1701dfff00e89df18db7705e773586d6a79eb06", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "php"}
// sync_bulk.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py
/**
 * Bulk Sync - Synchronisiert alle Skills
 */

require_once '/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.php';

const CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
const GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';

function rglob_files(string $dir): array
{
    $files = [];
    if (!is_dir($dir)) {
        return $files;
    }
    $iterator = new RecursiveIteratorIterator(
        new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS)
    );
    foreach ($iterator as $file) {
        if ($file->isFile()) {
            $files[] = $file->getPathname();
        }
    }
    return $files;
}

function sync_all_skills(bool $dry_run = true): void
{
    // Alle Skills finden
    $all_skills = [];
    if (is_dir(CLAWHUB_DIR)) {
        foreach (scandir(CLAWHUB_DIR) as $name) {
            if ($name === '.' || $name === '..') {
                continue;
            }
            $path = CLAWHUB_DIR . '/' . $name;
            if (is_dir($path) && !str_starts_with($name, '.')) {
                $all_skills[$name] = true;
            }
        }
    }
    if (is_dir(GIT_DIR)) {
        foreach (scandir(GIT_DIR) as $name) {
            if ($name === '.' || $name === '..') {
                continue;
            }
            $path = GIT_DIR . '/' . $name;
            if (is_dir($path) && !str_starts_with($name, '.')) {
                $all_skills[$name] = true;
            }
        }
    }

    log("Bulk Sync: " . count($all_skills) . " Skills gefunden");

    $results = [
        "synced" => [],
        "skipped" => [],
        "failed" => [],
    ];

    $skills = array_keys($all_skills);
    sort($skills);

    foreach ($skills as $skill) {
        $clawhub_path = CLAWHUB_DIR . '/' . $skill;
        $git_path = GIT_DIR . '/' . $skill;

        try {
            // Nur in ClawHub → zu Git
            if (is_dir($clawhub_path) && !is_dir($git_path)) {
                if (validate_skill($clawhub_path)) {
                    log("Syncing $skill to Git...");
                    if (sync_to_git($skill, $dry_run)) {
                        $results["synced"][] = "$skill → Git";
                    } else {
                        $results["failed"][] = $skill;
                    }
                } else {
                    $results["skipped"][] = "$skill (validation failed)";
                }
            }
            // Nur in Git → zu ClawHub
            elseif (is_dir($git_path) && !is_dir($clawhub_path)) {
                if (validate_skill($git_path)) {
                    log("Syncing $skill to ClawHub...");
                    if (sync_to_clawhub($skill, $dry_run)) {
                        $results["synced"][] = "$skill → ClawHub";
                    } else {
                        $results["failed"][] = $skill;
                    }
                } else {
                    $results["skipped"][] = "$skill (validation failed)";
                }
            }
            // In beiden - prüfe ob Update nötig
            elseif (is_dir($clawhub_path) && is_dir($git_path)) {
                // Vereinfachte Prüfung
                $clawhub_files = rglob_files($clawhub_path);
                if (count($clawhub_files) === 0) {
                    throw new RuntimeException("max() arg is an empty sequence");
                }
                $clawhub_mtime = max(array_map('filemtime', $clawhub_files));

                $git_files = array_filter(
                    rglob_files($git_path),
                    fn($p) => strpos($p, '.git') === false
                );
                if (count($git_files) === 0) {
                    throw new RuntimeException("max() arg is an empty sequence");
                }
                $git_mtime = max(array_map('filemtime', $git_files));

                if (abs($clawhub_mtime - $git_mtime) > 60) {
                    if ($clawhub_mtime > $git_mtime) {
                        log("Updating $skill in Git...");
                        if (sync_to_git($skill, $dry_run)) {
                            $results["synced"][] = "$skill → Git (update)";
                        } else {
                            $results["failed"][] = $skill;
                        }
                    } else {
                        log("Updating $skill in ClawHub...");
                        if (sync_to_clawhub($skill, $dry_run)) {
                            $results["synced"][] = "$skill → ClawHub (update)";
                        } else {
                            $results["failed"][] = $skill;
                        }
                    }
                } else {
                    $results["skipped"][] = "$skill (already synced)";
                }
            }
        } catch (Throwable $e) {
            log("Error processing $skill: " . $e->getMessage(), "ERROR");
            $results["failed"][] = $skill;
        }
    }

    // Zusammenfassung
    echo "\n" . str_repeat("=", 60) . "\n";
    echo "Bulk Sync " . ($dry_run ? "DRY-RUN" : "EXECUTED") . " - Zusammenfassung\n";
    echo str_repeat("=", 60) . "\n";
    echo "✅ Synchronisiert: " . count($results["synced"]) . "\n";
    foreach ($results["synced"] as $item) {
        echo "   - $item\n";
    }
    echo "\n⏭️  Übersprungen: " . count($results["skipped"]) . "\n";
    if (count($results["skipped"]) <= 10) {
        foreach ($results["skipped"] as $item) {
            echo "   - $item\n";
        }
    } else {
        echo "   - " . count($results["skipped"]) . " Skills (bereits synchron oder Validierung fehlgeschlagen)\n";
    }
    echo "\n❌ Fehlgeschlagen: " . count($results["failed"]) . "\n";
    foreach ($results["failed"] as $item) {
        echo "   - $item\n";
    }
    echo str_repeat("=", 60) . "\n";
}

function main(): void
{
    $options = getopt('', ['dry-run', 'execute']);
    $dry_run = isset($options['dry-run']);
    $execute = isset($options['execute']);

    if (!$dry_run && !$execute) {
        echo "Bitte --dry-run oder --execute angeben\n";
        exit(1);
    }

    sync_all_skills($dry_run);
}

main();
