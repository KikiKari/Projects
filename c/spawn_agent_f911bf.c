// abstraction-provenance: {"artifact_sha256": "f28101c398187f1b15923269354d5260ba0156d07da2c62345a9bcceaa12f26e", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "c"}
// spawn_agent.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <getopt.h>
#include <sys/stat.h>
#include <sys/types.h>

#define WORKSPACE "/home/openclaw/.openclaw/workspace"
#define MAX_MODELS 100
#define MAX_MODEL_NAME 256

// Globale Variablen für verfügbare Modelle
char models[MAX_MODELS][MAX_MODEL_NAME];
int model_count = 0;

// Struktur für die Konfiguration
typedef struct {
    char task[1024];
    char label[256];
    char model[256];
    char thinking[50];
    int timeout;
    int thread;
    char mode[50];
} SpawnConfig;

// Funktion zur Initialisierung der Modelle (Dummy-Implementierung)
void init_models() {
    // In Python wird configured_models() aufgerufen
    // Hier simulieren wir einige Beispielmodelle
    strcpy(models[0], "openrouter/anthropic/claude-haiku-4.5");
    strcpy(models[1], "openai/gpt-4");
    strcpy(models[2], "mistral/mistral-medium");
    model_count = 3;
}

// Prüfung, ob ein Modell gültig ist
int is_valid_model(const char* model) {
    for (int i = 0; i < model_count; i++) {
        if (strcmp(models[i], model) == 0) {
            return 1;
        }
    }
    return 0;
}

// Erstellt die Konfiguration für sessions_spawn
SpawnConfig get_spawn_config(const char* task, const char* label, const char* model, 
                             const char* thinking, int timeout, int thread, const char* mode) {
    SpawnConfig config;
    
    strcpy(config.task, task);
    strcpy(config.label, label ? label : "");
    strcpy(config.model, model && is_valid_model(model) ? model : "");
    strcpy(config.thinking, thinking ? thinking : "");
    config.timeout = timeout;
    config.thread = thread;
    strcpy(config.mode, mode ? mode : "run");
    
    // Thread erfordert Session-Modus
    if (thread && strcmp(mode, "run") == 0) {
        strcpy(config.mode, "session");
    }
    
    return config;
}

// Gibt das äquivalente Tool-Kommando aus
void print_spawn_command(SpawnConfig config) {
    printf("\n🛠️  Tool-Aufruf:\n");
    printf("==================================================\n");
    printf("sessions_spawn(\n");
    
    printf("    task=\"%s\"\n", config.task);
    
    if (strlen(config.label) > 0) {
        printf("    label=\"%s\"\n", config.label);
    }
    
    if (strlen(config.model) > 0) {
        printf("    model=\"%s\"\n", config.model);
    }
    
    if (strlen(config.thinking) > 0) {
        printf("    thinking=\"%s\"\n", config.thinking);
    }
    
    if (config.timeout > 0) {
        printf("    runTimeoutSeconds=%d\n", config.timeout);
    }
    
    if (config.thread) {
        printf("    thread=True\n");
    }
    
    printf("    mode=\"%s\"\n", config.mode);
    printf(")\n");
    printf("==================================================\n");
}

// Gibt das äquivalente Slash-Kommando aus
void print_slash_command(SpawnConfig config) {
    printf("\n💬 Slash Command:\n");
    printf("==================================================\n");
    
    const char* label = strlen(config.label) > 0 ? config.label : "agent";
    printf("/subagents spawn %s \"%s\"", label, config.task);
    
    if (strlen(config.model) > 0) {
        printf(" --model %s", config.model);
    }
    
    if (strlen(config.thinking) > 0) {
        printf(" --thinking %s", config.thinking);
    }
    
    printf("\n");
    printf("==================================================\n");
}

