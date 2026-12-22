// abstraction-provenance: {"artifact_sha256": "df4a1197fc996a827892485dd001e2b044f746397169587b9949944abda5d88c", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "cpp"}
// model_phases.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

#include <map>
#include <vector>
#include <string>
#include <optional>
#include <functional>
#include <chrono>
#include <thread>
#include <algorithm>
#include <stdexcept>
#include <variant>
#include <iostream>

namespace model_phases {

using TimePoint = double; // seconds since epoch

const std::map<std::string, std::vector<std::string>> PHASE_MODELS = {
    {"external", {
        "openrouter/deepseek/deepseek-v4.1-flash-1017",
        "openrouter/z-ai/glm-5.3",
        "openrouter/qwen/qwen3-coder-next",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openai/gpt-6-luna"
    }},
    {"hybrid", {
        "ollama/gemma4:12b", "ollama/qwen3.5:9b",
        "openai/gpt-6-luna",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openrouter/auto-code"
    }},
    {"local", {
        "ollama/mimo-v2.6:9b", "ollama/qwen3.5:9b", "ollama/gemma4:12b",
        "ollama/qwen3.5:4b", "ollama/gemma4:e4b"
    }}
};

struct PhaseStatus {
    bool external_finished = false;
    bool hybrid_finished = false;
};

struct Cycle {
    TimePoint start = 0;
    TimePoint ende = 0;
    std::vector<std::string> nodes;
    std::map<std::string, PhaseStatus> status;
    std::optional<int> prioritaet;
};

struct Job {
    std::string model_phase;
    TimePoint model_cycle = 0;
};

struct Entry {
    std::string status;
    Job job;
    TimePoint failed_at = 0;
    std::string failure_reason;
    bool accepted = false;
};

struct State {
    Cycle modellzyklus;
    std::map<std::string, Entry> auftraege; // default pending collection
};

struct PassResult {
    int erzeugt = 0;
    int uebersprungen = 0;
    int verworfen = 0;
    int dateien = 0;
    int nicht_zugeordnet = 0;
    int gestartet = 1;
    bool node_nicht_verfuegbar = false;
    bool zeitfenster_abgelaufen = false;
};

using ClockFn = std::function<TimePoint()>;
using SleepFn = std::function<void(double)>;
using RunPassFn = std::function<PassResult(const std::string&, const std::string&, TimePoint)>;
using SaveFn = std::function<void(State&)>;

std::vector<std::string> models_for_phase(const std::string& phase, const std::optional<std::string>& override = std::nullopt) {
    auto it = PHASE_MODELS.find(phase);
    if (it == PHASE_MODELS.end()) {
        throw std::invalid_argument("unknown translation phase");
    }
    if (override) {
        return {*override};
    }
    return it->second;
}

std::optional<std::string> next_phase(const PhaseStatus& node_state, TimePoint cycle_end, TimePoint now) {
    if (now >= cycle_end) {
        return std::nullopt;
    }
    if (!node_state.external_finished) {
        return "external";
    }
    if (!node_state.hybrid_finished) {
        return "hybrid";
    }
    return "local";
}

void finish_phase(PhaseStatus& node_state, const std::string& phase) {
    if (phase == "external") {
        node_state.external_finished = true;
    } else if (phase == "hybrid") {
        if (!node_state.external_finished) {
            throw std::invalid_argument("external phase has not finished");
        }
        node_state.hybrid_finished = true;
    } else if (phase != "local") {
        throw std::invalid_argument("unknown translation phase");
    }
}

bool can_retry_failed(const Entry& entry, const std::string& phase, std::optional<TimePoint> now = std::nullopt) {
    if (entry.status != "failed") {
        return false;
    }
    const std::string& old = entry.job.model_phase;
    if ((old == "external" && phase == "hybrid") || (old == "hybrid" && phase == "local")) {
        return true;
    }
    bool retryable_capacity = entry.failure_reason == "worker_capacity";
    TimePoint current = now.value_or(std::chrono::duration<double>(std::chrono::system_clock::now().time_since_epoch()).count());
    return (old == phase && (phase == "local" || retryable_capacity)
            && entry.failed_at > 0
            && current - entry.failed_at >= 300);
}

struct Totals {
    int erzeugt = 0;
    int uebersprungen = 0;
    int verworfen = 0;
    int dateien = 0;
};

Totals run_gateway_cycle(State& state,
                         const std::vector<std::string>& nodes,
                         const std::vector<std::string>& local_nodes,
                         RunPassFn run_pass,
                         SaveFn save,
                         ClockFn clock = []() { return std::chrono::duration<double>(std::chrono::system_clock::now().time_since_epoch()).count(); },
                         SleepFn sleep = [](double sec) { std::this_thread::sleep_for(std::chrono::duration<double>(sec)); },
                         double duration = 6 * 60 * 60,
                         const std::string& pending_collection = "auftraege",
                         std::optional<int> priority = std::nullopt) {
    if (duration <= 0) {
        throw std::invalid_argument("cycle duration must be positive");
    }
    TimePoint now = clock();
    Cycle& cycle = state.modellzyklus;
    if (cycle.nodes.empty() || now >= cycle.ende) {
        cycle = Cycle{};
        cycle.start = now;
        cycle.ende = now + duration;
        cycle.nodes = nodes;
        // remove duplicates while preserving order
        std::vector<std::string> unique_nodes;
        std::map<std::string, bool> seen;
        for (const auto& n : nodes) {
            if (!seen[n]) {
                seen[n] = true;
                unique_nodes.push_back(n);
            }
        }
        cycle.nodes = std::move(unique_nodes);
        if (priority) {
            cycle.prioritaet = *priority;
        }
        state.modellzyklus = cycle;
        save(state);
    }

    Totals totals{};
    int unassigned = 0;

    auto add = [&](const PassResult& result) {
        totals.erzeugt += result.erzeugt;
        totals.uebersprungen += result.uebersprungen;
        totals.verworfen += result.verworfen;
        totals.dateien += result.dateien;
        unassigned += result.nicht_zugeordnet;
    };

    auto finish = [&]() -> Totals {
        int unresolved = 0;
        for (const auto& [_, entry] : state.auftraege) {
            if (entry.job.model_cycle != cycle.start) continue;
            if (entry.status != "completed" || !entry.accepted) {
                unresolved++;
            }
        }
        int unfinished_nodes = 0;
        for (const auto& node : cycle.nodes) {
            auto it = cycle.status.find(node);
            if (it == cycle.status.end()) {
                unfinished_nodes++;
                continue;
            }
            const PhaseStatus& ns = it->second;
            if (!ns.external_finished || !ns.hybrid_finished) {
                unfinished_nodes++;
            }
        }
        totals.verworfen = unassigned + unresolved + unfinished_nodes;
        return totals;
    };

    while (clock() < cycle.ende) {
        for (const std::string& phase : {"external", "hybrid"}) {
            for (const std::string& node : cycle.nodes) {
                if (clock() >= cycle.ende) {
                    return finish();
                }
                PhaseStatus& node_state = cycle.status[node]; // default constructs if missing
                if (phase == "external" && node_state.external_finished) continue;
                if (phase == "hybrid") {
                    if (node_state.hybrid_finished) continue;
                    if (!node_state.external_finished) continue;
                }
                PassResult result = run_pass(node, phase, cycle.ende);
                add(result);
                if (result.zeitfenster_abgelaufen) {
                    return finish();
                }
                if (!result.node_nicht_verfuegbar && result.gestartet > 0) {
                    finish_phase(node_state, phase);
                    save(state);
                }
            }
        }

        int progress = 0;
        bool failed = false;
        for (const std::string& node : cycle.nodes) {
            if (clock() >= cycle.ende) break;
            if (std::find(local_nodes.begin(), local_nodes.end(), node) == local_nodes.end()) continue;
            auto it = cycle.status.find(node);
            if (it == cycle.status.end() || !it->second.hybrid_finished) continue;
            PassResult result = run_pass(node, "local", cycle.ende);
            add(result);
            progress += result.erzeugt;
            failed = failed || (result.verworfen > 0) || result.node_nicht_verfuegbar;
            if (result.zeitfenster_abgelaufen) {
                return finish();
            }
        }

        if (progress == 0) {
            bool pending = false;
            for (const auto& [_, entry] : state.auftraege) {
                if (entry.status != "failed") continue;
                const std::string& mp = entry.job.model_phase;
                if (mp != "external" && mp != "hybrid" && mp != "local") continue;
                if (entry.failed_at < cycle.start) continue;
                pending = true;
                break;
            }
            if (!failed && !pending) {
                break;
            }
            double remaining = cycle.ende - clock();
            if (remaining <= 0) break;
            sleep(std::min(300.0, remaining));
        }
    }
    return finish();
}

} // namespace model_phases
