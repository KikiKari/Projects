// abstraction-provenance: {"artifact_sha256": "60441d94c30dad3627d49d684b360f42f548454b598b738138507d8f6a605f46", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "c"}
// test-skill-contract.py — portiert nach c
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define TEST_FILE "../SKILL.md"
#define CANONICAL_COMMAND "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"

// Helper function to read file content into a string
char* read_file(const char* filename) {
    FILE *file = fopen(filename, "r");
    if (!file) {
        perror("Failed to open file");
        return NULL;
    }

    // Get file size
    fseek(file, 0, SEEK_END);
    long file_size = ftell(file);
    rewind(file);

    // Allocate memory and read file
    char *buffer = malloc(file_size + 1);
    if (!buffer) {
        fclose(file);
        return NULL;
    }

    fread(buffer, 1, file_size, file);
    buffer[file_size] = '\0';
    fclose(file);
    return buffer;
}

// Helper function to normalize whitespace
char* normalize_whitespace(const char* text) {
    char *normalized = malloc(strlen(text) + 1);
    int j = 0;
    int space = 0;

    for (int i = 0; text[i] != '\0'; i++) {
        if (text[i] == ' ' || text[i] == '\n' || text[i] == '\t') {
            if (!space) {
                normalized[j++] = ' ';
                space = 1;
            }
        } else {
            normalized[j++] = text[i];
            space = 0;
        }
    }
    normalized[j] = '\0';
    return normalized;
}

// Helper function to count occurrences of substring
int count_substring(const char* text, const char* substr) {
    int count = 0;
    const char* tmp = text;
    size_t len = strlen(substr);

    while ((tmp = strstr(tmp, substr))) {
        count++;
        tmp += len;
    }
    return count;
}

// Helper function to check if substring exists
int contains(const char* text, const char* substr) {
    return strstr(text, substr) != NULL;
}

