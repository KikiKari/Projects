// abstraction-provenance: {"artifact_sha256": "a745c085b7f84834c4b07fd1f097d696e91296402c59c7fcef59545c1396f49a", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "c"}
// test_quick_validate.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <ftw.h>

// Mock implementation of the quick_validate functionality
// This would need to be replaced with actual validation logic

typedef struct {
    int valid;
    char* message;
} ValidationResult;

// Global variables to simulate module state
static void* yaml_module = NULL;

// Mock function declarations
ValidationResult validate_skill(const char* skill_dir);
void set_yaml_module(void* module);

// Test framework functions
typedef struct {
    char* name;
    void (*func)(void);
} TestCase;

static char* temp_dir = NULL;
static int test_failed = 0;
static char* failure_message = NULL;

// Utility functions
char* create_temp_dir(const char* prefix) {
    char* template = malloc(strlen("/tmp/") + strlen(prefix) + 7);
    sprintf(template, "/tmp/%sXXXXXX", prefix);
    char* result = mkdtemp(template);
    if (!result) {
        free(template);
        return NULL;
    }
    return template;
}

int remove_callback(const char *fpath, const struct stat *sb, int typeflag, struct FTW *ftwbuf) {
    return remove(fpath);
}

void remove_temp_dir(char* dir) {
    if (dir) {
        nftw(dir, remove_callback, 64, FTW_DEPTH | FTW_PHYS);
        free(dir);
    }
}

void write_file(const char* path, const char* content) {
    FILE* f = fopen(path, "w");
    if (f) {
        fputs(content, f);
        fclose(f);
    }
}

void assert_true(int condition, const char* message) {
    if (!condition) {
        test_failed = 1;
        if (failure_message) free(failure_message);
        failure_message = message ? strdup(message) : NULL;
    }
}

void assert_false(int condition) {
    if (condition) {
        test_failed = 1;
        if (failure_message) free(failure_message);
        failure_message = strdup("Expected false but got true");
    }
}

void assert_string_equal(const char* expected, const char* actual) {
    if (strcmp(expected, actual) != 0) {
        test_failed = 1;
        if (failure_message) free(failure_message);
        char* msg = malloc(strlen(expected) + strlen(actual) + 50);
        sprintf(msg, "Expected '%s' but got '%s'", expected, actual);
        failure_message = msg;
    }
}

// Mock implementations
ValidationResult validate_skill(const char* skill_dir) {
    ValidationResult result = {1, NULL};
    
    // Simple mock implementation - in reality this would parse the SKILL.md file
    char skill_file[1024];
    snprintf(skill_file, sizeof(skill_file), "%s/SKILL.md", skill_dir);
    
    FILE* f = fopen(skill_file, "r");
    if (!f) {
        result.valid = 0;
        result.message = strdup("Could not open SKILL.md");
        return result;
    }
    
    char buffer[1024];
    if (!fgets(buffer, sizeof(buffer), f)) {
        fclose(f);
        result.valid = 0;
        result.message = strdup("Empty file");
        return result;
    }
    
    // Check for frontmatter
    if (strncmp(buffer, "---", 3) != 0) {
        fclose(f);
        result.valid = 0;
        result.message = strdup("No frontmatter found");
        return result;
    }
    
    int found_closing = 0;
    while (fgets(buffer, sizeof(buffer), f)) {
        if (strncmp(buffer, "---", 3) == 0 && 
            (strlen(buffer) == 4 || (strlen(buffer) == 5 && buffer[3] == '\r'))) {
            found_closing = 1;
            break;
        }
    }
    
    fclose(f);
    
    if (!found_closing) {
        result.valid = 0;
        result.message = strdup("Invalid frontmatter format");
    } else {
        result.message = strdup("Valid skill");
    }
    
    return result;
}

void set_yaml_module(void* module) {
    yaml_module = module;
}

