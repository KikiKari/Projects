// abstraction-provenance: {"artifact_sha256": "3ddd17d058e25053c46312e2cdeb568b9310dfcb17b0abab6ce38ff348f8105a", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "c"}
// model_phases.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <time.h>
#include <errno.h>

#define MAX_PHASES 3
#define MAX_MODELS_PER_PHASE 5
#define MAX_NODES 100
#define MAX_PENDING_ENTRIES 1000
#define MAX_STRING_LEN 256

typedef struct {
    char *models[MAX_MODELS_PER_PHASE];
    int model_count;
} PhaseModelList;

typedef struct {
    char name[MAX_STRING_LEN];
    PhaseModelList models;
} PhaseModels;

PhaseModels PHASE_MODELS[MAX_PHASES] = {
    {"external", {{"openrouter/deepseek/deepseek-v4.1-flash-1017",
                   "openrouter/z-ai/glm-5.3",
                   "openrouter/qwen/qwen3-coder-next",
                   "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
                   "openai/gpt-6-luna"}, 5}},
    {"hybrid", {{"ollama/gemma4:12b", "ollama/qwen3.5:9b",
                 "openai/gpt-6-luna",
                 "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
                 "openrouter/auto-code"}, 5}},
    {"local", {{"ollama/mimo-v2.6:9b", "ollama/qwen3.5:9b", "ollama/gemma4:12b",
                "ollama/qwen3.5:4b", "ollama/gemma4:e4b"}, 5}}
};

typedef struct {
    bool external_finished;
    bool hybrid_finished;
} NodeState;

typedef struct {
    char model_phase[MAX_STRING_LEN];
    char model_cycle[MAX_STRING_LEN];
} Job;

typedef struct {
    char status[MAX_STRING_LEN];
    Job *job;
    double failed_at;
    char failure_reason[MAX_STRING_LEN];
    bool accepted;
} PendingEntry;

typedef struct {
    double start;
    double ende;
    char nodes[MAX_NODES][MAX_STRING_LEN];
    int node_count;
    NodeState status[MAX_NODES];
    char prioritaet[MAX_STRING_LEN];
    bool has_priority;
} Cycle;

typedef struct {
    Cycle *modellzyklus;
    PendingEntry pending_collection[MAX_PENDING_ENTRIES];
    int pending_count;
    char pending_collection_name[MAX_STRING_LEN];
} State;

typedef struct {
    int erzeugt;
    int uebersprungen;
    int verworfen;
    int dateien;
    int nicht_zugeordnet;
    bool node_nicht_verfuegbar;
    bool zeitfenster_abgelaufen;
    int gestartet;
} PassResult;

int find_phase_index(const char *phase) {
    for (int i = 0; i < MAX_PHASES; i++) {
        if (strcmp(PHASE_MODELS[i].name, phase) == 0) {
            return i;
        }
    }
    return -1;
}

char **models_for_phase(const char *phase, const char *override, int *out_count) {
    int idx = find_phase_index(phase);
    if (idx < 0) {
        fprintf(stderr, "unknown translation phase\n");
        exit(EXIT_FAILURE);
    }
    
    PhaseModelList *list = &PHASE_MODELS[idx].models;
    if (override) {
        char **result = malloc(sizeof(char*));
        result[0] = strdup(override);
        *out_count = 1;
        return result;
    }
    
    char **result = malloc(list->model_count * sizeof(char*));
    for (int i = 0; i < list->model_count; i++) {
        result[i] = strdup(list->models[i]);
    }
    *out_count = list->model_count;
    return result;
}

void free_models(char **models, int count) {
    for (int i = 0; i < count; i++) {
        free(models[i]);
    }
    free(models);
}

const char *next_phase(NodeState *node_state, double cycle_end, double now) {
    if (now >= cycle_end) return NULL;
    if (!node_state->external_finished) return "external";
    if (!node_state->hybrid_finished) return "hybrid";
    return "local";
}

