// abstraction-provenance: {"artifact_sha256": "e0e43bf69a712cac7aced49776f323e5415b0d8c9142d391b0227a28987682c3", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "cpp"}
// sync_clawhub_git.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <array>
#include <cstdint>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace fs = std::filesystem;

// Konfiguration
const fs::path CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
const fs::path GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
const fs::path BACKUP_DIR = "/home/openclaw/.openclaw/workspace/backups/sync";
const fs::path LOG_FILE = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log";

std::string format_time(const char* format) {
    const std::time_t now = std::time(nullptr);
    std::tm local{};
#ifdef _WIN32
    localtime_s(&local, &now);
#else
    localtime_r(&now, &local);
#endif
    std::ostringstream result;
    result << std::put_time(&local, format);
    return result.str();
}

// Logging
void log(const std::string& message, const std::string& level = "INFO") {
    const std::string entry =
        "[" + format_time("%Y-%m-%d %H:%M:%S") + "] [" + level + "] " + message;
    std::cout << entry << '\n';
    std::ofstream file(LOG_FILE, std::ios::app);
    file << entry << '\n';
}

// Validierung
bool validate_skill(const fs::path& skill_dir) {
    // Prüft Skill-Struktur - SKILL.md erforderlich, scripts/ optional
    if (!fs::exists(skill_dir / "SKILL.md")) {
        log("Validation failed: " + skill_dir.filename().string() +
                " missing SKILL.md",
            "ERROR");
        return false;
    }
    return true;
}

void copy_tree(const fs::path& source, const fs::path& target, bool ignore_git) {
    fs::create_directories(target);

    for (const auto& entry : fs::directory_iterator(source)) {
        if (ignore_git && entry.path().filename() == ".git") {
            continue;
        }

        const fs::path destination = target / entry.path().filename();
        const fs::file_status status = entry.status();

        if (fs::is_directory(status)) {
            copy_tree(entry.path(), destination, ignore_git);
        } else {
            fs::copy_file(entry.path(), destination, fs::copy_options::overwrite_existing);
            fs::permissions(destination, status.permissions());
        }
    }

    fs::permissions(target, fs::status(source).permissions());
}

// Backup
bool create_backup(const fs::path& source, const std::string& skill_name) {
    // Erstellt ein Backup eines Skills
    const std::string timestamp = format_time("%Y%m%d_%H%M%S");
    const fs::path backup_path = BACKUP_DIR / (skill_name + "_" + timestamp);

    // Backup-Verzeichnis löschen, falls es existiert
    if (fs::exists(backup_path)) {
        try {
            fs::remove_all(backup_path);
            log("Removed existing backup: " + backup_path.string());
        } catch (const std::exception& e) {
            log("Failed to remove existing backup " + backup_path.string() + ": " +
                    e.what(),
                "ERROR");
            return false;
        }
    }

    try {
        copy_tree(source, backup_path, false);
        log("Backup created: " + backup_path.string());
        return true;
    } catch (const std::exception& e) {
        log("Backup failed: " + std::string(e.what()), "ERROR");
        return false;
    }
}

class Sha256 {
public:
    Sha256() : state_{0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                      0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19} {}

    void update(const unsigned char* data, std::size_t length) {
        total_bytes_ += length;

        while (length > 0) {
            const std::size_t amount = std::min(length, buffer_.size() - buffer_size_);
            for (std::size_t i = 0; i < amount; ++i) {
                buffer_[buffer_size_ + i] = data[i];
            }
            buffer_size_ += amount;
            data += amount;
            length -= amount;

            if (buffer_size_ == buffer_.size()) {
                transform(buffer_.data());
                buffer_size_ = 0;
            }
        }
    }

    std::string finish() {
        const std::uint64_t bit_length = static_cast<std::uint64_t>(total_bytes_) * 8;
        buffer_[buffer_size_++] = 0x80;

        if (buffer_size_ > 56) {
            while (buffer_size_ < 64) {
                buffer_[buffer_size_++] = 0;
            }
            transform(buffer_.data());
            buffer_size_ = 0;
        }

        while (buffer_size_ < 56) {
            buffer_[buffer_size_++] = 0;
        }
        for (int i = 7; i >= 0; --i) {
            buffer_[buffer_size_++] =
                static_cast<unsigned char>((bit_length >> (i * 8)) & 0xff);
        }
        transform(buffer_.data());

        std::ostringstream result;
        result << std::hex << std::setfill('0');
        for (const std::uint32_t value : state_) {
            result << std::setw(8) << value;
        }
        return result.str();
    }

private:
    static std::uint32_t rotate_right(std::uint32_t value, unsigned int amount) {
        return (value >> amount) | (value << (32 - amount));
    }

