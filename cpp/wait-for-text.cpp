// abstraction-provenance: {"artifact_sha256": "13fcec7c273e955b665859af5af4e232be2950abc574adc27ef38035c8c266a7", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "cpp"}
// wait-for-text.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <cstdlib>
#include <ctime>
#include <regex>
#include <stdexcept>
#include <sstream>
#include <iomanip>
#include <unistd.h>
#include <sys/wait.h>
#include <csignal>

class UsageError : public std::runtime_error {
public:
    explicit UsageError(const std::string& msg) : std::runtime_error(msg) {}
};

void print_usage() {
    std::cerr << R"(
Usage: wait-for-text -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help
)" << std::endl;
}

std::string execute_command(const std::string& cmd) {
    std::string result;
    FILE* pipe = popen(cmd.c_str(), "r");
    if (!pipe) {
        return "";
    }
    char buffer[256];
    while (fgets(buffer, sizeof(buffer), pipe) != nullptr) {
        result += buffer;
    }
    pclose(pipe);
    // Remove trailing newline
    while (!result.empty() && result.back() == '\n') {
        result.pop_back();
    }
    return result;
}

bool check_pattern(const std::string& text, const std::string& pattern, bool fixed) {
    if (fixed) {
        // Escape special regex characters for fixed string matching
        std::string escaped;
        for (char c : pattern) {
            switch (c) {
                case '.': case '^': case '$': case '?': case '*': case '+':
                case '[': case ']': case '(': case ')': case '{': case '}':
                case '|': case '\\':
                    escaped += '\\';
                    [[fallthrough]];
                default:
                    escaped += c;
            }
        }
        return std::regex_search(text, std::regex(escaped));
    } else {
        try {
            return std::regex_search(text, std::regex(pattern));
        } catch (const std::regex_error&) {
            // Fallback to simple substring search if regex is invalid
            return text.find(pattern) != std::string::npos;
        }
    }
}

int main(int argc, char* argv[]) {
    std::string target;
    std::string pattern;
    bool fixed = false;
    int timeout = 15;
    double interval = 0.5;
    int lines = 1000;

    // Parse arguments
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "-t" || arg == "--target") {
            if (i + 1 >= argc) {
                std::cerr << "Error: -t/--target requires an argument" << std::endl;
                print_usage();
                return 1;
            }
            target = argv[++i];
        } else if (arg == "-p" || arg == "--pattern") {
            if (i + 1 >= argc) {
                std::cerr << "Error: -p/--pattern requires an argument" << std::endl;
                print_usage();
                return 1;
            }
            pattern = argv[++i];
        } else if (arg == "-F" || arg == "--fixed") {
            fixed = true;
        } else if (arg == "-T" || arg == "--timeout") {
            if (i + 1 >= argc) {
                std::cerr << "Error: -T/--timeout requires an argument" << std::endl;
                print_usage();
                return 1;
            }
            try {
                timeout = std::stoi(argv[++i]);
            } catch (...) {
                std::cerr << "Error: timeout must be an integer number of seconds" << std::endl;
                return 1;
            }
        } else if (arg == "-i" || arg == "--interval") {
            if (i + 1 >= argc) {
                std::cerr << "Error: -i/--interval requires an argument" << std::endl;
                print_usage();
                return 1;
            }
            try {
                interval = std::stod(argv[++i]);
            } catch (...) {
                std::cerr << "Error: interval must be a number" << std::endl;
                return 1;
            }
        } else if (arg == "-l" || arg == "--lines") {
            if (i + 1 >= argc) {
                std::cerr << "Error: -l/--lines requires an argument" << std::endl;
                print_usage();
                return 1;
            }
            try {
                lines = std::stoi(argv[++i]);
            } catch (...) {
                std::cerr << "Error: lines must be an integer" << std::endl;
                return 1;
            }
        } else if (arg == "-h" || arg == "--help") {
            print_usage();
            return 0;
        } else {
            std::cerr << "Unknown option: " << arg << std::endl;
            print_usage();
            return 1;
        }
    }

    // Validate required arguments
    if (target.empty() || pattern.empty()) {
        std::cerr << "target and pattern are required" << std::endl;
        print_usage();
        return 1;
    }

    // Check if tmux is available
    if (execute_command("command -v tmux >/dev/null 2>&1").empty()) {
        std::cerr << "tmux not found in PATH" << std::endl;
        return 1;
    }

    // Calculate deadline
    time_t start_time = time(nullptr);
    time_t deadline = start_time + timeout;

    while (true) {
        // Build tmux command: capture-pane with options
        std::ostringstream cmd;
        cmd << "tmux capture-pane -p -J -t '" << target << "' -S -" << lines << " 2>/dev/null";
        std::string pane_text = execute_command(cmd.str());

        // Check if pattern is found
        if (check_pattern(pane_text, pattern, fixed)) {
            return 0;
        }

        // Check timeout
        time_t now = time(nullptr);
        if (now >= deadline) {
            std::cerr << "Timed out after " << timeout << "s waiting for pattern: " << pattern << std::endl;
            std::cerr << "Last " << lines << " lines from " << target << ":" << std::endl;
            std::cerr << pane_text << std::endl;
            return 1;
        }

        // Sleep for interval
        double remaining = interval;
        while (remaining > 0) {
            remaining = sleep(static_cast<unsigned int>(remaining));
        }
    }

    return 0;
}
