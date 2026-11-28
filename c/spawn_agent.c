// abstraction-provenance: {"artifact_sha256": "cf09e130214d54d9f11b9440484aceb1b8563b6e05688d40cb6070b4753b6236", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "c"}
// spawn_agent.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <errno.h>
#include <libgen.h>

#define MAX_MODELS 100
#define MAX_MODEL_NAME 256
#define MAX_CONFIG_PATH 512
#define MAX_JSON_SIZE 8192

char models[MAX_MODELS][MAX_MODEL_NAME];
int model_count = 0;

// Forward declarations
void load_models();
void print_error(const char* msg);
char* get_config_path();
int file_exists(const char* path);
char* read_file(const char* path);
void parse_models_from_json(const char* json_content);
int starts_with(const char* str, const char* prefix);
int string_in_array(const char* str, const char* array[], int array_size);
void trim_whitespace(char* str);

typedef struct {
    char task[1024];
    char label[256];
    char model[256];
    char thinking[256];
    int timeout;
    int thread;
    char mode[256];
} SpawnConfig;

void get_spawn_config(SpawnConfig* config, const char* task, const char* label, 
                      const char* model, const char* thinking, int timeout, 
                      int thread, const char* mode) {
    strncpy(config->task, task, sizeof(config->task) - 1);
    config->task[sizeof(config->task) - 1] = '\0';
    
    if (label) {
        strncpy(config->label, label, sizeof(config->label) - 1);
        config->label[sizeof(config->label) - 1] = '\0';
    } else {
        strcpy(config->label, "");
    }
    
    if (model && string_in_array(model, (const char**)models, model_count)) {
        strncpy(config->model, model, sizeof(config->model) - 1);
        config->model[sizeof(config->model) - 1] = '\0';
    } else {
        strcpy(config->model, "");
    }
    
    if (thinking) {
        strncpy(config->thinking, thinking, sizeof(config->thinking) - 1);
        config->thinking[sizeof(config->thinking) - 1] = '\0';
    } else {
        strcpy(config->thinking, "");
    }
    
    config->timeout = timeout;
    config->thread = thread;
    
    if (thread) {
        strcpy(config->mode, "session");
    } else {
        strncpy(config->mode, mode ? mode : "run", sizeof(config->mode) - 1);
        config->mode[sizeof(config->mode) - 1] = '\0';
    }
}

void print_spawn_command(SpawnConfig* config) {
    printf("\n🛠️  Tool-Aufruf:\n");
    printf("==================================================\n");
    printf("sessions_spawn(\n");
    printf("    task=\"%s\"\n", config->task);
    
    if (strlen(config->label) > 0) {
        printf("    label=\"%s\"\n", config->label);
    }
    
    if (strlen(config->model) > 0) {
        printf("    model=\"%s\"\n", config->model);
    }
    
    if (strlen(config->thinking) > 0) {
        printf("    thinking=\"%s\"\n", config->thinking);
    }
    
    if (config->timeout > 0) {
        printf("    runTimeoutSeconds=%d\n", config->timeout);
    }
    
    if (config->thread) {
        printf("    thread=True\n");
    }
    
    if (strlen(config->mode) > 0) {
        printf("    mode=\"%s\"\n", config->mode);
    }
    
    printf(")\n");
    printf("==================================================\n");
}

void print_slash_command(SpawnConfig* config) {
    char cmd[2048];
    sprintf(cmd, "/subagents spawn %s \"%s\"", 
            strlen(config->label) > 0 ? config->label : "agent", 
            config->task);
    
    if (strlen(config->model) > 0) {
        strcat(cmd, " --model ");
        strcat(cmd, config->model);
    }
    
    if (strlen(config->thinking) > 0) {
        strcat(cmd, " --thinking ");
        strcat(cmd, config->thinking);
    }
    
    printf("\n💬 Slash Command:\n");
    printf("==================================================\n");
    printf("%s\n", cmd);
    printf("==================================================\n");
}

