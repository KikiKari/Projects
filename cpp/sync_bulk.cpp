// abstraction-provenance: {"artifact_sha256": "2f82bcf5f71dd98604863cfeeedd6a817afb4af239bb3fb43d85309d4c0079b1", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "cpp"}
// sync_bulk.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <filesystem>
#include <iostream>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

namespace fs = std::filesystem;

// Konstanten
static const fs::path CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
static const fs::path GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";

// Log-Ausgabe
static void log(const std::string& msg, const std::string& level = "INFO") {
    std::cout << "[" << level << "] " << msg << std::endl;
}

// Prueft, ob ein Skill gueltig ist (SKILL.md vorhanden)
static bool validate_skill(const fs::path& skill_path) {
    std::error_code ec;
    return fs::is_regular_file(skill_path / "SKILL.md", ec);
}

// Kopiert ein Verzeichnis rekursiv; .git kann ausgelassen werden
static bool copy_tree(const fs::path& src, const fs::path& dst, bool skip_git) {
    std::error_code ec;
    fs::create_directories(dst, ec);
    if (ec) return false;

    auto opts = fs::directory_options::skip_permission_denied;
    auto it = fs::recursive_directory_iterator(src, opts, ec);
    if (ec) return false;
    const auto end = fs::recursive_directory_iterator();

    while (it != end) {
        const fs::path p = it->path();

        if (skip_git) {
            bool in_git = false;
            for (const auto& part : p) {
                if (part == ".git") { in_git = true; break; }
            }
            if (in_git) {
                std::error_code ec2;
                if (it->is_directory(ec2)) it.disable_recursion_pending();
                it.increment(ec);
                if (ec) return false;
                continue;
            }
        }

        fs::path rel = fs::relative(p, src, ec);
        if (ec) return false;
        fs::path target = dst / rel;

        std::error_code ec2;
        if (it->is_directory(ec2)) {
            fs::create_directories(target, ec);
            if (ec) return false;
        } else if (it->is_regular_file(ec2)) {
            fs::create_directories(target.parent_path(), ec);
            if (ec) return false;
            fs::copy_file(p, target, fs::copy_options::overwrite_existing, ec);
            if (ec) return false;
        }

        it.increment(ec);
        if (ec) return false;
    }
    return true;
}

// Synchronisiert einen Skill von ClawHub nach Git
static bool sync_to_git(const std::string& skill, bool dry_run) {
    fs::path src = CLAWHUB_DIR / skill;
    fs::path dst = GIT_DIR / skill;

    if (dry_run) {
        log("DRY-RUN: " + src.string() + " -> " + dst.string());
        return true;
    }

    std::error_code ec;
    fs::create_directories(GIT_DIR, ec);
    if (ec) {
        log("Fehler beim Anlegen von " + GIT_DIR.string() + ": " + ec.message(), "ERROR");
        return false;
    }
    return copy_tree(src, dst, true);
}

// Synchronisiert einen Skill von Git nach ClawHub
static bool sync_to_clawhub(const std::string& skill, bool dry_run) {
    fs::path src = GIT_DIR / skill;
    fs::path dst = CLAWHUB_DIR / skill;

    if (dry_run) {
        log("DRY-RUN: " + src.string() + " -> " + dst.string());
        return true;
    }

    std::error_code ec;
    fs::create_directories(CLAWHUB_DIR, ec);
    if (ec) {
        log("Fehler beim Anlegen von " + CLAWHUB_DIR.string() + ": " + ec.message(), "ERROR");
        return false;
    }
    return copy_tree(src, dst, true);
}

// Ermittelt die groesste mtime (in Sekunden) aller Dateien unterhalb von dir
static double max_mtime(const fs::path& dir, bool skip_git) {
    double best = 0.0;
    bool found = false;

    std::error_code ec;
    auto opts = fs::directory_options::skip_permission_denied;
    auto it = fs::recursive_directory_iterator(dir, opts, ec);
    if (ec) throw std::runtime_error(ec.message());
    const auto end = fs::recursive_directory_iterator();

    while (it != end) {
        const fs::path p = it->path();

        if (skip_git && p.string().find(".git") != std::string::npos) {
            std::error_code ec2;
            if (it->is_directory(ec2)) it.disable_recursion_pending();
            it.increment(ec);
            if (ec) throw std::runtime_error(ec.message());
            continue;
        }

        std::error_code ec2;
        if (it->is_regular_file(ec2)) {
            auto t = fs::last_write_time(p, ec);
            if (ec) throw std::runtime_error(ec.message());
            double secs = std::chrono::duration<double>(t.time_since_epoch()).count();
            if (!found || secs > best) {
                best = secs;
                found = true;
            }
        }

        it.increment(ec);
        if (ec) throw std::runtime_error(ec.message());
    }

    if (!found) {
        throw std::runtime_error("keine Dateien in " + dir.string());
    }
    return best;
}