    void transform(const unsigned char* block) {
        static constexpr std::array<std::uint32_t, 64> constants = {
            0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b,
            0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01,
            0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7,
            0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
            0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152,
            0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
            0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc,
            0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
            0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819,
            0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08,
            0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f,
            0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
            0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2};

        std::array<std::uint32_t, 64> words{};
        for (std::size_t i = 0; i < 16; ++i) {
            const std::size_t offset = i * 4;
            words[i] = (static_cast<std::uint32_t>(block[offset]) << 24) |
                       (static_cast<std::uint32_t>(block[offset + 1]) << 16) |
                       (static_cast<std::uint32_t>(block[offset + 2]) << 8) |
                       static_cast<std::uint32_t>(block[offset + 3]);
        }

        for (std::size_t i = 16; i < 64; ++i) {
            const std::uint32_t s0 =
                rotate_right(words[i - 15], 7) ^
                rotate_right(words[i - 15], 18) ^ (words[i - 15] >> 3);
            const std::uint32_t s1 =
                rotate_right(words[i - 2], 17) ^
                rotate_right(words[i - 2], 19) ^ (words[i - 2] >> 10);
            words[i] = words[i - 16] + s0 + words[i - 7] + s1;
        }

        std::uint32_t a = state_[0];
        std::uint32_t b = state_[1];
        std::uint32_t c = state_[2];
        std::uint32_t d = state_[3];
        std::uint32_t e = state_[4];
        std::uint32_t f = state_[5];
        std::uint32_t g = state_[6];
        std::uint32_t h = state_[7];

        for (std::size_t i = 0; i < 64; ++i) {
            const std::uint32_t sum1 =
                rotate_right(e, 6) ^ rotate_right(e, 11) ^ rotate_right(e, 25);
            const std::uint32_t choice = (e & f) ^ (~e & g);
            const std::uint32_t temp1 = h + sum1 + choice + constants[i] + words[i];
            const std::uint32_t sum0 =
                rotate_right(a, 2) ^ rotate_right(a, 13) ^ rotate_right(a, 22);
            const std::uint32_t majority = (a & b) ^ (a & c) ^ (b & c);
            const std::uint32_t temp2 = sum0 + majority;

            h = g;
            g = f;
            f = e;
            e = d + temp1;
            d = c;
            c = b;
            b = a;
            a = temp1 + temp2;
        }

        state_[0] += a;
        state_[1] += b;
        state_[2] += c;
        state_[3] += d;
        state_[4] += e;
        state_[5] += f;
        state_[6] += g;
        state_[7] += h;
    }

    std::array<std::uint32_t, 8> state_;
    std::array<unsigned char, 64> buffer_{};
    std::size_t buffer_size_ = 0;
    std::size_t total_bytes_ = 0;
};

// SHA256-Hash einer Datei
std::string get_file_hash(const fs::path& file_path) {
    Sha256 hasher;
    std::ifstream file(file_path, std::ios::binary);
    if (!file) {
        throw std::runtime_error("Unable to open file: " + file_path.string());
    }

    std::array<unsigned char, 4096> chunk{};
    while (file) {
        file.read(reinterpret_cast<char*>(chunk.data()),
                  static_cast<std::streamsize>(chunk.size()));
        const std::streamsize count = file.gcount();
        if (count > 0) {
            hasher.update(chunk.data(), static_cast<std::size_t>(count));
        }
    }
    if (!file.eof()) {
        throw std::runtime_error("Error reading file: " + file_path.string());
    }
    return hasher.finish();
}

std::vector<std::string> find_changes(const fs::path& source,
                                      const fs::path& target) {
    std::vector<std::string> changes;

    for (const auto& entry : fs::recursive_directory_iterator(source)) {
        if (entry.is_directory()) {
            continue;
        }

        const fs::path relative_path = entry.path().lexically_relative(source);
        const fs::path target_file = target / relative_path;

        std::string relative_name = relative_path.generic_string();
        const std::string filename = relative_path.filename().generic_string();

        if (!fs::exists(target_file)) {
            changes.push_back("ADD " + relative_name);
        } else if (get_file_hash(entry.path()) != get_file_hash(target_file)) {
            changes.push_back("UPDATE " + relative_name);
        }
    }

    return changes;
}