void finish_phase(NodeState *node_state, const char *phase) {
    if (strcmp(phase, "external") == 0) {
        node_state->external_finished = true;
    } else if (strcmp(phase, "hybrid") == 0) {
        if (!node_state->external_finished) {
            fprintf(stderr, "external phase has not finished\n");
            exit(EXIT_FAILURE);
        }
        node_state->hybrid_finished = true;
    } else if (strcmp(phase, "local") != 0) {
        fprintf(stderr, "unknown translation phase\n");
        exit(EXIT_FAILURE);
    }
}

bool can_retry_failed(PendingEntry *entry, const char *phase, double now) {
    if (!entry || strcmp(entry->status, "failed") != 0) return false;
    if (!entry->job) return false;
    
    const char *old = entry->job->model_phase;
    if ((strcmp(old, "external") == 0 && strcmp(phase, "hybrid") == 0) ||
        (strcmp(old, "hybrid") == 0 && strcmp(phase, "local") == 0)) {
        return true;
    }
    
    double failed_at = entry->failed_at;
    bool retryable_capacity = strcmp(entry->failure_reason, "worker_capacity") == 0;
    double current_time = (now > 0) ? now : time(NULL);
    
    return (strcmp(old, phase) == 0 && 
            (strcmp(phase, "local") == 0 || retryable_capacity) &&
            failed_at > 0 &&
            current_time - failed_at >= 300);
}

int find_node_index(Cycle *cycle, const char *node) {
    for (int i = 0; i < cycle->node_count; i++) {
        if (strcmp(cycle->nodes[i], node) == 0) return i;
    }
    return -1;
}

NodeState *get_node_state(Cycle *cycle, const char *node) {
    int idx = find_node_index(cycle, node);
    if (idx < 0) return NULL;
    return &cycle->status[idx];
}