// Speichert die Konfiguration als JSON-Datei
void save_json_config(SpawnConfig config, const char* filename) {
    FILE* file = fopen(filename, "w");
    if (!file) {
        fprintf(stderr, "Fehler beim Öffnen der Datei %s\n", filename);
        return;
    }
    
    fprintf(file, "{\n");
    fprintf(file, "  \"task\": \"%s\"", config.task);
    
    if (strlen(config.label) > 0) {
        fprintf(file, ",\n  \"label\": \"%s\"", config.label);
    }
    
    if (strlen(config.model) > 0) {
        fprintf(file, ",\n  \"model\": \"%s\"", config.model);
    }
    
    if (strlen(config.thinking) > 0) {
        fprintf(file, ",\n  \"thinking\": \"%s\"", config.thinking);
    }
    
    if (config.timeout > 0) {
        fprintf(file, ",\n  \"runTimeoutSeconds\": %d", config.timeout);
    }
    
    if (config.thread) {
        fprintf(file, ",\n  \"thread\": true");
    }
    
    fprintf(file, ",\n  \"mode\": \"%s\"", config.mode);
    fprintf(file, "\n}\n");
    
    fclose(file);
    printf("💾 Gespeichert: %s\n", filename);
}

// Druckt die Konfiguration als JSON
void print_json_config(SpawnConfig config) {
    printf("\n📄 JSON:\n");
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
    
    printf(",\n  \"mode\": \"%s\"", config.mode);
    printf("\n}\n");
}

int main(int argc, char* argv[]) {
    // Initialisiere die Modelle
    init_models();
    
    // Standardwerte
    char task[1024] = "";
    char label[256] = "";
    char model[256] = "";
    char thinking[50] = "";
    int timeout = 900;
    int thread = 0;
    char mode[50] = "run";
    char output[50] = "tool";
    
    // Kommandozeilenoptionen
    static struct option long_options[] = {
        {"task", required_argument, 0, 't'},
        {"label", required_argument, 0, 'l'},
        {"model", required_argument, 0, 'm'},
        {"thinking", required_argument, 0, 0},
        {"timeout", required_argument, 0, 0},
        {"thread", no_argument, 0, 0},
        {"mode", required_argument, 0, 0},
        {"output", required_argument, 0, 'o'},
        {0, 0, 0, 0}
    };
    
    int option_index = 0;
    int c;
    
    while ((c = getopt_long(argc, argv, "t:l:m:o:", long_options, &option_index)) != -1) {
        switch (c) {
            case 't':
                strncpy(task, optarg, sizeof(task) - 1);
                break;
            case 'l':
                strncpy(label, optarg, sizeof(label) - 1);
                break;
            case 'm':
                strncpy(model, optarg, sizeof(model) - 1);
                break;
            case 'o':
                strncpy(output, optarg, sizeof(output) - 1);
                break;
            case 0:
                if (strcmp(long_options[option_index].name, "thinking") == 0) {
                    strncpy(thinking, optarg, sizeof(thinking) - 1);
                } else if (strcmp(long_options[option_index].name, "timeout") == 0) {
                    timeout = atoi(optarg);
                } else if (strcmp(long_options[option_index].name, "thread") == 0) {
                    thread = 1;
                } else if (strcmp(long_options[option_index].name, "mode") == 0) {
                    strncpy(mode, optarg, sizeof(mode) - 1);
                }
                break;
            default:
                fprintf(stderr, "Ungültige Option\n");
                exit(EXIT_FAILURE);
        }
    }
    
    // Task ist erforderlich
    if (strlen(task) == 0) {
        fprintf(stderr, "Fehler: --task/-t ist erforderlich\n");
        fprintf(stderr, "Verwendung: %s --task \"Aufgabenbeschreibung\" [Optionen]\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    // Erstelle die Konfiguration
    SpawnConfig config = get_spawn_config(task, label, model, thinking, timeout, thread, mode);
    
    // Drucke die Konfiguration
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
    
    printf(",\n  \"mode\": \"%s\"", config.mode);
    printf("\n}\n");
    
    // Ausgabeformat bestimmen
    if (strcmp(output, "tool") == 0) {
        print_spawn_command(config);
    } else if (strcmp(output, "slash") == 0) {
        print_slash_command(config);
    } else if (strcmp(output, "json") == 0) {
        print_json_config(config);
        
        // Speichere als Datei
        char filename[512];
        snprintf(filename, sizeof(filename), "/tmp/subagent_%s.json", 
                 strlen(config.label) > 0 ? config.label : "spawn");
        save_json_config(config, filename);
    }
    
    return 0;
}
