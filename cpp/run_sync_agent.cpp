// abstraction-provenance: {"artifact_sha256": "306278a427c67007faceed65234c7bb6132ee3ae955ef4399038972038b40f43", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "cpp"}
// run_sync_agent.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

// Sandbox-Wrapper für sync_agent: mappt hartcodierte Host-Pfade auf /workspace.
// Die Include-Pfade /workspace/scripts und
// /workspace/skills/clawhub-git-sync-agent/scripts müssen beim Kompilieren
// berücksichtigt werden (entspricht sys.path.insert).

#include <filesystem>

#include "sync_agent.hpp"

int main() {
    const std::filesystem::path WS = "/workspace";
    sync_agent::CLAWHUB_DIR = WS / "skills";
    sync_agent::GIT_DIR = WS / "git" / "skills";
    sync_agent::STATE_FILE = WS / "db" / "sync_state.json";

    sync_agent::main();
    return 0;
}