// Synchronisiert alle Skills
static void sync_all_skills(bool dry_run = true) {
    // Alle Skills finden
    std::set<std::string> all_skills;
    std::error_code ec;

    if (fs::exists(CLAWHUB_DIR, ec)) {
        std::error_code ec2;
        for (const auto& d : fs::directory_iterator(CLAWHUB_DIR, ec2)) {
            std::error_code ec3;
            if (d.is_directory(ec3)) {
                std::string name = d.path().filename().string();
                if (!name.empty() && name[0] != '.') all_skills.insert(name);
            }
        }
    }
    if (fs::exists(GIT_DIR, ec)) {
        std::error_code ec2;
        for (const auto& d : fs::directory_iterator(GIT_DIR, ec2)) {
            std::error_code ec3;
            if (d.is_directory(ec3)) {
                std::string name = d.path().filename().string();
                if (!name.empty() && name[0] != '.') all_skills.insert(name);
            }
        }
    }

    log("Bulk Sync: " + std::to_string(all_skills.size()) + " Skills gefunden");

    std::vector<std::string> synced;
    std::vector<std::string> skipped;
    std::vector<std::string> failed;

    for (const auto& skill : all_skills) {
        fs::path clawhub_path = CLAWHUB_DIR / skill;
        fs::path git_path = GIT_DIR / skill;

        try {
            std::error_code ec1, ec2;
            bool clawhub_exists = fs::exists(clawhub_path, ec1);
            bool git_exists = fs::exists(git_path, ec2);

            // Nur in ClawHub -> zu Git
            if (clawhub_exists && !git_exists) {
                if (validate_skill(clawhub_path)) {
                    log("Syncing " + skill + " to Git...");
                    if (sync_to_git(skill, dry_run)) {
                        synced.push_back(skill + " \u2192 Git");
                    } else {
                        failed.push_back(skill);
                    }
                } else {
                    skipped.push_back(skill + " (validation failed)");
                }
            }
            // Nur in Git -> zu ClawHub
            else if (git_exists && !clawhub_exists) {
                if (validate_skill(git_path)) {
                    log("Syncing " + skill + " to ClawHub...");
                    if (sync_to_clawhub(skill, dry_run)) {
                        synced.push_back(skill + " \u2192 ClawHub");
                    } else {
                        failed.push_back(skill);
                    }
                } else {
                    skipped.push_back(skill + " (validation failed)");
                }
            }
            // In beiden - pruefe ob Update noetig
            else if (clawhub_exists && git_exists) {
                // Vereinfachte Pruefung
                double clawhub_mtime = max_mtime(clawhub_path, false);
                double git_mtime = max_mtime(git_path, true);

                if (std::fabs(clawhub_mtime - git_mtime) > 60) {
                    if (clawhub_mtime > git_mtime) {
                        log("Updating " + skill + " in Git...");
                        if (sync_to_git(skill, dry_run)) {
                            synced.push_back(skill + " \u2192 Git (update)");
                        } else {
                            failed.push_back(skill);
                        }
                    } else {
                        log("Updating " + skill + " in ClawHub...");
                        if (sync_to_clawhub(skill, dry_run)) {
                            synced.push_back(skill + " \u2192 ClawHub (update)");
                        } else {
                            failed.push_back(skill);
                        }
                    }
                } else {
                    skipped.push_back(skill + " (already synced)");
                }
            }
        } catch (const std::exception& e) {
            log("Error processing " + skill + ": " + e.what(), "ERROR");
            failed.push_back(skill);
        }
    }

    // Zusammenfassung
    std::cout << "\n" << std::string(60, '=') << "\n";
    std::cout << "Bulk Sync " << (dry_run ? "DRY-RUN" : "EXECUTED") << " - Zusammenfassung\n";
    std::cout << std::string(60, '=') << "\n";
    std::cout << "\u2705 Synchronisiert: " << synced.size() << "\n";
    for (const auto& item : synced) {
        std::cout << "   - " << item << "\n";
    }
    std::cout << "\n\u23ed\ufe0f  \u00dcbersprungen: " << skipped.size() << "\n";
    if (skipped.size() <= 10) {
        for (const auto& item : skipped) {
            std::cout << "   - " << item << "\n";
        }
    } else {
        std::cout << "   - " << skipped.size()
                  << " Skills (bereits synchron oder Validierung fehlgeschlagen)\n";
    }
    std::cout << "\n\u274c Fehlgeschlagen: " << failed.size() << "\n";
    for (const auto& item : failed) {
        std::cout << "   - " << item << "\n";
    }
    std::cout << std::string(60, '=') << "\n";
}

static void print_usage() {
    std::cout << "usage: sync_bulk [-h] [--dry-run] [--execute]\n"
                 "\n"
                 "Bulk Sync f\u00fcr alle Skills\n"
                 "\n"
                 "options:\n"
                 "  -h, --help  show this help message and exit\n"
                 "  --dry-run   Nur \u00c4nderungen anzeigen\n"
                 "  --execute   Sync ausf\u00fchren\n";
}

// Hauptfunktion
int main(int argc, char** argv) {
    bool dry_run = false;
    bool execute = false;

    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "--dry-run") {
            dry_run = true;
        } else if (arg == "--execute") {
            execute = true;
        } else if (arg == "-h" || arg == "--help") {
            print_usage();
            return 0;
        } else {
            std::cerr << "usage: sync_bulk [-h] [--dry-run] [--execute]\n";
            std::cerr << "sync_bulk: error: unrecognized arguments: " << arg << "\n";
            return 2;
        }
    }

    if (!dry_run && !execute) {
        std::cout << "Bitte --dry-run oder --execute angeben\n";
        return 1;
    }

    sync_all_skills(dry_run);
    return 0;
}
