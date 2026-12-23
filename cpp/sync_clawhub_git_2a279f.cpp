// abstraction-provenance: {"artifact_sha256": "38de48528cc3363f22a68e0186cb41acf4db54898f8d88014b45fcab83c328d9", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "cpp"}
// sync_clawhub_git.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
// auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <array>
#include <chrono>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <set>
#include <sstream>
#include <string>
#include <system_error>
#include <utility>
#include <vector>

namespace fs = std::filesystem;

static fs::path WORKSPACE_ROOT;
static fs::path CLAWHUB_DIR;
static fs::path GIT_DIR;
static fs::path BACKUP_DIR;
static fs::path LOG_FILE;

static const std::set<std::string> IGNORED_NAMES = {
    ".git", ".clawhub", "node_modules", "__pycache__", ".pytest_cache"
};
static const std::set<std::string> RESERVED_SKILL_NAMES = {
    "github-clones", "skills", "backups", ".restore", "git", "Abstraktionen"
};
static const std::set<std::string> PRESERVED_TARGET_NAMES = IGNORED_NAMES;

std::string timestamp(const char* format) {
    const auto now = std::chrono::system_clock::now();
    const std::time_t time = std::chrono::system_clock::to_time_t(now);
    std::tm local{};
#ifdef _WIN32
    localtime_s(&local, &time);
#else
    localtime_r(&time, &local);
#endif
    std::ostringstream out;
    out << std::put_time(&local, format);
    return out.str();
}

void log_message(const std::string& message, const std::string& level = "INFO") {
    const std::string entry = "[" + timestamp("%Y-%m-%d %H:%M:%S") +
                              "] [" + level + "] " + message;
    std::cout << entry << '\n';
    std::ofstream file(LOG_FILE, std::ios::app);
    file << entry << '\n';
}

std::string path_string(const fs::path& path) {
    return path.generic_string();
}

std::string skill_basename(const fs::path& path) {
    fs::path name = path.filename();
    if (name.empty()) {
        name = path.parent_path().filename();
    }
    return name.string();
}

bool validate_skill(const fs::path& skill_dir) {
    const std::string name = skill_basename(skill_dir);
    if (RESERVED_SKILL_NAMES.count(name)) {
        log_message("Validation failed: " + name +
                        " is reserved and must not be synced as a skill",
                    "ERROR");
        return false;
    }
    if (!fs::exists(skill_dir / "SKILL.md")) {
        log_message("Validation failed: " + name + " missing SKILL.md", "ERROR");
        return false;
    }
    return true;
}

std::vector<std::string> path_parts(const fs::path& path) {
    std::vector<std::string> parts;
    for (const auto& component : path) {
        const std::string part = component.string();
        if (part != "." && !part.empty()) {
            parts.push_back(part);
        }
    }
    return parts;
}

bool is_ignored_path(const fs::path& path) {
    for (const auto& part : path_parts(path)) {
        if (IGNORED_NAMES.count(part)) {
            return true;
        }
    }
    return path.extension() == ".pyc";
}

bool is_generated_duplicate_path(const fs::path& root, const fs::path& rel_path) {
    const auto parts = path_parts(rel_path);
    if (parts.empty()) {
        return false;
    }
    if (parts.front() == root.filename().string()) {
        return true;
    }
    for (std::size_t i = 1; i < parts.size(); ++i) {
        if (parts[i] == parts[i - 1]) {
            return true;
        }
    }
    return false;
}

std::vector<std::pair<fs::path, fs::path>> iter_sync_files(const fs::path& root) {
    std::vector<std::pair<fs::path, fs::path>> result;
    std::error_code ec;
    fs::recursive_directory_iterator it(root, fs::directory_options::none, ec);
    const fs::recursive_directory_iterator end;

    while (!ec && it != end) {
        const fs::path current = it->path();
        const fs::path rel_path = current.lexically_relative(root);
        const std::string name = current.filename().string();

        if (it->is_directory(ec)) {
            if (ec) {
                ec.clear();
                ++it;
                continue;
            }
            if (IGNORED_NAMES.count(name) || name.rfind("__pycache__", 0) == 0 ||
                is_generated_duplicate_path(root, rel_path)) {
                it.disable_recursion_pending();
            }
        } else {
            if (!IGNORED_NAMES.count(name) &&
                !(name.size() >= 4 && name.substr(name.size() - 4) == ".pyc") &&
                !is_ignored_path(rel_path) &&
                !is_generated_duplicate_path(root, rel_path) &&
                !(name == "SKILL.md" && rel_path != fs::path("SKILL.md"))) {
                std::error_code type_ec;
                if (fs::is_regular_file(current, type_ec) && !type_ec) {
                    result.emplace_back(current, rel_path);
                }
            }
        }

        it.increment(ec);
    }
    return result;
}

