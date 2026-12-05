// abstraction-provenance: {"artifact_sha256": "c7b4862a3b262161b5692f15cf2d42aae9c7f6f8c062601523d4343a31a780da", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "cpp"}
// ABSTRACTIONS_MANAGER.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>

#include <sys/wait.h>
#include <unistd.h>

int main() {
    const std::filesystem::path kanonischer_manager =
        "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py";

    std::error_code ec;
    if (!std::filesystem::is_regular_file(kanonischer_manager, ec)) {
        std::cerr << "Kanonischer Abstractions Manager fehlt: "
                  << kanonischer_manager.string() << std::endl;
        return 1;
    }

    const std::string pfad = kanonischer_manager.string();
    std::vector<char*> argumente;
    argumente.push_back(const_cast<char*>("python3"));
    argumente.push_back(const_cast<char*>(pfad.c_str()));
    argumente.push_back(nullptr);

    const pid_t pid = fork();
    if (pid == -1) {
        std::cerr << "Kanonischer Abstractions Manager konnte nicht gestartet werden: "
                  << pfad << std::endl;
        return 1;
    }
    if (pid == 0) {
        execvp("python3", argumente.data());
        std::cerr << "Kanonischer Abstractions Manager konnte nicht gestartet werden: "
                  << pfad << std::endl;
        _exit(1);
    }

    int status = 0;
    if (waitpid(pid, &status, 0) == -1) {
        return 1;
    }
    if (WIFEXITED(status)) {
        return WEXITSTATUS(status);
    }
    if (WIFSIGNALED(status)) {
        return 128 + WTERMSIG(status);
    }
    return 1;
}
