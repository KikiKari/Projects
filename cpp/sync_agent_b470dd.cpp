// abstraction-provenance: {"artifact_sha256": "2734ed886b9420c8d3bdb7e637b49a0242869efc8622476e65c9a0dd4f5eacd0", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "cpp"}
// sync_agent.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <set>
#include <map>
#include <filesystem>
#include <chrono>
#include <sstream>
#include <algorithm>
#include <exception>
#include <memory>
#include <cstdio>
#include <cstdlib>

// Forward declarations for imported functions
namespace sync_clawhub_git {
    extern bool sync_to_git(const std::string& skill_name, bool dry_run);
    extern bool sync_to_clawhub(const std::string& skill_name, bool dry_run);
    extern void log(const std::string& message, const std::string& level = "INFO");
    extern bool validate_skill(const std::filesystem::path& skill_path);
    extern std::string get_file_hash(const std::filesystem::path& file_path);
    extern std::vector<std::pair<std::filesystem::path, std::filesystem::path>> iter_sync_files(const std::filesystem::path& skill_dir);
    extern const std::set<std::string> RESERVED_SKILL_NAMES;
}

using namespace std::filesystem;

const path CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
const path GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
const path STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";

struct SyncState {
    std::vector<std::map<std::string, std::vector<std::string>>> sync_history;
    std::vector<std::string> pending;
};

std::map<std::string, std::vector<std::string>> load_state() {
    std::map<std::string, std::vector<std::string>> state;
    if (exists(STATE_FILE)) {
        std::ifstream file(STATE_FILE);
        if (file.is_open()) {
            // Simplified JSON parsing - in real implementation you'd use a proper JSON library
            // This is just placeholder logic
            state["sync_history"] = std::vector<std::string>();
            state["pending"] = std::vector<std::string>();
        }
    }
    return state;
}

void save_state(const std::map<std::string, std::vector<std::string>>& state) {
    // Ensure the parent directory exists
    create_directories(STATE_FILE.parent_path());
    
    std::ofstream file(STATE_FILE);
    if (file.is_open()) {
        // Simplified JSON writing - in real implementation you'd use a proper JSON library
        file << "{\n";
        file << "  \"sync_history\": [],\n";
        file << "  \"pending\": []\n";
        file << "}\n";
    }
}

std::set<std::string> get_all_skills() {
    std::set<std::string> skills;
    
    // Get ClawHub skills
    if (exists(CLAWHUB_DIR)) {
        for (const auto& entry : directory_iterator(CLAWHUB_DIR)) {
            if (entry.is_directory() && 
                !entry.path().filename().string().starts_with(".") &&
                sync_clawhub_git::RESERVED_SKILL_NAMES.find(entry.path().filename().string()) == 
                sync_clawhub_git::RESERVED_SKILL_NAMES.end()) {
                
                path skill_md = entry.path() / "SKILL.md";
                if (exists(skill_md)) {
                    skills.insert(entry.path().filename().string());
                }
            }
        }
    }
    
    // Get Git skills
    if (exists(GIT_DIR)) {
        for (const auto& entry : directory_iterator(GIT_DIR)) {
            if (entry.is_directory() && 
                !entry.path().filename().string().starts_with(".") &&
                sync_clawhub_git::RESERVED_SKILL_NAMES.find(entry.path().filename().string()) == 
                sync_clawhub_git::RESERVED_SKILL_NAMES.end()) {
                
                path skill_md = entry.path() / "SKILL.md";
                if (exists(skill_md)) {
                    skills.insert(entry.path().filename().string());
                }
            }
        }
    }
    
    return skills;
}

void init_git_repo(const path& skill_path, const std::string& skill_name) {
    path git_dir = skill_path / ".git";
    if (!exists(git_dir)) {
        current_path(skill_path);
        
        // Run git init
        int result = std::system("git init > /dev/null 2>&1");
        
        // Run git add .
        result = std::system("git add . > /dev/null 2>&1");
        
        // Run git commit
        std::string commit_cmd = "git commit -m \"Initial commit: " + skill_name + " skill\" > /dev/null 2>&1";
        result = std::system(commit_cmd.c_str());
        
        sync_clawhub_git::log("Git initialized for " + skill_name);
    }
}

std::map<std::string, std::string> get_hashes(const path& skill_dir) {
    std::map<std::string, std::string> hashes;
    auto files = sync_clawhub_git::iter_sync_files(skill_dir);
    
    for (const auto& [file_path, rel_path] : files) {
        hashes[rel_path.string()] = sync_clawhub_git::get_file_hash(file_path);
    }
    
    return hashes;
}