void reset_sync_target(const fs::path& target) {
    fs::create_directories(target);
    for (const auto& entry : fs::directory_iterator(target)) {
        const std::string name = entry.path().filename().string();
        if (PRESERVED_TARGET_NAMES.count(name)) {
            continue;
        }

        std::error_code ec;
        const auto status = fs::symlink_status(entry.path(), ec);
        if (!ec && fs::is_directory(status) && !fs::is_symlink(status)) {
            fs::remove_all(entry.path());
        } else {
            fs::remove(entry.path());
        }
    }
}

void copy_sync_files(const fs::path& source, const fs::path& target) {
    reset_sync_target(target);
    for (const auto& item : iter_sync_files(source)) {
        const fs::path dest_file = target / item.second;
        fs::create_directories(dest_file.parent_path());
        fs::copy_file(item.first, dest_file, fs::copy_options::overwrite_existing);
        std::error_code ec;
        const auto time = fs::last_write_time(item.first, ec);
        if (!ec) {
            fs::last_write_time(dest_file, time, ec);
        }
    }
}

void copy_backup_tree(const fs::path& source, const fs::path& destination) {
    fs::create_directories(destination);
    for (const auto& entry : fs::directory_iterator(source)) {
        const fs::path from = entry.path();
        const std::string name = from.filename().string();
        if (IGNORED_NAMES.count(name) ||
            (name.size() >= 4 && name.substr(name.size() - 4) == ".pyc")) {
            continue;
        }

        const fs::path to = destination / from.filename();
        if (fs::is_directory(from)) {
            copy_backup_tree(from, to);
            std::error_code ec;
            const auto time = fs::last_write_time(from, ec);
            if (!ec) {
                fs::last_write_time(to, time, ec);
            }
        } else {
            fs::copy_file(from, to, fs::copy_options::overwrite_existing);
            std::error_code ec;
            const auto time = fs::last_write_time(from, ec);
            if (!ec) {
                fs::last_write_time(to, time, ec);
            }
        }
    }
}

bool create_backup(const fs::path& source, const std::string& skill_name) {
    const fs::path backup_path =
        BACKUP_DIR / (skill_name + "_" + timestamp("%Y%m%d_%H%M%S"));

    if (fs::exists(backup_path)) {
        try {
            fs::remove_all(backup_path);
            log_message("Removed existing backup: " + path_string(backup_path));
        } catch (const std::exception& e) {
            log_message("Failed to remove existing backup " + path_string(backup_path) +
                            ": " + e.what(),
                        "ERROR");
            return false;
        }
    }

    try {
        copy_backup_tree(source, backup_path);
        log_message("Backup created: " + path_string(backup_path));
        return true;
    } catch (const std::exception& e) {
        log_message("Backup failed: " + std::string(e.what()), "ERROR");
        return false;
    }
}

class Sha256 {
public:
    Sha256() : bit_count_(0), buffer_size_(0) {}

    void update(const unsigned char* data, std::size_t length) {
        bit_count_ += static_cast<std::uint64_t>(length) * 8;
        while (length > 0) {
            const std::size_t amount =
                std::min(length, buffer_.size() - buffer_size_);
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
        const std::uint64_t original_bit_count = bit_count_;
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
                static_cast<unsigned char>((original_bit_count >> (i * 8)) & 0xff);
        }
        transform(buffer_.data());

        std::ostringstream out;
        out << std::hex << std::setfill('0');
        for (std::uint32_t value : state_) {
            out << std::setw(8) << value;
        }
        return out.str();
    }

private:
    static std::uint32_t rotate_right(std::uint32_t value, unsigned amount) {
        return (value >> amount) | (value << (32 - amount));
    }

