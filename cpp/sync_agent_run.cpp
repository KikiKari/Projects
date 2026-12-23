// abstraction-provenance: {"artifact_sha256": "2a05675241e7a3e4dc12ccac9f3fe481181e833e589eaa9c0df8a3d45a23a5b5", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "cpp"}
// sync_agent_run.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <filesystem>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <sys/wait.h>
#include <vector>

namespace fs = std::filesystem;

const fs::path CLAWHUB_DIR("/home/openclaw/.openclaw/workspace/skills");
const fs::path GIT_DIR("/home/openclaw/.openclaw/workspace/git/skills");
const fs::path STATE_FILE("/home/openclaw/.openclaw/workspace/db/sync_state.json");

struct Results {
    std::vector<std::string> synced_to_git;
    std::vector<std::string> synced_to_clawhub;
    std::vector<std::string> up_to_date;
    std::vector<std::string> errors;
};

std::string shell_quote(const std::string& value) {
    std::string quoted = "'";
    for (char c : value) {
        if (c == '\'') {
            quoted += "'\\''";
        } else {
            quoted += c;
        }
    }
    quoted += "'";
    return quoted;
}

std::string capture_command(const std::string& command, int& status) {
    FILE* pipe = popen((command + " 2>&1").c_str(), "r");
    if (!pipe) {
        throw std::runtime_error("Unable to start Python process");
    }

    std::string output;
    char buffer[4096];
    while (fgets(buffer, sizeof(buffer), pipe)) {
        output += buffer;
    }

    const int result = pclose(pipe);
    if (result == -1) {
        status = -1;
    } else if (WIFEXITED(result)) {
        status = WEXITSTATUS(result);
    } else {
        status = -1;
    }
    return output;
}

bool call_sync_module(const std::string& function, const std::string& skill) {
    const std::string python_code =
        "import sys,json; "
        "sys.path.append('/home/openclaw/.openclaw/workspace/scripts'); "
        "from pathlib import Path; "
        "from sync_clawhub_git import sync_to_git,sync_to_clawhub,validate_skill; "
        "name=sys.argv[1]; skill=sys.argv[2]; "
        "try_result=None; "
        "try:\n"
        "    if name == 'validate_skill': try_result=validate_skill(Path(skill))\n"
        "    elif name == 'sync_to_git': try_result=sync_to_git(skill,dry_run=False)\n"
        "    else: try_result=sync_to_clawhub(skill,dry_run=False)\n"
        "    print('__SYNC_RESULT__'+json.dumps(bool(try_result)))\n"
        "except Exception as e:\n"
        "    print('__SYNC_EXCEPTION__'+str(e))\n"
        "    raise\n";

    const std::string command = "python3 -c " + shell_quote(python_code) + " " +
                               shell_quote(function) + " " + shell_quote(skill);

    int status = 0;
    std::string output = capture_command(command, status);
    const std::string result_marker = "__SYNC_RESULT__";
    const std::string exception_marker = "__SYNC_EXCEPTION__";

    std::size_t marker = output.rfind(result_marker);
    if (marker != std::string::npos) {
        std::string preceding = output.substr(0, marker);
        if (!preceding.empty()) {
            std::cout << preceding;
            std::cout.flush();
        }
        const std::size_t value_start = marker + result_marker.size();
        const std::size_t value_end = output.find_first_of("\r\n", value_start);
        const std::string value = output.substr(
            value_start, value_end == std::string::npos ? std::string::npos : value_end - value_start);
        if (status != 0) {
            throw std::runtime_error("Python sync function failed");
        }
        return value == "true";
    }

    marker = output.find(exception_marker);
    if (marker != std::string::npos) {
        const std::size_t message_start = marker + exception_marker.size();
        const std::size_t message_end = output.find_first_of("\r\n", message_start);
        const std::string message = output.substr(
            message_start, message_end == std::string::npos ? std::string::npos : message_end - message_start);
        output.erase(marker, message_end == std::string::npos
                                 ? std::string::npos
                                 : message_end - marker);
        if (!output.empty()) {
            std::cout << output;
            std::cout.flush();
        }
        throw std::runtime_error(message);
    }

    if (!output.empty()) {
        std::cout << output;
        std::cout.flush();
    }
    throw std::runtime_error("Python sync function failed (exit status " +
                             std::to_string(status) + ")");
}

void log(const std::string& message, const std::string& = "") {
    std::cout << message << '\n';
}