void print_json_output(SpawnConfig* config) {
    printf("\n📄 JSON:\n");
    printf("{\n");
    printf("  \"task\": \"%s\"", config->task);
    
    if (strlen(config->label) > 0) {
        printf(",\n  \"label\": \"%s\"", config->label);
    }
    
    if (strlen(config->model) > 0) {
        printf(",\n  \"model\": \"%s\"", config->model);
    }
    
    if (strlen(config->thinking) > 0) {
        printf(",\n  \"thinking\": \"%s\"", config->thinking);
    }
    
    if (config->timeout > 0) {
        printf(",\n  \"runTimeoutSeconds\": %d", config->timeout);
    }
    
    if (config->thread) {
        printf(",\n  \"thread\": true");
    }
    
    if (strlen(config->mode) > 0) {
        printf(",\n  \"mode\": \"%s\"", config->mode);
    }
    
    printf("\n}\n");
    
    // Save to file
    char filename[512];
    char label_safe[256];
    
    if (strlen(config->label) > 0) {
        strncpy(label_safe, config->label, sizeof(label_safe) - 1);
        label_safe[sizeof(label_safe) - 1] = '\0';
    } else {
        strcpy(label_safe, "spawn");
    }
    
    snprintf(filename, sizeof(filename), "/tmp/subagent_%s.json", label_safe);
    
    FILE* f = fopen(filename, "w");
    if (f) {
        fprintf(f, "{\n");
        fprintf(f, "  \"task\": \"%s\"", config->task);
        
        if (strlen(config->label) > 0) {
            fprintf(f, ",\n  \"label\": \"%s\"", config->label);
        }
        
        if (strlen(config->model) > 0) {
            fprintf(f, ",\n  \"model\": \"%s\"", config->model);
        }
        
        if (strlen(config->thinking) > 0) {
            fprintf(f, ",\n  \"thinking\": \"%s\"", config->thinking);
        }
        
        if (config->timeout > 0) {
            fprintf(f, ",\n  \"runTimeoutSeconds\": %d", config->timeout);
        }
        
        if (config->thread) {
            fprintf(f, ",\n  \"thread\": true");
        }
        
        if (strlen(config->mode) > 0) {
            fprintf(f, ",\n  \"mode\": \"%s\"", config->mode);
        }
        
        fprintf(f, "\n}\n");
        fclose(f);
        printf("💾 Gespeichert: %s\n", filename);
    }
}

void print_usage(const char* prog_name) {
    printf("Verwendung: %s -t AUFTRAG [OPTIONEN]\n", prog_name);
    printf("\n");
    printf("Sub-Agent Spawn Helper\n");
    printf("\n");
    printf("Optionale Argumente:\n");
    printf("  -h, --help            Diese Hilfe anzeigen\n");
    printf("  -t AUFTRAG, --task AUFTRAG\n");
    printf("                        Aufgabenbeschreibung\n");
    printf("  -l LABEL, --label LABEL\n");
    printf("                        Optionaler Label\n");
    printf("  -m MODEL, --model MODEL\n");
    printf("                        KI-Modell (verfügbare Modelle siehe unten)\n");
    printf("  --thinking {low,medium,high}\n");
    printf("                        Thinking Level\n");
    printf("  --timeout SEKUNDEN    Timeout in Sekunden (Standard: 900)\n");
    printf("  --thread              Thread-Binding aktivieren\n");
    printf("  --mode {run,session}  Run mode (Standard: run)\n");
    printf("  -o {tool,slash,json}, --output {tool,slash,json}\n");
    printf("                        Output format (Standard: tool)\n");
    printf("\n");
    printf("Beispiele:\n");
    printf("  %s -t \"Analyze logs\" \n", prog_name);
    printf("  %s -t \"Code review\" -m openai/gpt-5.6-sol --timeout 1800\n", prog_name);
    printf("  %s -t \"Batch process\" -l \"batch-worker\" --thread\n", prog_name);
    printf("\n");
    printf("Verfügbare Modelle:\n");
    for (int i = 0; i < model_count; i++) {
        printf("  %s\n", models[i]);
    }
}