std::vector<std::string> preview_changes(const path& source_dir, const path& target_dir) {
    std::vector<std::string> changes;
    auto files = sync_clawhub_git::iter_sync_files(source_dir);
    
    for (const auto& [src_file, rel_path] : files) {
        path tgt_file = target_dir / rel_path;
        if (!exists(tgt_file)) {
            changes.push_back("ADD " + rel_path.string());
        } else {
            std::string src_hash = sync_clawhub_git::get_file_hash(src_file);
            std::string tgt_hash = sync_clawhub_git::get_file_hash(tgt_file);
            if (src_hash != tgt_hash) {
                changes.push_back("UPDATE " + rel_path.string());
            }
        }
    }
    
    return changes;
}

double newest_mtime(const path& skill_dir) {
    double max_mtime = 0.0;
    auto files = sync_clawhub_git::iter_sync_files(skill_dir);
    
    for (const auto& [file_path, rel_path] : files) {
        double mtime = last_write_time(file_path).time_since_epoch().count();
        if (mtime > max_mtime) {
            max_mtime = mtime;
        }
    }
    
    return max_mtime;
}

std::string sync_skill_bidirectional(const std::string& skill_name) {
    path clawhub_path = CLAWHUB_DIR / skill_name;
    path git_path = GIT_DIR / skill_name;
    
    // Fall 1: Nur in ClawHub → zu Git
    if (exists(clawhub_path) && !exists(git_path)) {
        sync_clawhub_git::log("NEW in ClawHub: " + skill_name + " → syncing to Git");
        if (sync_clawhub_git::sync_to_git(skill_name, false)) {
            init_git_repo(git_path, skill_name);
            return "synced_to_git";
        }
    }
    
    // Fall 2: Nur in Git → zu ClawHub
    else if (exists(git_path) && !exists(clawhub_path)) {
        sync_clawhub_git::log("NEW in Git: " + skill_name + " → syncing to ClawHub");
        if (sync_clawhub_git::sync_to_clawhub(skill_name, false)) {
            return "synced_to_clawhub";
        }
    }
    
    // Fall 3: In beiden vorhanden
    else if (exists(clawhub_path) && exists(git_path)) {
        if (!sync_clawhub_git::validate_skill(clawhub_path)) {
            sync_clawhub_git::log("Validation failed for ClawHub skill: " + skill_name, "ERROR");
            return "error";
        }
        if (!sync_clawhub_git::validate_skill(git_path)) {
            sync_clawhub_git::log("Validation failed for Git skill: " + skill_name, "ERROR");
            return "error";
        }

        auto clawhub_changes = preview_changes(clawhub_path, git_path);
        auto git_changes = preview_changes(git_path, clawhub_path);

        if (clawhub_changes.empty() && git_changes.empty()) {
            sync_clawhub_git::log("Content is identical for: " + skill_name);
            return "no_change";
        }

        if (!clawhub_changes.empty() && git_changes.empty()) {
            sync_clawhub_git::log("Content difference detected for: " + skill_name);
            sync_clawhub_git::log("UPDATE: " + skill_name + " ClawHub content is newer or different → syncing to Git");
            if (sync_clawhub_git::sync_to_git(skill_name, false)) {
                current_path(git_path);
                std::system("git add . > /dev/null 2>&1");
                
                // Create commit message with timestamp
                auto now = std::chrono::system_clock::now();
                auto time_t = std::chrono::system_clock::to_time_t(now);
                std::stringstream ss;
                ss << std::put_time(std::localtime(&time_t), "%Y-%m-%d %H:%M");
                std::string commit_cmd = "git commit -m \"Sync from ClawHub content diff: " + ss.str() + "\" > /dev/null 2>&1";
                std::system(commit_cmd.c_str());
                
                return "updated_git";
            }
            sync_clawhub_git::log("Failed to sync " + skill_name + " to Git after content diff", "ERROR");
            return "error";
        }

        if (!git_changes.empty() && clawhub_changes.empty()) {
            sync_clawhub_git::log("Content difference detected for: " + skill_name);
            sync_clawhub_git::log("UPDATE: " + skill_name + " Git content is newer or different → syncing to ClawHub");
            if (sync_clawhub_git::sync_to_clawhub(skill_name, false)) {
                return "updated_clawhub";
            }
            sync_clawhub_git::log("Failed to sync " + skill_name + " to ClawHub after content diff", "ERROR");
            return "error";
        }

        sync_clawhub_git::log("Content difference detected for: " + skill_name);
        if (newest_mtime(clawhub_path) >= newest_mtime(git_path)) {
            sync_clawhub_git::log("UPDATE: " + skill_name + " ClawHub content is newer or different → syncing to Git");
            if (sync_clawhub_git::sync_to_git(skill_name, false)) {
                current_path(git_path);
                std::system("git add . > /dev/null 2>&1");
                
                auto now = std::chrono::system_clock::now();
                auto time_t = std::chrono::system_clock::to_time_t(now);
                std::stringstream ss;
                ss << std::put_time(std::localtime(&time_t), "%Y-%m-%d %H:%M");
                std::string commit_cmd = "git commit -m \"Sync from ClawHub content diff: " + ss.str() + "\" > /dev/null 2>&1";
                std::system(commit_cmd.c_str());
                
                return "updated_git";
            }
        } else {
            sync_clawhub_git::log("UPDATE: " + skill_name + " Git content is newer or different → syncing to ClawHub");
            if (sync_clawhub_git::sync_to_clawhub(skill_name, false)) {
                return "updated_clawhub";
            }
        }

        sync_clawhub_git::log("Failed to resolve content diff for " + skill_name, "ERROR");
        return "error";
    }
    
    return "no_change";
}

