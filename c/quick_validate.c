// abstraction-provenance: {"artifact_sha256": "ea9aef5a38371c99640efd13aa1788d6ccc9d0e7ff0301f440775f5609b5349f", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "c"}
// quick_validate.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <sys/stat.h>
#include <dirent.h>

#define MAX_LINE_LENGTH 1024
#define MAX_SKILL_NAME_LENGTH 64
#define MAX_DESCRIPTION_LENGTH 1024

typedef struct {
    char *name;
    char *description;
    char *license;
    char *allowed_tools;
    char *metadata;
} FrontMatter;

void free_frontmatter(FrontMatter *fm) {
    if (fm->name) free(fm->name);
    if (fm->description) free(fm->description);
    if (fm->license) free(fm->license);
    if (fm->allowed_tools) free(fm->allowed_tools);
    if (fm->metadata) free(fm->metadata);
    fm->name = NULL;
    fm->description = NULL;
    fm->license = NULL;
    fm->allowed_tools = NULL;
    fm->metadata = NULL;
}

int file_exists(const char *path) {
    struct stat buffer;
    return (stat(path, &buffer) == 0);
}

char* read_file(const char *filename) {
    FILE *file = fopen(filename, "r");
    if (!file) {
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

int starts_with(const char *str, const char *prefix) {
    size_t prefix_len = strlen(prefix);
    return strncmp(str, prefix, prefix_len) == 0;
}

int ends_with(const char *str, const char *suffix) {
    size_t str_len = strlen(str);
    size_t suffix_len = strlen(suffix);
    if (suffix_len > str_len) return 0;
    return strcmp(str + str_len - suffix_len, suffix) == 0;
}

char* trim_whitespace(char *str) {
    while (isspace((unsigned char)*str)) str++;
    if (*str == 0) return str;
    char *end = str + strlen(str) - 1;
    while (end > str && isspace((unsigned char)*end)) end--;
    *(end + 1) = 0;
    return str;
}

int is_hyphen_case(const char *str) {
    for (int i = 0; str[i] != '\0'; i++) {
        if (!islower((unsigned char)str[i]) && !isdigit((unsigned char)str[i]) && str[i] != '-') {
            return 0;
        }
    }
    return 1;
}

int contains_consecutive_hyphens(const char *str) {
    for (int i = 0; str[i] != '\0'; i++) {
        if (str[i] == '-' && str[i+1] == '-') {
            return 1;
        }
    }
    return 0;
}

char* extract_frontmatter(const char *content) {
    if (!content || strncmp(content, "---\n", 4) != 0) {
        return NULL;
    }

    const char *start = content + 4;
    const char *end = strstr(start, "\n---\n");
    if (!end) {
        return NULL;
    }

    size_t length = end - start;
    char *frontmatter = malloc(length + 1);
    if (!frontmatter) {
        return NULL;
    }

    strncpy(frontmatter, start, length);
    frontmatter[length] = '\0';
    return frontmatter;
}

int parse_yaml_line(const char *line, char **key, char **value) {
    char *colon = strchr(line, ':');
    if (!colon) return 0;

    *key = strndup(line, colon - line);
    *value = strdup(colon + 1);

    if (!*key || !*value) {
        if (*key) free(*key);
        if (*value) free(*value);
        return 0;
    }

    *key = trim_whitespace(*key);
    *value = trim_whitespace(*value);

    if ((*value)[0] == '"' && (*value)[strlen(*value)-1] == '"') {
        memmove(*value, *value + 1, strlen(*value) - 2);
        (*value)[strlen(*value) - 1] = '\0';
    } else if ((*value)[0] == '\'' && (*value)[strlen(*value)-1] == '\'') {
        memmove(*value, *value + 1, strlen(*value) - 2);
        (*value)[strlen(*value) - 1] = '\0';
    }

    return 1;
}

int parse_simple_frontmatter(const char *frontmatter_text, FrontMatter *fm) {
    char *text_copy = strdup(frontmatter_text);
    if (!text_copy) return 0;

    char *line = strtok(text_copy, "\n");
    char *current_key = NULL;

    while (line != NULL) {
        trim_whitespace(line);
        if (line[0] == '\0' || line[0] == '#') {
            line = strtok(NULL, "\n");
            continue;
        }

        int is_indented = (line[0] == ' ' || line[0] == '\t');
        if (is_indented) {
            if (!current_key) {
                free(text_copy);
                return 0;
            }

            trim_whitespace(line);
            char *current_value = NULL;
            if (strcmp(current_key, "name") == 0) {
                current_value = fm->name;
            } else if (strcmp(current_key, "description") == 0) {
                current_value = fm->description;
            } else if (strcmp(current_key, "license") == 0) {
                current_value = fm->license;
            } else if (strcmp(current_key, "allowed-tools") == 0) {
                current_value = fm->allowed_tools;
            } else if (strcmp(current_key, "metadata") == 0) {
                current_value = fm->metadata;
            }

            if (current_value) {
                char *new_value = malloc(strlen(current_value) + strlen(line) + 2);
                sprintf(new_value, "%s\n%s", current_value, line);
                if (strcmp(current_key, "name") == 0) {
                    free(fm->name);
                    fm->name = new_value;
                } else if (strcmp(current_key, "description") == 0) {
                    free(fm->description);
                    fm->description = new_value;
                } else if (strcmp(current_key, "license") == 0) {
                    free(fm->license);
                    fm->license = new_value;
                } else if (strcmp(current_key, "allowed-tools") == 0) {
                    free(fm->allowed_tools);
                    fm->allowed_tools = new_value;
                } else if (strcmp(current_key, "metadata") == 0) {
                    free(fm->metadata);
                    fm->metadata = new_value;
                }
            } else {
                if (strcmp(current_key, "name") == 0) {
                    fm->name = strdup(line);
                } else if (strcmp(current_key, "description") == 0) {
                    fm->description = strdup(line);
                } else if (strcmp(current_key, "license") == 0) {
                    fm->license = strdup(line);
                } else if (strcmp(current_key, "allowed-tools") == 0) {
                    fm->allowed_tools = strdup(line);
                } else if (strcmp(current_key, "metadata") == 0) {
                    fm->metadata = strdup(line);
                }
            }
            line = strtok(NULL, "\n");
            continue;
        }

        char *key, *value;
        if (!parse_yaml_line(line, &key, &value)) {
            free(text_copy);
            return 0;
        }

        current_key = key;
        if (strcmp(key, "name") == 0) {
            if (fm->name) free(fm->name);
            fm->name = value;
        } else if (strcmp(key, "description") == 0) {
            if (fm->description) free(fm->description);
            fm->description = value;
        } else if (strcmp(key, "license") == 0) {
            if (fm->license) free(fm->license);
            fm->license = value;
        } else if (strcmp(key, "allowed-tools") == 0) {
            if (fm->allowed_tools) free(fm->allowed_tools);
            fm->allowed_tools = value;
        } else if (strcmp(key, "metadata") == 0) {
            if (fm->metadata) free(fm->metadata);
            fm->metadata = value;
        } else {
            free(key);
            free(value);
            free(text_copy);
            return 0;
        }

        free(key);
        line = strtok(NULL, "\n");
    }

    free(text_copy);
    return 1;
}

int validate_skill(const char *skill_path, char **error_message) {
    char skill_md_path[1024];
    snprintf(skill_md_path, sizeof(skill_md_path), "%s/SKILL.md", skill_path);

    if (!file_exists(skill_md_path)) {
        *error_message = strdup("SKILL.md not found");
        return 0;
    }

    char *content = read_file(skill_md_path);
    if (!content) {
        *error_message = strdup("Could not read SKILL.md");
        return 0;
    }

    char *frontmatter_text = extract_frontmatter(content);
    if (!frontmatter_text) {
        free(content);
        *error_message = strdup("Invalid frontmatter format");
        return 0;
    }

    FrontMatter fm = {0};
    if (!parse_simple_frontmatter(frontmatter_text, &fm)) {
        free(content);
        free(frontmatter_text);
        *error_message = strdup("Invalid YAML in frontmatter: unsupported syntax");
        return 0;
    }

    free(content);
    free(frontmatter_text);

    if (!fm.name) {
        free_frontmatter(&fm);
        *error_message = strdup("Missing 'name' in frontmatter");
        return 0;
    }

    if (!fm.description) {
        free_frontmatter(&fm);
        *error_message = strdup("Missing 'description' in frontmatter");
        return 0;
    }

    char *name = trim_whitespace(fm.name);
    if (strlen(name) > 0) {
        if (!is_hyphen_case(name)) {
            char msg[1024];
            snprintf(msg, sizeof(msg), "Name '%s' should be hyphen-case (lowercase letters, digits, and hyphens only)", name);
            *error_message = strdup(msg);
            free_frontmatter(&fm);
            return 0;
        }

        if (name[0] == '-' || name[strlen(name)-1] == '-' || contains_consecutive_hyphens(name)) {
            char msg[1024];
            snprintf(msg, sizeof(msg), "Name '%s' cannot start/end with hyphen or contain consecutive hyphens", name);
            *error_message = strdup(msg);
            free_frontmatter(&fm);
            return 0;
        }

        if (strlen(name) > MAX_SKILL_NAME_LENGTH) {
            char msg[1024];
            snprintf(msg, sizeof(msg), "Name is too long (%zu characters). Maximum is %d characters.", strlen(name), MAX_SKILL_NAME_LENGTH);
            *error_message = strdup(msg);
            free_frontmatter(&fm);
            return 0;
        }
    }

    char *description = trim_whitespace(fm.description);
    if (strlen(description) > 0) {
        if (strchr(description, '<') || strchr(description, '>')) {
            free_frontmatter(&fm);
            *error_message = strdup("Description cannot contain angle brackets (< or >)");
            return 0;
        }

        if (strlen(description) > MAX_DESCRIPTION_LENGTH) {
            char msg[1024];
            snprintf(msg, sizeof(msg), "Description is too long (%zu characters). Maximum is %d characters.", strlen(description), MAX_DESCRIPTION_LENGTH);
            *error_message = strdup(msg);
            free_frontmatter(&fm);
            return 0;
        }
    }

    free_frontmatter(&fm);
    *error_message = strdup("Skill is valid!");
    return 1;
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        printf("Usage: quick_validate <skill_directory>\n");
        return 1;
    }

    char *error_message = NULL;
    int result = validate_skill(argv[1], &error_message);

    if (error_message) {
        printf("%s\n", error_message);
        free(error_message);
    }

    return result ? 0 : 1;
}