PassResult run_gateway_cycle(State *state, char **nodes, int node_count, 
                             char **local_nodes, int local_node_count,
                             PassResult (*run_pass)(const char*, const char*, double),
                             void (*save)(State*),
                             double (*clock_func)(void),
                             void (*sleep_func)(double),
                             double duration,
                             const char *pending_collection_name,
                             const char *priority) {
    if (duration <= 0) {
        fprintf(stderr, "cycle duration must be positive\n");
        exit(EXIT_FAILURE);
    }
    
    double now = clock_func();
    Cycle *cycle = state->modellzyklus;
    
    if (!cycle || now >= cycle->ende) {
        cycle = calloc(1, sizeof(Cycle));
        cycle->start = now;
        cycle->ende = now + duration;
        cycle->node_count = 0;
        
        for (int i = 0; i < node_count && i < MAX_NODES; i++) {
            bool exists = false;
            for (int j = 0; j < cycle->node_count; j++) {
                if (strcmp(cycle->nodes[j], nodes[i]) == 0) {
                    exists = true;
                    break;
                }
            }
            if (!exists) {
                strncpy(cycle->nodes[cycle->node_count], nodes[i], MAX_STRING_LEN - 1);
                cycle->node_count++;
            }
        }
        
        if (priority) {
            strncpy(cycle->prioritaet, priority, MAX_STRING_LEN - 1);
            cycle->has_priority = true;
        }
        
        state->modellzyklus = cycle;
        strncpy(state->pending_collection_name, pending_collection_name, MAX_STRING_LEN - 1);
        save(state);
    }
    
    PassResult totals = {0};
    int unassigned = 0;
    
    auto void add_result(PassResult *result) {
        totals.erzeugt += result->erzeugt;
        totals.uebersprungen += result->uebersprungen;
        totals.verworfen += result->verworfen;
        totals.dateien += result->dateien;
        unassigned += result->nicht_zugeordnet;
    }
    
    auto PassResult finish_cycle() {
        int unresolved = 0;
        for (int i = 0; i < state->pending_count; i++) {
            PendingEntry *entry = &state->pending_collection[i];
            if (!entry->job) continue;
            if (strcmp(entry->job->model_cycle, "") == 0) continue;
            double cycle_start = atof(entry->job->model_cycle);
            if (cycle_start != cycle->start) continue;
            if (strcmp(entry->status, "completed") != 0 || !entry->accepted) {
                unresolved++;
            }
        }
        
        int unfinished_nodes = 0;
        for (int i = 0; i < cycle->node_count; i++) {
            NodeState *ns = &cycle->status[i];
            if (!ns->external_finished || !ns->hybrid_finished) {
                unfinished_nodes++;
            }
        }
        
        totals.verworfen = unassigned + unresolved + unfinished_nodes;
        return totals;
    }
    
    while (clock_func() < cycle->ende) {
        for (int phase_idx = 0; phase_idx < 2; phase_idx++) {
            const char *phase = (phase_idx == 0) ? "external" : "hybrid";
            for (int node_idx = 0; node_idx < cycle->node_count; node_idx++) {
                if (clock_func() >= cycle->ende) return finish_cycle();
                
                const char *node = cycle->nodes[node_idx];
                NodeState *node_state = &cycle->status[node_idx];
                
                char finished_flag[MAX_STRING_LEN];
                snprintf(finished_flag, MAX_STRING_LEN, "%s_finished", phase);
                bool is_finished = (phase_idx == 0) ? node_state->external_finished : node_state->hybrid_finished;
                if (is_finished) continue;
                
                if (phase_idx == 1 && !node_state->external_finished) continue;
                
                PassResult result = run_pass(node, phase, cycle->ende);
                add_result(&result);
                
                if (result.zeitfenster_abgelaufen) return finish_cycle();
                
                if (!result.node_nicht_verfuegbar && result.gestartet > 0) {
                    finish_phase(node_state, phase);
                    save(state);
                }
            }
        }
        
        int progress = 0;
        bool failed = false;
        
        for (int node_idx = 0; node_idx < cycle->node_count; node_idx++) {
            if (clock_func() >= cycle->ende) break;
            
            const char *node = cycle->nodes[node_idx];
            
            bool is_local = false;
            for (int i = 0; i < local_node_count; i++) {
                if (strcmp(local_nodes[i], node) == 0) {
                    is_local = true;
                    break;
                }
            }
            if (!is_local) continue;
            
            NodeState *node_state = &cycle->status[node_idx];
            if (!node_state->hybrid_finished) continue;
            
            PassResult result = run_pass(node, "local", cycle->ende);
            add_result(&result);
            progress += result.erzeugt;
            failed = failed || result.verworfen > 0 || result.node_nicht_verfuegbar;
            
            if (result.zeitfenster_abgelaufen) return finish_cycle();
        }
        
        if (progress == 0) {
            bool pending = false;
            for (int i = 0; i < state->pending_count; i++) {
                PendingEntry *entry = &state->pending_collection[i];
                if (strcmp(entry->status, "failed") != 0) continue;
                if (!entry->job) continue;
                const char *model_phase = entry->job->model_phase;
                if (strcmp(model_phase, "external") != 0 && 
                    strcmp(model_phase, "hybrid") != 0 && 
                    strcmp(model_phase, "local") != 0) continue;
                if (entry->failed_at < cycle->start) continue;
                pending = true;
                break;
            }
            
            if (!failed && !pending) break;
            
            double remaining = cycle->ende - clock_func();
            if (remaining <= 0) break;
            sleep_func(remaining < 300 ? remaining : 300);
        }
    }
    
    return finish_cycle();
}

void free_state(State *state) {
    if (state->modellzyklus) {
        free(state->modellzyklus);
        state->modellzyklus = NULL;
    }
    for (int i = 0; i < state->pending_count; i++) {
        if (state->pending_collection[i].job) {
            free(state->pending_collection[i].job);
        }
    }
}

State *create_state() {
    State *state = calloc(1, sizeof(State));
    strncpy(state->pending_collection_name, "auftraege", MAX_STRING_LEN - 1);
    return state;
}

void destroy_state(State *state) {
    free_state(state);
    free(state);
}
