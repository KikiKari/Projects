// abstraction-provenance: {"artifact_sha256": "422161a8523e21001cf229ae1d747685fd4952c31b3b471bcccdde72643e5095", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "c"}
// test-skill-contract.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>

#define SKILL_PATH "../SKILL.md"
#define DISPATCHER "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
#define CONTROLLER "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"

char *read_file(const char *filename) {
    FILE *file = fopen(filename, "rb");
    if (!file) {
        perror("Failed to open file");
        return NULL;
    }

    fseek(file, 0, SEEK_END);
    long length = ftell(file);
    fseek(file, 0, SEEK_SET);

    char *content = malloc(length + 1);
    if (!content) {
        fclose(file);
        return NULL;
    }

    fread(content, 1, length, file);
    content[length] = '\0';
    fclose(file);
    return content;
}

char *normalize_text(const char *text) {
    size_t len = strlen(text);
    char *normalized = malloc(len + 1);
    if (!normalized) return NULL;

    size_t j = 0;
    for (size_t i = 0; i < len; i++) {
        if (text[i] != ' ' && text[i] != '\n' && text[i] != '\t') {
            normalized[j++] = text[i];
        } else if (j > 0 && normalized[j-1] != ' ') {
            normalized[j++] = ' ';
        }
    }
    normalized[j] = '\0';
    return normalized;
}

int contains_substring(const char *text, const char *substring) {
    return strstr(text, substring) != NULL;
}

void test_bare_handle_uses_dispatcher_as_first_tool_call(const char *text, const char *normalized_text) {
    assert(contains_substring(normalized_text, "dispatcherexecmustbethefirsttoolcall"));
    assert(contains_substring(text, DISPATCHER));
    assert(contains_substring(text, "Abarehandleneverstartsadaemon"));
}

void test_slash_command_bypasses_the_model(const char *text) {
    const char *expected[] = {
        "command-dispatch:tool",
        "command-tool:tiktok_live_mon_command",
        "command-arg-mode:raw"
    };
    int count = sizeof(expected) / sizeof(expected[0]);
    
    for (int i = 0; i < count; i++) {
        assert(contains_substring(text, expected[i]));
    }
}

void test_no_preliminary_playwright_or_dependency_probe(const char *normalized_text) {
    const char *expected[] = {
        "Beforethisdispatchercall,donotinvokeorinspect",
        "`tiktok-check-profile.js`",
        "Donotattempttoinstallorrepairbrowserdependencies",
        "failedpreliminarytoolcall"
    };
    int count = sizeof(expected) / sizeof(expected[0]);
    
    for (int i = 0; i < count; i++) {
        assert(contains_substring(normalized_text, expected[i]));
    }
}

void test_direct_exec_without_shell_wrapper(const char *normalized_text) {
    const char *expected[] = {
        "Invokethatexecutabledirectlyastheexeccommand",
        "Donotinvoke`bash`",
        "`bash-lc`",
        "wrappermustnotbeattemptedinthefirstplace"
    };
    int count = sizeof(expected) / sizeof(expected[0]);
    
    for (int i = 0; i < count; i++) {
        assert(contains_substring(normalized_text, expected[i]));
    }
}

void test_success_json_wins_over_trailing_diagnostics(const char *normalized_text) {
    const char *expected[] = {
        "displaythefinalstdoutJSONbeforetrailingsderrordiagnostics",
        "regardlessofitsvisualposition",
        "thetoolexecutionsucceeded",
        "Neversucharesulwithagenerictool-failuremessage",
        "`node_available`"
    };
    int count = sizeof(expected) / sizeof(expected[0]);
    
    for (int i = 0; i < count; i++) {
        assert(contains_substring(normalized_text, expected[i]));
    }
}

void test_running_dispatcher_is_polled_without_restart(const char *text) {
    const char *expected[] = {
        "Startexactlyonedispatcherexecperrequest",
        "donotrundexec",
        "sessionId:\"NAME\"",
        "Continuepollingthatsamenameuntilcompletion"
    };
    int count = sizeof(expected) / sizeof(expected[0]);
    
    for (int i = 0; i < count; i++) {
        assert(contains_substring(text, expected[i]));
    }
}

void test_monitor_actions_remain_controller_backed(const char *text) {
    const char *actions[] = {"start", "status", "stop"};
    int count = sizeof(actions) / sizeof(actions[0]);
    
    for (int i = 0; i < count; i++) {
        char command[256];
        snprintf(command, sizeof(command), "%s %s @name", CONTROLLER, actions[i]);
        assert(contains_substring(text, command));
    }
    
    assert(contains_substring(text, "prevents duplicate active monitors"));
    assert(contains_substring(text, "Without the current word `start`"));
}

void test_one_shot_response_contract_covers_all_statuses(const char *text) {
    const char *legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>";
    assert(contains_substring(text, legacy));
    
    const char *live = "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>";
    assert(contains_substring(text, live));
    
    const char *expected[] = {
        "Stream-URLs:",
        "<label>(HLS):",
        "<label>(FLV):",
        "exactlyoneURLandnothingelse",
        "NorawURLappearsinplaintext"
    };
    int count = sizeof(expected) / sizeof(expected[0]);
    
    char *normalized = normalize_text(text);
    for (int i = 0; i < count; i++) {
        assert(contains_substring(normalized, expected[i]));
    }
    free(normalized);
    
    const char *statuses[] = {
        "live", "offline", "restricted", "overloaded",
        "dependency_missing", "technical_error"
    };
    count = sizeof(statuses) / sizeof(statuses[0]);
    
    for (int i = 0; i < count; i++) {
        assert(contains_substring(text, statuses[i]));
    }
}

void test_invalid_current_input_is_not_taken_from_history(const char *text) {
    assert(contains_substring(text, "Derivetheaction,handle,hours,andpollintervalonly"));
    assert(contains_substring(text, "Nevertakethemfrom"));
}

int main() {
    char *text = read_file(SKILL_PATH);
    if (!text) {
        fprintf(stderr, "Failed to read SKILL.md\n");
        return 1;
    }
    
    char *normalized_text = normalize_text(text);
    if (!normalized_text) {
        free(text);
        fprintf(stderr, "Failed to normalize text\n");
        return 1;
    }
    
    test_bare_handle_uses_dispatcher_as_first_tool_call(text, normalized_text);
    test_slash_command_bypasses_the_model(text);
    test_no_preliminary_playwright_or_dependency_probe(normalized_text);
    test_direct_exec_without_shell_wrapper(normalized_text);
    test_success_json_wins_over_trailing_diagnostics(normalized_text);
    test_running_dispatcher_is_polled_without_restart(text);
    test_monitor_actions_remain_controller_backed(text);
    test_one_shot_response_contract_covers_all_statuses(text);
    test_invalid_current_input_is_not_taken_from_history(text);
    
    free(text);
    free(normalized_text);
    
    printf("All tests passed!\n");
    return 0;
}
