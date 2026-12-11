// abstraction-provenance: {"artifact_sha256": "063bb42f293cce7de656621cfce655239b6d9c1988fdd4f04a40a4db199479d8", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "cpp"}
// sync_agent_cron.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <set>
#include <sstream>
#include <string>
#include <vector>

namespace fs = std::filesystem;

// Pfade (identisch zum Original)
static const fs::path CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
static const fs::path GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
static const fs::path LOG_FILE = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log";
static const fs::path STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";

// ---------------------------------------------------------------
// Hilfsfunktionen
// ---------------------------------------------------------------

// Aktuellen Zeitstempel im angegebenen strftime-Format
static std::string timestamp_now(const std::string& fmt) {
    const std::time_t t =
        std::chrono::system_clock::to_time_t(std::chrono::system_clock::now());
    std::tm tmv = *std::localtime(&t);
    char buf[128];
    std::strftime(buf, sizeof(buf), fmt.c_str(), &tmv);
    return buf;
}

// ISO-Zeitstempel (à la datetime.now().isoformat())
static std::string iso_now() {
    auto now = std::chrono::system_clock::now();
    std::time_t t = std::chrono::system_clock::to_time_t(now);
    std::tm tmv = *std::localtime(&t);
    char buf[64];
    std::strftime(buf, sizeof(buf), "%Y-%m-%dT%H:%M:%S", &tmv);
    const long long us =
        std::chrono::duration_cast<std::chrono::microseconds>(now.time_since_epoch())
            .count() % 1000000;
    char ub[16];
    std::snprintf(ub, sizeof(ub), ".%06lld", us);
    return std::string(buf) + ub;
}

// Log-Funktion: Ausgabe auf stdout und in die Logdatei
static void write_to_log(const std::string& message, const std::string& level = "INFO") {
    const std::string entry =
        "[" + timestamp_now("%Y-%m-%d %H:%M:%S") + "] [" + level + "] " + message;
    std::cout << entry << std::endl;
    std::ofstream f(LOG_FILE, std::ios::app);
    if (f) f << entry << "\n";
}

// ---------------------------------------------------------------
// Ersatz für das Modul sync_clawhub_git:
// sync_to_git / sync_to_clawhub / validate_skill / log
// (log wird hier direkt durch write_to_log ersetzt)
// ---------------------------------------------------------------

// Neueste Änderungszeit aller Dateien unterhalb des Pfads
// (".git"-Einträge werden ignoriert); 0 bei Fehlern/leerem Baum
static double file_mtime(const fs::path& path) {
    try {
        double newest = 0.0;
        bool found = false;
        for (auto it = fs::recursive_directory_iterator(path),
                  end = fs::recursive_directory_iterator();
             it != end; ++it) {
            if (it->path().string().find(".git") != std::string::npos) {
                it.disable_recursion_pending();
                continue;
            }
            std::error_code ec;
            if (!it->is_regular_file(ec) || ec) continue;
            const auto write_time = it->last_write_time(ec);
            if (ec) continue;
            // file_time_type -> Sekunden seit Epoch (systemuhrbezogen)
            const double secs =
                std::chrono::duration_cast<std::chrono::seconds>(
                    write_time.time_since_epoch() - fs::file_time_type::duration(0))
                    .count();
            if (!found || secs > newest) newest = secs;
            found = true;
        }
        return newest;
    } catch (...) {
        return 0.0;
    }
}

// Prüft, ob ein Skill die erwartete Struktur besitzt
static bool validate_skill(const fs::path& skill_path) {
    std::error_code ec;
    if (!fs::is_directory(skill_path, ec) || ec) return false;
    const fs::path skill_md = skill_path / "SKILL.md";
    if (!fs::is_regular_file(skill_md, ec) || ec) return false;
    std::ifstream f(skill_md);
    return f.good();
}

// Kopiert einen Verzeichnisbaum rekursiv nach dst;
// vorhandene