int main(int argc, char* argv[]) {
    // Load models first
    load_models();
    
    if (argc < 2) {
        print_usage(argv[0]);
        return 1;
    }
    
    SpawnConfig config = {0};
    char task[1024] = "";
    char label[256] = "";
    char model[256] = "";
    char thinking[256] = "";
    char mode[256] = "run";
    char output[256] = "tool";
    int timeout = 900;
    int thread = 0;
    int has_task = 0;
    
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "-h") == 0 || strcmp(argv[i], "--help") == 0) {
            print_usage(argv[0]);
            return 0;
        } else if (strcmp(argv[i], "-t") == 0 || strcmp(argv[i], "--task") == 0) {
            if (i + 1 < argc) {
                strncpy(task, argv[++i], sizeof(task) - 1);
                task[sizeof(task) - 1] = '\0';
                has_task = 1;
            } else {
                fprintf(stderr, "Fehler: --task benötigt ein Argument\n");
                return 1;
            }
        } else if (strcmp(argv[i], "-l") == 0 || strcmp(argv[i], "--label") == 0) {
            if (i + 1 < argc) {
                strncpy(label, argv[++i], sizeof(label) - 1);
                label[sizeof(label) - 1] = '\0';
            } else {
                fprintf(stderr, "Fehler: --label benötigt ein Argument\n");
                return 1;
            }
        } else if (strcmp(argv[i], "-m") == 0 || strcmp(argv[i], "--model") == 0) {
            if (i + 1 < argc) {
                strncpy(model, argv[++i], sizeof(model) - 1);
                model[sizeof(model) - 1] = '\0';
            } else {
                fprintf(stderr, "Fehler: --model benötigt ein Argument\n");
                return 1;
            }
        } else if (strcmp(argv[i], "--thinking") == 0) {
            if (i + 1 < argc) {
                strncpy(thinking, argv[++i], sizeof(thinking) - 1);
                thinking[sizeof(thinking) - 1] = '\0';
                
                if (strcmp(thinking, "low") != 0 && 
                    strcmp(thinking, "medium") != 0 && 
                    strcmp(thinking, "high") != 0) {
                    fprintf(stderr, "Fehler: --thinking muss eines sein von: low, medium, high\n");
                    return 1;
                }
            } else {
                fprintf(stderr, "Fehler: --thinking benötigt ein Argument\n");
                return 1;
            }
        } else if (strcmp(argv[i], "--timeout") == 0) {
            if (i + 1 < argc) {
                timeout = atoi(argv[++i]);
            } else {
                fprintf(stderr, "Fehler: --timeout benötigt ein Argument\n");
                return 1;
            }
        } else if (strcmp(argv[i], "--thread") == 0) {
            thread = 1;
        } else if (strcmp(argv[i], "--mode") == 0) {
            if (i + 1 < argc) {
                strncpy(mode, argv[++i], sizeof(mode) - 1);
                mode[sizeof(mode) - 1] = '\0';
                
                if (strcmp(mode, "run") != 0 && strcmp(mode, "session") != 0) {
                    fprintf(stderr, "Fehler: --mode muss eines sein von: run, session\n");
                    return 1;
                }
            } else {
                fprintf(stderr, "Fehler: --mode benötigt ein Argument\n");
                return 1;
            }
        } else if (strcmp(argv[i], "-o") == 0 || strcmp(argv[i], "--output") == 0) {
            if (i + 1 < argc) {
                strncpy(output, argv[++i], sizeof(output) - 1);
                output[sizeof(output) - 1] = '\0';
                
                if (strcmp(output, "tool") != 0 && 
                    strcmp(output, "slash") != 0 && 
                    strcmp(output, "json") != 0) {
                    fprintf(stderr, "Fehler: --output muss eines sein von: tool, slash, json\n");
                    return 1;
                }
            } else {
                fprintf(stderr, "Fehler: --output benötigt ein Argument\n");
                return 1;
            }
        } else {
            fprintf(stderr, "Unbekannte Option: %s\n", argv[i]);
            print_usage(argv[0]);
            return 1;
        }
    }
    
    if (!has_task) {
        fprintf(stderr, "Fehler: --task ist erforderlich\n");
        print_usage(argv[0]);
        return 1;
    }
    
    get_spawn_config(&config, task, strlen(label) > 0 ? label : NULL, 
                     strlen(model) > 0 ? model : NULL, 
                     strlen(thinking) > 0 ? thinking : NULL, 
                     timeout, thread, mode);
    
    printf("✅ Sub-Agent Konfiguration:\n");
    printf("{\n");
    printf("  \"task\": \"%s\"", config.task);
    
    if (strlen(config.label) > 0) {
        printf(",\n  \"label\": \"%s\"", config.label);
    }
    
    if (strlen(config.model) > 0) {
        printf(",\n  \"model\": \"%s\"", config.model);
    }
    
    if (strlen(config.thinking) > 0) {
        printf(",\n  \"thinking\": \"%s\"", config.thinking);
    }
    
    if (config.timeout > 0) {
        printf(",\n  \"runTimeoutSeconds\": %d", config.timeout);
    }
    
    if (config.thread) {
        printf(",\n  \"thread\": true");
    }
    
    if (strlen(config.mode) > 0) {
        printf(",\n  \"mode\": \"%s\"", config.mode);
    }
    
    printf("\n}\n");
    
    if (strcmp(output, "tool") == 0) {
        print_spawn_command(&config);
    } else if (strcmp(output, "slash") == 0) {
        print_slash_command(&config);
    } else if (strcmp(output, "json") == 0) {
        print_json_output(&config);
    }
    
    return 0;
}

// Implementation of helper functions

void print_error(const char* msg) {
    fprintf(stderr, "%s\n", msg);
    exit(1);
}

char* get_config_path() {
    static char path[MAX_CONFIG_PATH];
    char* env_path = getenv("OPENCLAW_CONFIG");
    
    if (env_path && strlen(env_path) > 0) {
        strncpy(path, env_path, sizeof(path) - 1);
        path[sizeof(path) - 1] = '\0';
    } else {
        strcpy(path, "/home/openclaw/.openclaw/openclaw.json");
    }
    
    return path;
}