// Sync Richtung ClawHub → Git
bool sync_to_git(const std::string& skill_name, bool dry_run = true) {
    // Synchronisiert einen ClawHub-Skill zu Git
    const fs::path source = CLAWHUB_DIR / skill_name;
    const fs::path target = GIT_DIR / skill_name;

    if (!validate_skill(source)) {
        return false;
    }

    // Backup vor Änderungen (nur wenn das Ziel existiert)
    if (!dry_run && fs::exists(target)) {
        create_backup(target, skill_name);
    }

    const std::vector<std::string> changes = find_changes(source, target);

    // Dry-Run-Bericht
    if (dry_run) {
        log("DRY-RUN: " + skill_name + " - " + std::to_string(changes.size()) +
            " changes");
        for (const auto& change : changes) {
            log("  " + change);
        }
        return true;
    }

    // Echte Synchronisation
    log("SYNC: " + skill_name + " - Applying " +
        std::to_string(changes.size()) + " changes");
    copy_tree(source, target, true);
    log("SYNC: " + skill_name + " - Complete");
    return true;
}

// Sync Richtung Git → ClawHub
bool sync_to_clawhub(const std::string& skill_name, bool dry_run = true) {
    // Synchronisiert einen Git-Skill zu ClawHub
    const fs::path source = GIT_DIR / skill_name;
    const fs::path target = CLAWHUB_DIR / skill_name;

    if (!validate_skill(source)) {
        return false;
    }

    // Backup vor Änderungen (nur wenn das Ziel existiert)
    if (!dry_run && fs::exists(target)) {
        create_backup(target, skill_name);
    }

    // Änderungen erkennen (gleiche Logik wie oben)
    const std::vector<std::string> changes = find_changes(source, target);

    // Dry-Run-Bericht
    if (dry_run) {
        log("DRY-RUN: " + skill_name + " - " + std::to_string(changes.size()) +
            " changes");
        for (const auto& change : changes) {
            log("  " + change);
        }
        return true;
    }

    // Echte Synchronisation
    log("SYNC: " + skill_name + " - Applying " +
        std::to_string(changes.size()) + " changes");
    copy_tree(source, target, true);
    log("SYNC: " + skill_name + " - Complete");
    return true;
}

void print_usage(std::ostream& out, const char* program) {
    out << "usage: " << program
        << " --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]\n"
        << "\nBidirektionaler Sync ClawHub ↔ Git\n"
        << "\noptions:\n"
        << "  -h, --help            show this help message and exit\n"
        << "  --skill SKILL         Skill name\n"
        << "  --direction {to-git,to-clawhub}\n"
        << "                        Synchronisierungsrichtung\n"
        << "  --dry-run             Nur Änderungen anzeigen\n"
        << "  --force               Ohne Backup\n";
}

int main(int argc, char* argv[]) {
    // Verzeichnisse erstellen
    fs::create_directories(GIT_DIR);
    fs::create_directories(BACKUP_DIR);
    fs::create_directories(LOG_FILE.parent_path());

    std::string skill;
    std::string direction;
    bool has_skill = false;
    bool has_direction = false;
    bool dry_run = false;
    bool force = false;

    auto argument_error = [&](const std::string& message) {
        std::cerr << argv[0] << ": error: " << message << '\n';
        print_usage(std::cerr, argv[0]);
        return 2;
    };

    for (int i = 1; i < argc; ++i) {
        const std::string arg = argv[i];

        if (arg == "-h" || arg == "--help") {
            print_usage(std::cout, argv[0]);
            return 0;
        } else if (arg == "--dry-run") {
            dry_run = true;
        } else if (arg == "--force") {
            force = true;
        } else if (arg == "--skill" || arg == "--direction") {
            if (i + 1 >= argc) {
                return argument_error("argument " + arg + ": expected one argument");
            }
            const std::string value = argv[++i];
            if (arg == "--skill") {
                skill = value;
                has_skill = true;
            } else {
                direction = value;
                has_direction = true;
            }
        } else if (arg.rfind("--skill=", 0) == 0) {
            skill = arg.substr(8);
            has_skill = true;
        } else if (arg.rfind("--direction=", 0) == 0) {
            direction = arg.substr(12);
            has_direction = true;
        } else {
            return argument_error("unrecognized arguments: " + arg);
        }
    }

    if (!has_skill) {
        return argument_error("the following arguments are required: --skill");
    }
    if (!has_direction) {
        return argument_error("the following arguments are required: --direction");
    }
    if (direction != "to-git" && direction != "to-clawhub") {
        return argument_error("argument --direction: invalid choice: '" + direction +
                              "' (choose from 'to-git', 'to-clawhub')");
    }

    (void)force; // Das ursprüngliche Skript verwendet --force nicht.

    log("Starting sync: " + skill + " (" + direction + ")");

    const bool success = direction == "to-git" ? sync_to_git(skill, dry_run)
                                                : sync_to_clawhub(skill, dry_run);

    if (!success) {
        log("Sync failed", "ERROR");
        return 1;
    }

    log("Sync completed");
    return 0;
}
