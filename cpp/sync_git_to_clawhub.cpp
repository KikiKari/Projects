// abstraction-provenance: {"artifact_sha256": "4e54c44d832d63049a61fdedb9ee9cbfc21d5cf632f3115047634e852deebb47", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "cpp"}
// sync_git_to_clawhub.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>

namespace fs = std::filesystem;

// Sync die aktiven Skill-Repositories zu ClawHub.

void log(const std::string& msg) {
    std::cout << msg << std::endl;
}

void sync_to_clawhub(const std::string& repo, bool dry_run = false) {
    std::string repo_path = "/home/openclaw/.openclaw/workspace/git/" + repo;
    if (dry_run) {
        log("Dry run: would sync " + repo + " to ClawHub");
        return;
    }
    // Führe Git-Synchronisation durch
    std::string add_cmd = "git -C " + repo_path + " add -A";
    std::string commit_cmd = "git -C " + repo_path + " commit -m 'Sync to ClawHub'";
    std::string push_cmd = "git -C " + repo_path + " push clawhub HEAD";
    std::system(add_cmd.c_str());
    std::system(commit_cmd.c_str()); // Fehler ignorieren, falls nichts zu committen ist
    int ret = std::system(push_cmd.c_str());
    if (ret != 0) {
        log("Fehler beim Synchronisieren von " + repo + " zu ClawHub");
    }
}

int main() {
    // Nur aktive Skill-Repositories synchronisieren.
    std::vector<std::string> git_repos = {
        "sub-agents-utils",
        "multi-nodes-utils",
    };

    // Check if in git/
    std::string git_path = "/home/openclaw/.openclaw/workspace/git";
    for (const auto& repo : git_repos) {
        if (fs::exists(git_path + "/" + repo)) {
            log("Syncing " + repo + " from Git to ClawHub...");
            sync_to_clawhub(repo, false);
            log("✅ " + repo + " synced to ClawHub");
        }
    }
    return 0;
}