int file_exists(const char* path) {
    struct stat buffer;
    return (stat(path, &buffer) == 0);
}

char* read_file(const char* path) {
    static char content[MAX_JSON_SIZE];
    FILE* file = fopen(path, "r");
    
    if (!file) {
        return NULL;
    }
    
    size_t bytes_read = fread(content, 1, sizeof(content) - 1, file);
    content[bytes_read] = '\0';
    fclose(file);
    
    return content;
}

void parse_models_from_json(const char* json_content) {
    // Simple JSON parsing for the specific structure we need
    // This is a basic implementation that looks for the model configuration
    
    model_count = 0;
    
    // Look for "agents":{"defaults":{"model":{
    const char* pattern = "\"agents\"";
    const char* pos = strstr(json_content, pattern);
    
    if (!pos) return;
    
    pos = strstr(pos, "\"model\"");
    if (!pos) return;
    
    pos = strchr(pos, '{');
    if (!pos) return;
    
    // Find primary model
    const char* primary_start = strstr(pos, "\"primary\"");
    if (primary_start) {
        primary_start = strchr(primary_start, ':');
        if (primary_start) {
            primary_start++;
            while (*primary_start == ' ' || *primary_start == '\t' || *primary_start == '\n') {
                primary_start++;
            }
            
            if (*primary_start == '"' && model_count < MAX_MODELS) {
                primary_start++;
                const char* end_quote = strchr(primary_start, '"');
                if (end_quote) {
                    int len = end_quote - primary_start;
                    if (len < MAX_MODEL_NAME - 1) {
                        strncpy(models[model_count], primary_start, len);
                        models[model_count][len] = '\0';
                        
                        // Only add non-anthropic models
                        if (strncmp(models[model_count], "anthropic/", 10) != 0) {
                            model_count++;
                        }
                    }
                }
            }
        }
    }
    
    // Find fallbacks array
    const char* fallbacks_start = strstr(pos, "\"fallbacks\"");
    if (fallbacks_start) {
        fallbacks_start = strchr(fallbacks_start, '[');
        if (fallbacks_start) {
            const char* array_end = strchr(fallbacks_start, ']');
            if (array_end) {
                const char* current = fallbacks_start;
                while (current < array_end && model_count < MAX_MODELS) {
                    if (*current == '"') {
                        current++;
                        const char* end_quote = strchr(current, '"');
                        if (end_quote && end_quote < array_end) {
                            int len = end_quote - current;
                            if (len < MAX_MODEL_NAME - 1) {
                                char temp_model[MAX_MODEL_NAME];
                                strncpy(temp_model, current, len);
                                temp_model[len] = '\0';
                                
                                // Check if it's already in our list and not anthropic
                                int found = 0;
                                if (strncmp(temp_model, "anthropic/", 10) != 0) {
                                    for (int i = 0; i < model_count; i++) {
                                        if (strcmp(models[i], temp_model) == 0) {
                                            found = 1;
                                            break;
                                        }
                                    }
                                    
                                    if (!found) {
                                        strcpy(models[model_count], temp_model);
                                        model_count++;
                                    }
                                }
                            }
                            current = end_quote + 1;
                        } else {
                            break;
                        }
                    } else {
                        current++;
                    }
                }
            }
        }
    }
}

void load_models() {
    char* config_path = get_config_path();
    
    if (!file_exists(config_path)) {
        fprintf(stderr, "Fehler: Konfigurationsdatei nicht gefunden: %s\n", config_path);
        exit(1);
    }
    
    char* content = read_file(config_path);
    if (!content) {
        fprintf(stderr, "Fehler: Konnte Konfigurationsdatei nicht lesen: %s\n", config_path);
        exit(1);
    }
    
    parse_models_from_json(content);
    
    if (model_count == 0) {
        fprintf(stderr, "Fehler: Keine allgemein verfügbaren Modelle in %s\n", config_path);
        exit(1);
    }
}

int starts_with(const char* str, const char* prefix) {
    return strncmp(str, prefix, strlen(prefix)) == 0;
}

int string_in_array(const char* str, const char* array[], int array_size) {
    for (int i = 0; i < array_size; i++) {
        if (strcmp(str, array[i]) == 0) {
            return 1;
        }
    }
    return 0;
}

void trim_whitespace(char* str) {
    char* end = str + strlen(str) - 1;
    while (end > str && (*end == ' ' || *end == '\t' || *end == '\n')) {
        end--;
    }
    *(end + 1) = '\0';
}