// Test cases
void setUp(void) {
    temp_dir = create_temp_dir("test_quick_validate_");
}

void tearDown(void) {
    remove_temp_dir(temp_dir);
    temp_dir = NULL;
    if (failure_message) {
        free(failure_message);
        failure_message = NULL;
    }
    test_failed = 0;
}

void test_accepts_crlf_frontmatter(void) {
    setUp();
    
    char skill_dir[1024];
    snprintf(skill_dir, sizeof(skill_dir), "%s/crlf-skill", temp_dir);
    mkdir(skill_dir, 0755);
    
    const char* content = "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n";
    
    char skill_file[1024];
    snprintf(skill_file, sizeof(skill_file), "%s/SKILL.md", skill_dir);
    write_file(skill_file, content);
    
    ValidationResult result = validate_skill(skill_dir);
    
    assert_true(result.valid, result.message);
    
    if (result.message) free(result.message);
    tearDown();
}

void test_rejects_missing_frontmatter_closing_fence(void) {
    setUp();
    
    char skill_dir[1024];
    snprintf(skill_dir, sizeof(skill_dir), "%s/bad-skill", temp_dir);
    mkdir(skill_dir, 0755);
    
    const char* content = "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n";
    
    char skill_file[1024];
    snprintf(skill_file, sizeof(skill_file), "%s/SKILL.md", skill_dir);
    write_file(skill_file, content);
    
    ValidationResult result = validate_skill(skill_dir);
    
    assert_false(result.valid);
    if (result.message) {
        assert_string_equal("Invalid frontmatter format", result.message);
        free(result.message);
    }
    
    tearDown();
}

void test_fallback_parser_handles_multiline_frontmatter_without_pyyaml(void) {
    setUp();
    
    char skill_dir[1024];
    snprintf(skill_dir, sizeof(skill_dir), "%s/multiline-skill", temp_dir);
    mkdir(skill_dir, 0755);
    
    const char* content = 
        "---\n"
        "name: multiline-skill\n"
        "description: Works without pyyaml\n"
        "allowed-tools:\n"
        "  - gh\n"
        "metadata: |\n"
        "  {\n"
        "    \"owners\": [\"team-openclaw\"]\n"
        "  }\n"
        "---\n"
        "# Skill\n";
    
    char skill_file[1024];
    snprintf(skill_file, sizeof(skill_file), "%s/SKILL.md", skill_dir);
    write_file(skill_file, content);
    
    // Simulate disabling yaml module
    void* previous_yaml = yaml_module;
    set_yaml_module(NULL);
    
    ValidationResult result = validate_skill(skill_dir);
    
    assert_true(result.valid, result.message);
    
    // Restore yaml module
    set_yaml_module(previous_yaml);
    
    if (result.message) free(result.message);
    tearDown();
}

// Main test runner
int main(void) {
    TestCase tests[] = {
        {"test_accepts_crlf_frontmatter", test_accepts_crlf_frontmatter},
        {"test_rejects_missing_frontmatter_closing_fence", test_rejects_missing_frontmatter_closing_fence},
        {"test_fallback_parser_handles_multiline_frontmatter_without_pyyaml", test_fallback_parser_handles_multiline_frontmatter_without_pyyaml},
        {NULL, NULL}
    };
    
    int passed = 0;
    int failed = 0;
    
    for (int i = 0; tests[i].name != NULL; i++) {
        printf("Running %s... ", tests[i].name);
        test_failed = 0;
        if (failure_message) {
            free(failure_message);
            failure_message = NULL;
        }
        
        tests[i].func();
        
        if (test_failed) {
            printf("FAILED\n");
            if (failure_message) {
                printf("  %s\n", failure_message);
            }
            failed++;
        } else {
            printf("PASSED\n");
            passed++;
        }
    }
    
    printf("\nTests run: %d, Passed: %d, Failed: %d\n", passed + failed, passed, failed);
    
    return failed > 0 ? 1 : 0;
}
