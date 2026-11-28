// abstraction-provenance: {"artifact_sha256": "430445bbe2f2b272207b446fb7cad888ed8dcad3a2dd4a0561780773ae35928a", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "cpp"}
// sync_agent.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <filesystem>
#include <chrono>
#include <sstream>
#include <iomanip>
#include <stdexcept>
#include <cstdlib>
#include <cstring>
#include <cstdio>

// Forward declarations for external functions (assuming they are implemented elsewhere)
extern void sync_to_git(const std::string& skill_name, bool dry_run);
extern void sync_to_clawhub(const std::string& skill_name, bool dry_run);
extern void log_message(const std::string& message, const std::string& level = "");
extern bool validate_skill(const std::filesystem::path& skill_path);
extern std::string get_file_hash(const std::filesystem::path& file_path);

namespace fs = std::filesystem;

const fs::path CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
const fs::path GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
const fs::path STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";
const fs::path BACKUP_ROOT = "/home/openclaw/.openclaw/workspace/backups/sync_agent";

struct State {
    std::vector<std::map<std::string, std::string>> sync_history;
    std::vector<std::string> pending;
};

State load_state() {
    State state;
    if (fs::exists(STATE_FILE)) {
        std::ifstream file(STATE_FILE);
        if (file.is_open()) {
            // In a real implementation, you would parse JSON here
            // For simplicity, we'll just return an empty state
            file.close();
        }
    }
    return state;
}

void save_state(const State& state) {
    fs::create_directories(STATE_FILE.parent_path());
    std::ofstream file(STATE_FILE);
    if (file.is_open()) {
        // In a real implementation, you would serialize the state to JSON here
        file.close();
    }
}

std::set<std::string> get_all_skills() {
    std::set<std::string> skills;
    
    auto add_skills = [&skills](const fs::path& dir) {
        if (fs::exists(dir) && fs::is_directory(dir)) {
            for (const auto& entry : fs::directory_iterator(dir)) {
                if (entry.is_directory()) {
                    std::string name = entry.path().filename().string();
                    if (!name.empty() && name[0] != '.' && name[0] != '_') {
                        fs::path skill_md = entry.path() / "SKILL.md";
                        if (fs::exists(skill_md)) {
                            skills.insert(name);
                        }
                    }
                }
            }
        }
    };
    
    add_skills(CLAWHUB_DIR);
    add_skills(GIT_DIR);
    
    return skills;
}

void init_git_repo(const fs::path& skill_path, const std::string& skill_name) {
    fs::path git_dir = skill_path / ".git";
    if (!fs::exists(git_dir)) {
        std::filesystem::current_path(skill_path);
        
        // Execute git init
        int result = std::system("git init");
        if (result != 0) {
            throw std::runtime_error("Failed to execute git init");
        }
        
        // Execute git add .
        result = std::system("git add .");
        if (result != 0) {
            throw std::runtime_error("Failed to execute git add");
        }
        
        // Execute git commit
        std::string commit_cmd = "git commit -m \"Initial commit: " + skill_name + " skill\"";
        result = std::system(commit_cmd.c_str());
        if (result != 0) {
            throw std::runtime_error("Failed to execute git commit");
        }
        
        log_message("Git initialized for " + skill_name);
    }
}

std::string getCurrentTimestamp() {
    auto now = std::chrono::system_clock::now();
    auto time_t = std::chrono::system_clock::to_time_t(now);
    
    std::stringstream ss;
    ss << std::put_time(std::localtime(&time_t), "%Y%m%d%H%M%S");
    return ss.str();
}

void backup_skill_dir(const fs::path& skill_path, const std::string& skill_name) {
    if (!fs::exists(skill_path)) {
        return;
    }
    
    std::string timestamp = getCurrentTimestamp();
    fs::path backup_dir = BACKUP_ROOT / timestamp;
    fs::create_directories(backup_dir);
    
    std::string archive_name = skill_name + "_" + timestamp + ".tar.gz";
    fs::path archive_path = backup_dir / archive_name;
    
    // Create tar.gz archive using system command
    std::string cmd = "tar -czf \"" + archive_path.string() + "\" -C \"" + skill_path.string() + "\" .";
    int result = std::system(cmd.c_str());
    
    if (result == 0) {
        log_message("Backup created for " + skill_name + " at " + archive_path.string());
    } else {
        log_message("Failed to create backup for " + skill_name, "ERROR");
    }
}

std::map<std::string, std::string> get_hashes(const fs::path& skill_dir) {
    std::map<std::string, std::string> hashes;
    
    for (const auto& entry : fs::recursive_directory_iterator(skill_dir)) {
        if (entry.is_regular_file()) {
            std::string relative_path = fs::relative(entry.path(), skill_dir).string();
            
            // Ignore .git directories
            if (relative_path.find(".git") == std::string::npos) {
                hashes[relative_path] = get_file_hash(entry.path());
            }
        }
    }
    
    return hashes;
}

bool maps_equal(const std::map<std::string, std::string>& m1, const std::map<std::string, std::string>& m2) {
    if (m1.size() != m2.size()) {
        return false;
    }
    
    for (const auto& pair : m1) {
        auto it = m2.find(pair.first);
        if (it == m2.end() || it->second != pair.second) {
            return false;
        }
    }
    
    return true;
}

