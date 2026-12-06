// abstraction-provenance: {"artifact_sha256": "c642807008a24737e1dfeca2fb0ddd10a793463814e0eb1cfe1c04c251712827", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "cpp"}
// tree_fallback.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <chrono>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <set>
#include <sstream>
#include <string>
#include <system_error>
#include <vector>

namespace fs = std::filesystem;

const fs::path WORKSPACE = "/workspace";
const int DEPTH = 6;
const std::set<std::string> SKIP = {".git", "node_modules", "__pycache__", "venv", ".cache", ".npm", ".local"};
const fs::path OUT = WORKSPACE / "important" / "openclaw-tree.txt";

std::string iso_timestamp() {
    using namespace std::chrono;
    auto now = system_clock::now();
    auto time_t_now = system_clock::to_time_t(now);
    auto micros = duration_cast<microseconds>(now.time_since_epoch()) % 1000000;

    std::tm tm_now;
#ifdef _WIN32
    localtime_s(&tm_now, &time_t_now);
#else
    localtime_r(&time_t_now, &tm_now);
#endif

    std::ostringstream oss;
    oss << std::put_time(&tm_now, "%Y-%m-%dT%H:%M:%S");
    if (micros.count() != 0) {
        oss << '.' << std::setfill('0') << std::setw(6) << micros.count();
    }
    return oss.str();
}

std::vector<std::string> walk(const fs::path& path, const std::string& prefix = "", int depth = 0) {
    std::vector<std::string> lines;
    if (depth >= DEPTH) {
        return lines;
    }

    std::vector<fs::directory_entry> entries;
    std::error_code ec;
    fs::directory_iterator it(path, ec);
    if (ec) {
        return lines;
    }

    fs::directory_iterator end;
    while (it != end) {
        entries.push_back(*it);
        it.increment(ec);
        if (ec) {
            entries.clear();
            return lines;
        }
    }

    std::vector<fs::directory_entry> filtered;
    for (const auto& entry : entries) {
        std::string name = entry.path().filename().string();
        if (SKIP.find(name) == SKIP.end()) {
            filtered.push_back(entry);
        }
    }
    entries = std::move(filtered);

    std::sort(entries.begin(), entries.end(), [](const fs::directory_entry& a, const fs::directory_entry& b) {
        std::error_code ec1, ec2;
        bool a_dir = fs::is_directory(a.path(), ec1);
        bool b_dir = fs::is_directory(b.path(), ec2);
        if (a_dir != b_dir) {
            return a_dir && !b_dir;
        }
        return a.path().filename().string() < b.path().filename().string();
    });

    for (size_t i = 0; i < entries.size(); ++i) {
        const auto& entry = entries[i];
        bool last = (i == entries.size() - 1);
        std::string connector = last ? "└── " : "├── ";

        std::error_code ec_dir;
        bool is_dir = fs::is_directory(entry.path(), ec_dir);
        std::string suffix = is_dir ? "/" : "";

        lines.push_back(prefix + connector + entry.path().filename().string() + suffix);

        std::error_code ec_sym;
        bool is_symlink = fs::is_symlink(entry.path(), ec_sym);
        if (is_dir && !is_symlink) {
            std::string extension = last ? "    " : "│   ";
            auto sub = walk(entry.path(), prefix + extension, depth + 1);
            lines.insert(lines.end(), sub.begin(), sub.end());
        }
    }

    return lines;
}

int main() {
    std::vector<std::string> lines;
    lines.push_back(WORKSPACE.string());
    auto walk_lines = walk(WORKSPACE);
    lines.insert(lines.end(), walk_lines.begin(), walk_lines.end());

    std::string body;
    for (size_t i = 0; i < lines.size(); ++i) {
        if (i > 0) {
            body += "\n";
        }
        body += lines[i];
    }
    body += "\n";

    std::string header;
    header += "# OpenClaw Workspace Tree\n";
    header += "# Generiert: " + iso_timestamp() + "\n";
    header += "# Fallback (tree binary nicht verfuegbar), Tiefe " + std::to_string(DEPTH) + "\n";
    header += "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n";

    std::error_code ec;
    fs::create_directories(OUT.parent_path(), ec);
    if (ec) {
        std::cerr << "Fehler beim Erstellen des Verzeichnisses: " << ec.message() << "\n";
        return 1;
    }

    std::ofstream out(OUT.string(), std::ios::binary);
    if (!out) {
        std::cerr << "Fehler beim Oeffnen der Datei: " << OUT.string() << "\n";
        return 1;
    }

    out << header << body;
    out.close();
    if (!out) {
        std::cerr << "Fehler beim Schreiben der Datei: " << OUT.string() << "\n";
        return 1;
    }

    std::cout << "openclaw-tree.txt aktualisiert (Fallback): " << OUT.string()
              << " (" << lines.size() << " Eintraege)\n";

    return 0;
}