std::string iso_timestamp() {
    const auto now = std::chrono::system_clock::now();
    const std::time_t time = std::chrono::system_clock::to_time_t(now);
    std::tm local{};
    localtime_r(&time, &local);

    std::ostringstream out;
    out << std::put_time(&local, "%Y-%m-%dT%H:%M:%S");
    return out.str();
}

std::string formatted_datetime() {
    const auto now = std::chrono::system_clock::now();
    const std::time_t time = std::chrono::system_clock::to_time_t(now);
    std::tm local{};
    localtime_r(&time, &local);

    std::ostringstream out;
    out << std::put_time(&local, "%Y-%m-%d %H:%M");
    return out.str();
}

double file_mtime(const fs::path& path) {
    try {
        double latest = 0.0;
        bool found = false;

        for (const auto& entry : fs::recursive_directory_iterator(path)) {
            if (entry.is_regular_file() && entry.path().string().find(".git") == std::string::npos) {
                const auto file_time = fs::last_write_time(entry.path());
                const auto system_time = std::chrono::time_point_cast<std::chrono::system_clock::duration>(
                    file_time - fs::file_time_type::clock::now() + std::chrono::system_clock::now());
                const double timestamp =
                    std::chrono::duration<double>(system_time.time_since_epoch()).count();
                if (!found || timestamp > latest) {
                    latest = timestamp;
                    found = true;
                }
            }
        }
        return found ? latest : 0.0;
    } catch (...) {
        return 0.0;
    }
}

std::vector<std::string> list_skills(const fs::path& directory) {
    std::vector<std::string> skills;
    for (const auto& entry : fs::directory_iterator(directory)) {
        if (entry.is_directory()) {
            const std::string name = entry.path().filename().string();
            if (!name.empty() && name.front() != '.') {
                skills.push_back(name);
            }
        }
    }
    std::sort(skills.begin(), skills.end());
    return skills;
}

std::vector<std::string> difference(const std::vector<std::string>& left,
                                    const std::vector<std::string>& right) {
    std::vector<std::string> result;
    std::set_difference(left.begin(), left.end(), right.begin(), right.end(),
                        std::back_inserter(result));
    return result;
}

std::vector<std::string> intersection(const std::vector<std::string>& left,
                                      const std::vector<std::string>& right) {
    std::vector<std::string> result;
    std::set_intersection(left.begin(), left.end(), right.begin(), right.end(),
                          std::back_inserter(result));
    return result;
}

void run_git_command(const std::string& command) {
    std::system(command.c_str());
}

std::string json_escape(const std::string& value) {
    std::ostringstream out;
    for (unsigned char c : value) {
        switch (c) {
            case '"': out << "\\\""; break;
            case '\\': out << "\\\\"; break;
            case '\b': out << "\\b"; break;
            case '\f': out << "\\f"; break;
            case '\n': out << "\\n"; break;
            case '\r': out << "\\r"; break;
            case '\t': out << "\\t"; break;
            default:
                if (c < 0x20) {
                    out << "\\u" << std::hex << std::setw(4) << std::setfill('0')
                        << static_cast<int>(c) << std::dec << std::setfill(' ');
                } else {
                    out << static_cast<char>(c);
                }
        }
    }
    return out.str();
}

void write_json_array(std::ostream& out, const std::vector<std::string>& values) {
    out << "[";
    if (!values.empty()) {
        out << "\n";
        for (std::size_t i = 0; i < values.size(); ++i) {
            out << "      \"" << json_escape(values[i]) << "\"";
            if (i + 1 != values.size()) {
                out << ",";
            }
            out << "\n";
        }
        out << "    ";
    }
    out << "]";
}

void write_state(const Results& results) {
    fs::create_directories(STATE_FILE.parent_path());
    std::ofstream file(STATE_FILE);
    if (!file) {
        throw std::runtime_error("Unable to write state file: " + STATE_FILE.string());
    }

    file << "{\n"
         << "  \"last_run\": \"" << json_escape(iso_timestamp()) << "\",\n"
         << "  \"results\": {\n"
         << "    \"synced_to_git\": ";
    write_json_array(file, results.synced_to_git);
    file << ",\n    \"synced_to_clawhub\": ";
    write_json_array(file, results.synced_to_clawhub);
    file << ",\n    \"up_to_date\": ";
    write_json_array(file, results.up_to_date);
    file << ",\n    \"errors\": ";
    write_json_array(file, results.errors);
    file << "\n  }\n}\n";
}