    void transform(const unsigned char* block) {
        static constexpr std::array<std::uint32_t, 64> k = {
            0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
            0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
            0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
            0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
            0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
            0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
            0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
            0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
            0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
            0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
            0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
            0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
            0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
            0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
            0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
            0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
        };

        std::array<std::uint32_t, 64> words{};
        for (int i = 0; i < 16; ++i) {
            const int j = i * 4;
            words[i] = (static_cast<std::uint32_t>(block[j]) << 24) |
                       (static_cast<std::uint32_t>(block[j + 1]) << 16) |
                       (static_cast<std::uint32_t>(block[j + 2]) << 8) |
                       static_cast<std::uint32_t>(block[j + 3]);
        }

        for (int i = 16; i < 64; ++i) {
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

        for (int i = 0; i < 64; ++i) {
            const std::uint32_t s1 =
                rotate_right(e, 6) ^ rotate_right(e, 11) ^ rotate_right(e, 25);
            const std::uint32_t choice = (e & f) ^ (~e & g);
            const std::uint32_t temp1 = h + s1 + choice + k[i] + words[i];
            const std::uint32_t s0 =
                rotate_right(a, 2) ^ rotate_right(a, 13) ^ rotate_right(a, 22);
            const std::uint32_t majority = (a & b) ^ (a & c) ^ (b & c);
            const std::uint32_t temp2 = s0 + majority;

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

    std::array<std::uint32_t, 8> state_ = {
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
    };
    std::array<unsigned char, 64> buffer_{};
    std::uint64_t bit_count_;
    std::size_t buffer_size_;
};

std::string get_file_hash(const fs::path& file_path) {
    std::error_code ec;
    if (!fs::is_regular_file(file_path, ec) || ec) {
        return "";
    }

    std::ifstream file(file_path, std::ios::binary);
    if (!file) {
        log_message("Failed to hash " + path_string(file_path) + ": unable to open file",
                    "ERROR");
        return "";
    }

    Sha256 hasher;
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
        log_message("Failed to hash " + path_string(file_path) + ": read error", "ERROR");
        return "";
    }
    return hasher.finish();
}

bool sync_skill(const std::string& skill_name, bool dry_run,
                const fs::path& source_dir, const fs::path& target_dir) {
    const fs::path source = source_dir / skill_name;
    const fs::path target = target_dir / skill_name;

    if (!validate_skill(source)) {
        return false;
    }

    if (!dry_run && fs::exists(target)) {
        create_backup(target, skill_name);
    }

    std::vector<std::string> changes;
    for (const auto& item : iter_sync_files(source)) {
        const fs::path target_file = target / item.second;
        if (!fs::exists(target_file)) {
            changes.push_back("ADD " + path_string(item.second));
        } else if (get_file_hash(item.first) != get_file_hash(target_file)) {
            changes.push_back("UPDATE " + path_string(item.second));
        }
    }

    if (dry_run) {
        log_message("DRY-RUN: " + skill_name + " - " +
                    std::to_string(changes.size()) + " changes");
        for (const auto& change : changes) {
            log_message("  " + change);
        }
        return true;
    }

    log_message("SYNC: " + skill_name + " - Applying " +
                std::to_string(changes.size()) + " changes");
    copy_sync_files(source, target);
    log_message("SYNC: " + skill_name + " - Complete");
    return true;
}

bool sync_to_git(const std::string& skill_name, bool dry_run) {
    return sync_skill(skill_name, dry_run, CLAWHUB_DIR, GIT_DIR);
}

bool sync_to_clawhub(const std::string& skill_name, bool dry_run) {
    return sync_skill(skill_name, dry_run, GIT_DIR, CLAWHUB_DIR);
}

int main(int argc, char* argv[]) {
    std::error_code ec;
    fs::path executable = fs::absolute(fs::path(argv[0]), ec);
    if (ec) {
        executable = fs::path(argv[0]);
    }
    executable = fs::weakly_canonical(executable, ec);
    if (ec) {
        executable = fs::absolute(fs::path(argv[0])).lexically_normal();
    }

    WORKSPACE_ROOT = executable.parent_path().parent_path();
    CLAWHUB_DIR = WORKSPACE_ROOT / "skills";
    GIT_DIR = WORKSPACE_ROOT / "git" / "skills";
    BACKUP_DIR = WORKSPACE_ROOT / "backups" / "sync";
    LOG_FILE = WORKSPACE_ROOT / "logs" / "sync-agent.log";

    fs::create_directories(GIT_DIR);
    fs::create_directories(BACKUP_DIR);
    fs::create_directories(LOG_FILE.parent_path());

    std::string skill;
    std::string direction;
    bool dry_run = false;
    bool force = false;
    bool skill_set = false;
    bool direction_set = false;

    auto usage = []() {
        std::cerr << "usage: sync_clawhub_git --skill SKILL "
                     "--direction {to-git,to-clawhub} [--dry-run] [--force]\n";
    };

    for (int i = 1; i < argc; ++i) {
        const std::string arg = argv[i];
        if (arg == "--skill") {
            if (i + 1 >= argc) {
                usage();
                std::cerr << "error: argument --skill: expected one argument\n";
                return 2;
            }
            skill = argv[++i];
            skill_set = true;
        } else if (arg == "--direction") {
            if (i + 1 >= argc) {
                usage();
                std::cerr << "error: argument --direction: expected one argument\n";
                return 2;
            }
            direction = argv[++i];
            direction_set = true;
        } else if (arg == "--dry-run") {
            dry_run = true;
        } else if (arg == "--force") {
            force = true;
        } else {
            usage();
            std::cerr << "error: unrecognized arguments: " << arg << '\n';
            return 2;
        }
    }

    (void)force;

    if (!skill_set || !direction_set) {
        usage();
        if (!skill_set) {
            std::cerr << "error: the following arguments are required: --skill\n";
        } else {
            std::cerr << "error: the following arguments are required: --direction\n";
        }
        return 2;
    }
    if (direction != "to-git" && direction != "to-clawhub") {
        usage();
        std::cerr << "error: argument --direction: invalid choice: '" << direction
                  << "' (choose from 'to-git', 'to-clawhub')\n";
        return 2;
    }

    log_message("Starting sync: " + skill + " (" + direction + ")");

    const bool success = direction == "to-git"
                             ? sync_to_git(skill, dry_run)
                             : sync_to_clawhub(skill, dry_run);

    if (!success) {
        log_message("Sync failed", "ERROR");
        return 1;
    }

    log_message("Sync completed");
    return 0;
}