std::string sync_skill_bidirectional(const std::string& skill_name, bool dry_run = false) {
    fs::path clawhub_path = CLAWHUB_DIR / skill_name;
    fs::path git_path = GIT_DIR / skill_name;
    
    // Fall 1: Nur in ClawHub → zu Git
    if (fs::exists(clawhub_path) && !fs::exists(git_path)) {
        log_message("NEW in ClawHub: " + skill_name + " → syncing to Git");
        if (!dry_run) {
            backup_skill_dir(clawhub_path, skill_name + "_clawhub");
        }
        sync_to_git(skill_name, dry_run);
        if (!dry_run) {
            init_git_repo(git_path, skill_name);
        }
        return "synced_to_git";
    }
    
    // Fall 2: Nur in Git → zu ClawHub
    else if (fs::exists(git_path) && !fs::exists(clawhub_path)) {
        log_message("NEW in Git: " + skill_name + " → syncing to ClawHub");
        if (!dry_run) {
            backup_skill_dir(git_path, skill_name + "_git");
        }
        sync_to_clawhub(skill_name, dry_run);
        return "synced_to_clawhub";
    }
    
    // Fall 3: In beiden vorhanden → Vergleiche Timestamps
    else if (fs::exists(clawhub_path) && fs::exists(git_path)) {
        // Stelle sicher, dass beide als gültige Skills validiert werden
        if (!validate_skill(clawhub_path)) {
            log_message("Validation failed for ClawHub skill: " + skill_name, "ERROR");
            return "error";
        }
        if (!validate_skill(git_path)) {
            log_message("Validation failed for Git skill: " + skill_name, "ERROR");
            return "error";
        }
        
        // Berechne Hashes für clawhub und git
        auto clawhub_hashes = get_hashes(clawhub_path);
        auto git_hashes = get_hashes(git_path);
        
        if (!maps_equal(clawhub_hashes, git_hashes)) {
            log_message("Content difference detected for: " + skill_name);
            
            // Einfache (aber oft ausreichende) Logik: Wenn clawhub neuer ist, lade hoch.
            auto clawhub_time = fs::last_write_time(clawhub_path);
            auto git_time = fs::last_write_time(git_path);
            
            std::string direction = (clawhub_time >= git_time) ? "to-git" : "to-clawhub";
            log_message("UPDATE: " + skill_name + " → syncing " + direction);
            
            if (!dry_run) {
                backup_skill_dir(clawhub_path, skill_name + "_clawhub");
                backup_skill_dir(git_path, skill_name + "_git");
            }
            
            if (direction == "to-git") {
                sync_to_git(skill_name, dry_run);
                if (!dry_run) {
                    fs::current_path(git_path);
                    
                    // Execute git add .
                    int result = std::system("git add .");
                    if (result != 0) {
                        log_message("Failed to execute git add", "ERROR");
                        return "error";
                    }
                    
                    // Execute git commit
                    std::string timestamp = getCurrentTimestamp();
                    std::string commit_cmd = "git commit -m \"Sync from ClawHub content diff: " + timestamp + "\"";
                    result = std::system(commit_cmd.c_str());
                    if (result != 0) {
                        log_message("Failed to execute git commit", "ERROR");
                        return "error";
                    }
                }
                return "updated_git";
            } else {
                sync_to_clawhub(skill_name, dry_run);
                return "updated_clawhub";
            }
        } else {
            log_message("Content is identical for: " + skill_name);
            return "no_change";
        }
    }
    
    return "no_change";
}

int main(int argc, char* argv[]) {
    bool dry_run = false;
    
    for (int i = 1; i < argc; ++i) {
        if (std::strcmp(argv[i], "--dry-run") == 0) {
            dry_run = true;
            break;
        }
    }
    
    log_message("=== ClawHub ↔ Git Sync Agent gestartet ===");
    
    State state = load_state();
    auto all_skills = get_all_skills();
    log_message("Gefundene Skills: " + std::to_string(all_skills.size()));
    
    std::map<std::string, std::vector<std::string>> results = {
        {"synced_to_git", {}},
        {"synced_to_clawhub", {}},
        {"updated_git", {}},
        {"updated_clawhub", {}},
        {"no_change", {}},
        {"errors", {}}
    };
    
    for (const auto& skill : all_skills) {
        try {
            std::string result = sync_skill_bidirectional(skill, dry_run);
            results[result].push_back(skill);
        } catch (const std::exception& e) {
            log_message("ERROR syncing " + skill + ": " + e.what(), "ERROR");
            results["errors"].push_back(skill);
        }
    }
    
    // Zusammenfassung
    log_message("\n=== SYNC ZUSAMMENFASSUNG ===");
    log_message("Neu in Git: " + std::to_string(results["synced_to_git"].size()) + " - ");
    for (const auto& skill : results["synced_to_git"]) {
        log_message("  " + skill);
    }
    
    log_message("Neu in ClawHub: " + std::to_string(results["synced_to_clawhub"].size()) + " - ");
    for (const auto& skill : results["synced_to_clawhub"]) {
        log_message("  " + skill);
    }
    
    log_message("Git aktualisiert: " + std::to_string(results["updated_git"].size()) + " - ");
    for (const auto& skill : results["updated_git"]) {
        log_message("  " + skill);
    }
    
    log_message("ClawHub aktualisiert: " + std::to_string(results["updated_clawhub"].size()) + " - ");
    for (const auto& skill : results["updated_clawhub"]) {
        log_message("  " + skill);
    }
    
    log_message("Keine Änderung: " + std::to_string(results["no_change"].size()));
    log_message("Fehler: " + std::to_string(results["errors"].size()) + " - ");
    for (const auto& skill : results["errors"]) {
        log_message("  " + skill);
    }
    
    // Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
    if (!dry_run) {
        // In a real implementation, you would update the state history here
        save_state(state);
    }
    
    log_message("=== Sync Agent beendet ===\n");
    
    return 0;
}