std::string get_current_timestamp() {
    auto now = std::chrono::system_clock::now();
    auto time_t = std::chrono::system_clock::to_time_t(now);
    std::stringstream ss;
    ss << std::put_time(std::localtime(&time_t), "%Y-%m-%dT%H:%M:%S");
    return ss.str();
}

void main_function() {
    sync_clawhub_git::log("=== ClawHub ↔ Git Sync Agent gestartet ===");
    
    // Load previous state
    auto state = load_state();
    auto all_skills = get_all_skills();
    sync_clawhub_git::log("Gefundene Skills: " + std::to_string(all_skills.size()));
    
    // Dry-Run Phase: only report changes, no actual modifications
    sync_clawhub_git::log("--- Dry-Run Phase Start ---");
    for (const auto& skill : all_skills) {
        // Perform dry-run sync in both directions to capture potential changes
        sync_clawhub_git::sync_to_git(skill, true);
        sync_clawhub_git::sync_to_clawhub(skill, true);
    }
    sync_clawhub_git::log("--- Dry-Run Phase End ---");
    
    std::map<std::string, std::vector<std::string>> results;
    results["synced_to_git"] = std::vector<std::string>();
    results["synced_to_clawhub"] = std::vector<std::string>();
    results["updated_git"] = std::vector<std::string>();
    results["updated_clawhub"] = std::vector<std::string>();
    results["no_change"] = std::vector<std::string>();
    results["errors"] = std::vector<std::string>();
    
    // Actual Sync Phase
    for (const auto& skill : all_skills) {
        try {
            std::string result = sync_skill_bidirectional(skill);
            results[result].push_back(skill);
        } catch (const std::exception& e) {
            sync_clawhub_git::log("ERROR syncing " + skill + ": " + e.what(), "ERROR");
            results["errors"].push_back(skill);
        }
    }
    
    // Zusammenfassung
    sync_clawhub_git::log("\n=== SYNC ZUSAMMENFASSUNG ===");
    sync_clawhub_git::log("Neu in Git: " + std::to_string(results["synced_to_git"].size()) + " - []"); // Simplified
    sync_clawhub_git::log("Neu in ClawHub: " + std::to_string(results["synced_to_clawhub"].size()) + " - []"); // Simplified
    sync_clawhub_git::log("Git aktualisiert: " + std::to_string(results["updated_git"].size()) + " - []"); // Simplified
    sync_clawhub_git::log("ClawHub aktualisiert: " + std::to_string(results["updated_clawhub"].size()) + " - []"); // Simplified
    sync_clawhub_git::log("Keine Änderung: " + std::to_string(results["no_change"].size()));
    sync_clawhub_git::log("Fehler: " + std::to_string(results["errors"].size()) + " - []"); // Simplified
    
    // State speichern
    // In a real implementation, you would properly update the state with results
    save_state(state);
    
    sync_clawhub_git::log("=== Sync Agent beendet ===\n");
}

int main() {
    main_function();
    return 0;
}