void test_dispatcher_is_the_documented_first_action() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    if (!contains(text, "Make the existing dispatcher the first action")) {
        printf("FAIL: Make the existing dispatcher the first action\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (!contains(normalized_text, "first tool call of the request")) {
        printf("FAIL: first tool call of the request\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (count_substring(text, CANONICAL_COMMAND) != 2) {
        printf("FAIL: Canonical command count != 2\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_dispatcher_is_the_documented_first_action\n");
}

void test_slash_command_bypasses_the_model() {
    char* text = read_file(TEST_FILE);

    const char* expected[] = {
        "command-dispatch: tool",
        "command-tool: tiktok_live_command",
        "command-arg-mode: raw"
    };

    for (int i = 0; i < 3; i++) {
        if (!contains(text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    printf("PASS: test_slash_command_bypasses_the_model\n");
}

void test_no_preliminary_playwright_or_dependency_probe() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    const char* expected[] = {
        "Before this dispatcher call, do not invoke or inspect",
        "`tiktok-check-profile.js`",
        "Do not attempt to install or repair browser dependencies",
        "failed preliminary tool call"
    };

    for (int i = 0; i < 4; i++) {
        if (!contains(normalized_text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            free(normalized_text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_no_preliminary_playwright_or_dependency_probe\n");
}

void test_direct_exec_without_shell_wrapper() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    const char* expected[] = {
        "Invoke that executable directly as the exec command",
        "Do not invoke `bash`",
        "`bash -lc`",
        "wrapper must not be attempted in the first place"
    };

    for (int i = 0; i < 4; i++) {
        if (!contains(normalized_text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            free(normalized_text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_direct_exec_without_shell_wrapper\n");
}

void test_success_json_wins_over_trailing_diagnostics() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    const char* expected[] = {
        "display the final stdout JSON before trailing stderr diagnostics",
        "regardless of its visual position",
        "the tool execution succeeded",
        "Never replace such a result with a generic tool-failure message",
        "`node_available`"
    };

    for (int i = 0; i < 5; i++) {
        if (!contains(normalized_text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            free(normalized_text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_success_json_wins_over_trailing_diagnostics\n");
}

void test_auto_host_and_bounded_node_fallback() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    const char* expected[] = {
        "tools.exec.host=auto",
        "omit both the `host` and `node` fields",
        "retry exactly once",
        "least-loaded connected paired node",
        "host=node",
        CANONICAL_COMMAND,
        "Never replace it with"
    };

    for (int i = 0; i < 7; i++) {
        if (!contains(text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            free(normalized_text);
            exit(EXIT_FAILURE);
        }
    }

    if (!contains(normalized_text, "`technical_error`, `dependency_missing`, or `overloaded`")) {
        printf("FAIL: technical_error, dependency_missing, or overloaded\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (contains(text, "host=gateway")) {
        printf("FAIL: host=gateway should not be present\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (!contains(text, "Never start a second node retry")) {
        printf("FAIL: Never start a second node retry\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (!contains(text, "never\nchange the global exec host")) {
        printf("FAIL: never change the global exec host\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (!contains(text, "runtime block occurs before the Node allowlist")) {
        printf("FAIL: runtime block occurs before the Node allowlist\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (count_substring(text, CANONICAL_COMMAND) != 2) {
        printf("FAIL: Canonical command count != 2\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_auto_host_and_bounded_node_fallback\n");
}

void test_public_contract_covers_legacy_and_rich_formats() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    const char* legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>";

    if (!contains(text, legacy)) {
        printf("FAIL: Legacy format not found\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    if (!contains(text, "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>")) {
        printf("FAIL: LIVE format not found\n");
        free(text);
        free(normalized_text);
        exit(EXIT_FAILURE);
    }

    const char* expected[] = {
        "Stream-URLs:",
        "<label> (HLS):",
        "<label> (FLV):",
        "Live seit: <HH:MM UTC> (<Xh Ym>)",
        "exactly one URL and nothing else",
        "degrades to the legacy three lines including the `VLC/MPV:` URL",
        "No raw URL appears in plain text"
    };

    for (int i = 0; i < 7; i++) {
        if (!contains(normalized_text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            free(normalized_text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_public_contract_covers_legacy_and_rich_formats\n");
}

void test_existing_capabilities_are_preserved() {
    char* text = read_file(TEST_FILE);

    const char* capabilities[] = {
        "Node", "browser", "file", "directory", "configuration",
        "dependency", "diagnostic tools remain available"
    };

    for (int i = 0; i < 7; i++) {
        if (!contains(text, capabilities[i])) {
            printf("FAIL: %s\n", capabilities[i]);
            free(text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    printf("PASS: test_existing_capabilities_are_preserved\n");
}

void test_no_response_flag_is_documented() {
    char* text = read_file(TEST_FILE);

    if (contains(text, "--response")) {
        printf("FAIL: --response flag should not be present\n");
        free(text);
        exit(EXIT_FAILURE);
    }

    free(text);
    printf("PASS: test_no_response_flag_is_documented\n");
}

void test_atomic_output_and_synchronized_audio() {
    char* text = read_file(TEST_FILE);
    char* normalized_text = normalize_whitespace(text);

    const char* expected[] = {
        "send it atomically",
        "Preserve every returned URL byte-for-byte",
        "channel voice output set to `always`",
        "Do not invoke the `tts` tool",
        "do not emit `[[tts:text]]` wrappers",
        "visible text remains the authoritative source"
    };

    for (int i = 0; i < 6; i++) {
        if (!contains(normalized_text, expected[i])) {
            printf("FAIL: %s\n", expected[i]);
            free(text);
            free(normalized_text);
            exit(EXIT_FAILURE);
        }
    }

    free(text);
    free(normalized_text);
    printf("PASS: test_atomic_output_and_synchronized_audio\n");
}

int main() {
    test_dispatcher_is_the_documented_first_action();
    test_slash_command_bypasses_the_model();
    test_no_preliminary_playwright_or_dependency_probe();
    test_direct_exec_without_shell_wrapper();
    test_success_json_wins_over_trailing_diagnostics();
    test_auto_host_and_bounded_node_fallback();
    test_public_contract_covers_legacy_and_rich_formats();
    test_existing_capabilities_are_preserved();
    test_no_response_flag_is_documented();
    test_atomic_output_and_synchronized_audio();

    printf("All tests passed!\n");
    return 0;
}
