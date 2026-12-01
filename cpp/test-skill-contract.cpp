// abstraction-provenance: {"artifact_sha256": "15371a97de7db06e4d54d0766be5848ddd3be855f41d2dee79ba09bfaeb7b9f0", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "cpp"}
// test-skill-contract.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <filesystem>
#include <fstream>
#include <iostream>
#include <set>
#include <string>
#include <vector>

namespace fs = std::filesystem;

// Konstanten definieren
const fs::path SKILL = fs::absolute(fs::path(__FILE__).parent_path().parent_path() / "SKILL.md");
const std::string DISPATCHER = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json";
const std::string CONTROLLER = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh";

class MonitorSkillContractTests {
private:
    std::string text;
    std::string normalized_text;

    // Hilfsfunktion zum Lesen einer Textdatei
    static std::string read_file(const fs::path& path) {
        std::ifstream file(path);
        if (!file.is_open()) {
            throw std::runtime_error("Could not open file: " + path.string());
        }
        std::string content((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
        return content;
    }

    // Hilfsfunktion zum Normalisieren des Textes (Whitespace zusammenfassen)
    static std::string normalize_text(const std::string& input) {
        std::string result;
        bool last_was_space = false;
        for (char c : input) {
            if (std::isspace(c)) {
                if (!last_was_space && !result.empty()) {
                    result += ' ';
                    last_was_space = true;
                }
            } else {
                result += c;
                last_was_space = false;
            }
        }
        return result;
    }

public:
    void setUp() {
        text = read_file(SKILL);
        normalized_text = normalize_text(text);
    }

    void test_bare_handle_uses_dispatcher_as_first_tool_call() {
        if (normalized_text.find("dispatcher exec must be the first tool call") == std::string::npos) {
            throw std::runtime_error("Missing: dispatcher exec must be the first tool call");
        }
        if (text.find(DISPATCHER) == std::string::npos) {
            throw std::runtime_error("Missing: DISPATCHER in text");
        }
        if (text.find("A bare handle never starts a daemon") == std::string::npos) {
            throw std::runtime_error("Missing: A bare handle never starts a daemon");
        }
    }

    void test_slash_command_bypasses_the_model() {
        std::vector<std::string> expected_strings = {
            "command-dispatch: tool",
            "command-tool: tiktok_live_mon_command",
            "command-arg-mode: raw"
        };
        for (const auto& expected : expected_strings) {
            if (text.find(expected) == std::string::npos) {
                throw std::runtime_error("Missing: " + expected);
            }
        }
    }

    void test_no_preliminary_playwright_or_dependency_probe() {
        std::vector<std::string> expected_strings = {
            "Before this dispatcher call, do not invoke or inspect",
            "`tiktok-check-profile.js`",
            "Do not attempt to install or repair browser dependencies",
            "failed preliminary tool call"
        };
        for (const auto& expected : expected_strings) {
            if (normalized_text.find(expected) == std::string::npos) {
                throw std::runtime_error("Missing: " + expected);
            }
        }
    }

    void test_direct_exec_without_shell_wrapper() {
        std::vector<std::string> expected_strings = {
            "Invoke that executable directly as the exec command",
            "Do not invoke `bash`",
            "`bash -lc`",
            "wrapper must not be attempted in the first place"
        };
        for (const auto& expected : expected_strings) {
            if (normalized_text.find(expected) == std::string::npos) {
                throw std::runtime_error("Missing: " + expected);
            }
        }
    }

    void test_success_json_wins_over_trailing_diagnostics() {
        std::vector<std::string> expected_strings = {
            "display the final stdout JSON before trailing stderr diagnostics",
            "regardless of its visual position",
            "the tool execution succeeded",
            "Never replace such a result with a generic tool-failure message",
            "`node_available`"
        };
        for (const auto& expected : expected_strings) {
            if (normalized_text.find(expected) == std::string::npos) {
                throw std::runtime_error("Missing: " + expected);
            }
        }
    }

    void test_running_dispatcher_is_polled_without_restart() {
        std::vector<std::string> expected_strings = {
            "Start exactly one dispatcher exec per request",
            "do not rerun exec",
            "sessionId: \"NAME\"",
            "Continue polling that same name until completion"
        };
        for (const auto& expected : expected_strings) {
            if (text.find(expected) == std::string::npos) {
                throw std::runtime_error("Missing: " + expected);
            }
        }
    }

    void test_monitor_actions_remain_controller_backed() {
        std::vector<std::string> actions = {"start", "status", "stop"};
        for (const auto& action : actions) {
            std::string cmd = CONTROLLER + " " + action + " @name";
            if (text.find(cmd) == std::string::npos) {
                throw std::runtime_error("Missing controller command: " + cmd);
            }
        }
        if (text.find("prevents duplicate active monitors") == std::string::npos) {
            throw std::runtime_error("Missing: prevents duplicate active monitors");
        }
        if (text.find("Without the current word `start`") == std::string::npos) {
            throw std::runtime_error("Missing: Without the current word `start`");
        }
    }

    void test_one_shot_response_contract_covers_all_statuses() {
        std::string legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>";
        if (text.find(legacy) == std::string::npos) {
            throw std::runtime_error("Missing legacy response format");
        }
        
        std::string live_format = "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>";
        if (text.find(live_format) == std::string::npos) {
            throw std::runtime_error("Missing live response format");
        }

        std::vector<std::string> expected_strings = {
            "Stream-URLs:",
            "<label> (HLS):",
            "<label> (FLV):",
            "exactly one URL and nothing else",
            "No raw URL appears in plain text"
        };

        std::string single_spaced_text = normalize_text(text);
        for (const auto& expected : expected_strings) {
            if (single_spaced_text.find(expected) == std::string::npos) {
                throw std::runtime_error("Missing: " + expected);
            }
        }

        std::vector<std::string> statuses = {
            "live", "offline", "restricted", "overloaded",
            "dependency_missing", "technical_error"
        };
        for (const auto& status : statuses) {
            if (text.find(status) == std::string::npos) {
                throw std::runtime_error("Missing status: " + status);
            }
        }
    }

    void test_invalid_current_input_is_not_taken_from_history() {
        if (text.find("Derive the action, handle, hours, and poll interval only") == std::string::npos) {
            throw std::runtime_error("Missing derivation instruction");
        }
        if (text.find("Never take them from") == std::string::npos) {
            throw std::runtime_error("Missing history restriction");
        }
    }
};

int main() {
    try {
        MonitorSkillContractTests tests;
        tests.setUp();

        tests.test_bare_handle_uses_dispatcher_as_first_tool_call();
        tests.test_slash_command_bypasses_the_model();
        tests.test_no_preliminary_playwright_or_dependency_probe();
        tests.test_direct_exec_without_shell_wrapper();
        tests.test_success_json_wins_over_trailing_diagnostics();
        tests.test_running_dispatcher_is_polled_without_restart();
        tests.test_monitor_actions_remain_controller_backed();
        tests.test_one_shot_response_contract_covers_all_statuses();
        tests.test_invalid_current_input_is_not_taken_from_history();

        std::cout << "All tests passed!" << std::endl;
        return 0;
    } catch (const std::exception& e) {
        std::cerr << "Test failed: " << e.what() << std::endl;
        return 1;
    }
}
