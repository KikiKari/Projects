// abstraction-provenance: {"artifact_sha256": "a652fa5cab494482c1f2c65c38ca30211167632569d17e685f8ccc29bb5a8f69", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "cpp"}
// sync_git_to_clawhub.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <filesystem>
#include <exception>

namespace fs = std::filesystem;

void log(const std::string& message) {
    std::cout << message << std::endl;
}

void sync_to_clawhub(const std::string& repo, bool dry_run = false) {
    const std::string git_path = "/home/openclaw/.openclaw/workspace/git";
    const std::string clawhub_path = "/home/openclaw/.openclaw/workspace/clawhub";
    fs::path source = fs::path(git_path) / repo;
    fs::path dest = fs::path(clawhub_path) / repo;

    if (dry_run) {
        log("Would sync " + repo + " from " + source.string() + " to " + dest.string());
        return;
    }

    try {
        if (!fs::exists(source)) {
            log("Source does not exist: " + source.string());
            return;
        }
        if (fs::exists(dest)) {
            fs::remove_all(dest);
        }
        fs::create_directories(dest.parent_path());
        fs::copy(source, dest, fs::copy_options::recursive | fs::copy_options::overwrite_existing);
    } catch (const std::exception& e) {
        log("Error syncing " + repo + ": " + e.what());
    }
}

int main() {
    std::vector<std::string> git_repos = {
        "abstractions-utils",
        "sub-agents-utils",
        "multi-nodes-utils",
        "Abstraktionen"
    };

    const std::string git_path = "/home/openclaw/.openclaw/workspace/git";
    for (const auto& repo : git_repos) {
        if (fs::exists(fs::path(git_path) / repo)) {
            log("Syncing " + repo + " from Git to ClawHub...");
            if (repo == "Abstraktionen") {
                continue;
            }
            sync_to_clawhub(repo, false);
            log("✅ " + repo + " synced to ClawHub");
        }
    }
    return 0;
}