int main() {
    log(std::string(70, '='));
    log("CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF");
    log("Zeitstempel: " + iso_timestamp());
    log(std::string(70, '='));

    const std::vector<std::string> clawhub_skills = list_skills(CLAWHUB_DIR);
    const std::vector<std::string> git_skills = list_skills(GIT_DIR);

    Results results;

    log("\n[PHASE 1] ClawHub → Git Synchronisation");
    log(std::string(40, '-'));

    for (const std::string& skill : difference(clawhub_skills, git_skills)) {
        try {
            if (call_sync_module("validate_skill", (CLAWHUB_DIR / skill).string())) {
                log("→ Synchronisiere " + skill + " zu Git...");
                if (call_sync_module("sync_to_git", skill)) {
                    const fs::path git_path = GIT_DIR / skill;
                    fs::current_path(git_path);
                    run_git_command("git init -q 2>/dev/null");
                    run_git_command("git add . -f 2>/dev/null");
                    run_git_command("git commit -m " + shell_quote("Initial: " + skill) +
                                    " -q 2>/dev/null");
                    results.synced_to_git.push_back(skill);
                    log("  ✓ " + skill + " synchronisiert & Git initialisiert");
                } else {
                    results.errors.push_back(skill + " (sync failed)");
                }
            } else {
                results.errors.push_back(skill + " (invalid)");
            }
        } catch (const std::exception& e) {
            log("  ✗ ERROR: " + skill + " - " + e.what(), "ERROR");
            results.errors.push_back(skill + " (exception)");
        }
    }

    log("\n[PHASE 2] Prüfe existierende Skills auf Änderungen");
    log(std::string(40, '-'));

    for (const std::string& skill : intersection(clawhub_skills, git_skills)) {
        try {
            const double c_mtime = file_mtime(CLAWHUB_DIR / skill);
            const double g_mtime = file_mtime(GIT_DIR / skill);
            const double diff = c_mtime - g_mtime;

            if (std::abs(diff) > 60.0) {
                if (diff > 0.0) {
                    std::ostringstream message;
                    message << "→ " << skill << ": ClawHub neuer (+"
                            << std::fixed << std::setprecision(0) << diff
                            << "s) → sync zu Git";
                    log(message.str());

                    if (call_sync_module("sync_to_git", skill)) {
                        fs::current_path(GIT_DIR / skill);
                        run_git_command("git add . -f 2>/dev/null");
                        run_git_command("git commit -m " +
                                        shell_quote("Sync from ClawHub: " + formatted_datetime()) +
                                        " -q 2>/dev/null");
                        results.synced_to_git.push_back(skill);
                    } else {
                        results.errors.push_back(skill + " (update failed)");
                    }
                } else {
                    std::ostringstream message;
                    message << "→ " << skill << ": Git neuer (+"
                            << std::fixed << std::setprecision(0) << std::abs(diff)
                            << "s) → sync zu ClawHub";
                    log(message.str());

                    if (call_sync_module("sync_to_clawhub", skill)) {
                        results.synced_to_clawhub.push_back(skill);
                    } else {
                        results.errors.push_back(skill + " (update failed)");
                    }
                }
            } else {
                results.up_to_date.push_back(skill);
            }
        } catch (const std::exception& e) {
            log("  ✗ ERROR: " + skill + " - " + e.what(), "ERROR");
            results.errors.push_back(skill + " (exception)");
        }
    }

    log("\n" + std::string(70, '='));
    log("SYNCHRONISATION ABGESCHLOSSEN");
    log(std::string(70, '='));
    log("Zu Git synchronisiert:     " + std::to_string(results.synced_to_git.size()));
    if (!results.synced_to_git.empty()) {
        std::ostringstream joined;
        for (std::size_t i = 0; i < results.synced_to_git.size(); ++i) {
            if (i) joined << ", ";
            joined << results.synced_to_git[i];
        }
        log("  " + joined.str());
    }
    log("Zu ClawHub synchronisiert: " + std::to_string(results.synced_to_clawhub.size()));
    if (!results.synced_to_clawhub.empty()) {
        std::ostringstream joined;
        for (std::size_t i = 0; i < results.synced_to_clawhub.size(); ++i) {
            if (i) joined << ", ";
            joined << results.synced_to_clawhub[i];
        }
        log("  " + joined.str());
    }
    log("Bereits aktuell:           " + std::to_string(results.up_to_date.size()));
    log("Fehler:                    " + std::to_string(results.errors.size()));
    if (!results.errors.empty()) {
        std::ostringstream joined;
        for (std::size_t i = 0; i < results.errors.size(); ++i) {
            if (i) joined << ", ";
            joined << results.errors[i];
        }
        log("  " + joined.str());
    }
    log(std::string(70, '='));

    write_state(results);
    log("State gespeichert: " + STATE_FILE.string());
    return 0;
}
