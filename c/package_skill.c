// abstraction-provenance: {"artifact_sha256": "1330027deb86044fcd5da8a8c2f1a041184f69c820160a75481563864c39dd4f", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "c"}
// package_skill.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>
#include <errno.h>
#include <libgen.h>
#include <limits.h>

// Maximum path length
#define MAX_PATH 4096

// Function prototypes
int validate_skill(const char* skill_path);
int is_within(const char* path, const char* root);
int is_excluded_dir(const char* dir_name);
int create_zip_archive(const char* skill_path, const char* output_path, const char* skill_name);
void print_usage(void);

/**
 * Check if a path is within a root directory
 */
int is_within(const char* path, const char* root) {
    char resolved_path[MAX_PATH];
    char resolved_root[MAX_PATH];
    
    if (realpath(path, resolved_path) == NULL) {
        return 0;
    }
    
    if (realpath(root, resolved_root) == NULL) {
        return 0;
    }
    
    // Check if resolved_path starts with resolved_root
    size_t root_len = strlen(resolved_root);
    if (strncmp(resolved_path, resolved_root, root_len) == 0) {
        // Ensure it's a proper subdirectory (next character should be '/' or '\0')
        if (resolved_path[root_len] == '/' || resolved_path[root_len] == '\0') {
            return 1;
        }
    }
    
    return 0;
}

/**
 * Check if directory should be excluded
 */
int is_excluded_dir(const char* dir_name) {
    const char* excluded_dirs[] = {".git", ".svn", ".hg", "__pycache__", "node_modules", NULL};
    
    for (int i = 0; excluded_dirs[i] != NULL; i++) {
        if (strcmp(dir_name, excluded_dirs[i]) == 0) {
            return 1;
        }
    }
    
    return 0;
}

/**
 * Validate skill folder - simplified version
 * In practice, you would need to implement the full validation logic
 */
int validate_skill(const char* skill_path) {
    char skill_md_path[MAX_PATH];
    struct stat st;
    
    snprintf(skill_md_path, sizeof(skill_md_path), "%s/SKILL.md", skill_path);
    
    if (stat(skill_md_path, &st) != 0) {
        printf("[ERROR] SKILL.md not found in %s\n", skill_path);
        return 0;
    }
    
    if (!S_ISREG(st.st_mode)) {
        printf("[ERROR] SKILL.md is not a regular file in %s\n", skill_path);
        return 0;
    }
    
    printf("[OK] Basic validation passed\n\n");
    return 1;
}

/**
 * Create zip archive - simplified implementation
 * Note: This is a placeholder - actual zip creation would require a library like libzip or zlib
 */
int create_zip_archive(const char* skill_path, const char* output_path, const char* skill_name) {
    char command[MAX_PATH * 3];
    char cwd[MAX_PATH];
    
    // Get current working directory
    if (getcwd(cwd, sizeof(cwd)) == NULL) {
        printf("[ERROR] Cannot get current directory\n");
        return 0;
    }
    
    // Change to skill directory
    if (chdir(skill_path) != 0) {
        printf("[ERROR] Cannot change to skill directory: %s\n", skill_path);
        return 0;
    }
    
    // Create zip command - this excludes certain directories
    snprintf(command, sizeof(command), 
             "zip -r \"%s/%s.skill\" . -x \"*.git*\" \"*.svn*\" \"*.hg*\" \"*__pycache__*\" \"*node_modules*\"",
             output_path, skill_name);
    
    printf("Executing: %s\n", command);
    
    int result = system(command);
    
    // Change back to original directory
    if (chdir(cwd) != 0) {
        printf("[WARN] Cannot change back to original directory\n");
    }
    
    if (result == 0) {
        printf("\n[OK] Successfully packaged skill to: %s/%s.skill\n", output_path, skill_name);
        return 1;
    } else {
        printf("[ERROR] Failed to create zip archive\n");
        return 0;
    }
}

/**
 * Print usage information
 */
void print_usage(void) {
    printf("Skill Packager - Creates a distributable .skill file of a skill folder\n\n");
    printf("Usage:\n");
    printf("    package_skill <path/to/skill-folder> [output-directory]\n\n");
    printf("Example:\n");
    printf("    package_skill skills/public/my-skill\n");
    printf("    package_skill skills/public/my-skill ./dist\n");
}

/**
 * Package a skill folder into a .skill file
 */
int package_skill(const char* skill_path_input, const char* output_dir) {
    char skill_path[MAX_PATH];
    char output_path[MAX_PATH];
    char skill_name[MAX_PATH];
    struct stat st;
    
    // Resolve skill path
    if (realpath(skill_path_input, skill_path) == NULL) {
        printf("[ERROR] Skill folder not found: %s\n", skill_path_input);
        return 0;
    }
    
    // Validate skill folder exists
    if (stat(skill_path, &st) != 0) {
        printf("[ERROR] Skill folder not found: %s\n", skill_path);
        return 0;
    }
    
    if (!S_ISDIR(st.st_mode)) {
        printf("[ERROR] Path is not a directory: %s\n", skill_path);
        return 0;
    }
    
    // Validate SKILL.md exists
    char skill_md[MAX_PATH];
    snprintf(skill_md, sizeof(skill_md), "%s/SKILL.md", skill_path);
    if (stat(skill_md, &st) != 0) {
        printf("[ERROR] SKILL.md not found in %s\n", skill_path);
        return 0;
    }
    
    // Run validation before packaging
    printf("Validating skill...\n");
    if (!validate_skill(skill_path)) {
        printf("   Please fix the validation errors before packaging.\n");
        return 0;
    }
    
    // Determine skill name (basename of skill_path)
    char* skill_path_copy = strdup(skill_path);
    char* base_name = basename(skill_path_copy);
    strncpy(skill_name, base_name, sizeof(skill_name) - 1);
    skill_name[sizeof(skill_name) - 1] = '\0';
    free(skill_path_copy);
    
    // Determine output location
    if (output_dir) {
        // Create output directory if it doesn't exist
        struct stat st_out;
        if (stat(output_dir, &st_out) != 0) {
            // Try to create directory
            char mkdir_cmd[MAX_PATH + 10];
            snprintf(mkdir_cmd, sizeof(mkdir_cmd), "mkdir -p \"%s\"", output_dir);
            if (system(mkdir_cmd) != 0) {
                printf("[ERROR] Cannot create output directory: %s\n", output_dir);
                return 0;
            }
        } else if (!S_ISDIR(st_out.st_mode)) {
            printf("[ERROR] Output path is not a directory: %s\n", output_dir);
            return 0;
        }
        
        strncpy(output_path, output_dir, sizeof(output_path) - 1);
        output_path[sizeof(output_path) - 1] = '\0';
    } else {
        // Use current directory
        if (getcwd(output_path, sizeof(output_path)) == NULL) {
            printf("[ERROR] Cannot get current directory\n");
            return 0;
        }
    }
    
    // Create the .skill file (zip format)
    return create_zip_archive(skill_path, output_path, skill_name);
}

/**
 * Main function
 */
int main(int argc, char* argv[]) {
    if (argc < 2) {
        print_usage();
        return 1;
    }
    
    const char* skill_path = argv[1];
    const char* output_dir = (argc > 2) ? argv[2] : NULL;
    
    printf("Packaging skill: %s\n", skill_path);
    if (output_dir) {
        printf("   Output directory: %s\n", output_dir);
    }
    printf("\n");
    
    int result = package_skill(skill_path, output_dir);
    
    return result ? 0 : 1;
}
