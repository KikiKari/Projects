// abstraction-provenance: {"artifact_sha256": "621b18d07725b89747a1ad59fa0796b1082d894ee5d449f5e471420b14c8f78b", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "c"}
// system_manager.py — portiert nach c
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *ubuntu;
    const char *centos;
    const char *description;
} SystemCommand;

typedef struct {
    const char *package;
    const char *service;
    const char *port;
    const char *proto;
    const char *username;
} CommandArgs;

typedef struct {
    const char *action;
    CommandArgs args;
} ScriptAction;

typedef struct {
    char *os;
} SystemManager;

static const struct {
    const char *name;
    SystemCommand command;
} COMMANDS[] = {
    {"install", {"apt-get install -y {package}", "dnf install -y {package}", "Install a package"}},
    {"remove", {"apt-get remove -y {package}", "dnf remove -y {package}", "Remove a package"}},
    {"update", {"apt-get update && apt-get upgrade -y", "dnf update -y", "Update all packages"}},
    {"search", {"apt-cache search {package}", "dnf search {package}", "Search for package"}},
    {"service_start", {"systemctl start {service}", "systemctl start {service}", "Start a service"}},
    {"service_stop", {"systemctl stop {service}", "systemctl stop {service}", "Stop a service"}},
    {"service_enable", {"systemctl enable {service}", "systemctl enable {service}", "Enable service at boot"}},
    {"service_status", {"systemctl status {service}", "systemctl status {service}", "Check service status"}},
    {"firewall_allow", {"ufw allow {port}/{proto}", "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload", "Open firewall port"}},
    {"firewall_status", {"ufw status", "firewall-cmd --list-all", "Check firewall status"}},
    {"add_user", {"adduser --disabled-password --gecos '' {username}", "adduser {username}", "Add system user"}},
    {"add_to_sudo", {"usermod -aG sudo {username}", "usermod -aG wheel {username}", "Add user to sudoers"}}
};

static const struct {
    const char *software;
    const char *ubuntu;
    const char *centos;
} PACKAGE_MAP[] = {
    {"apache", "apache2", "httpd"},
    {"mysql", "mysql-server", "mysql-server"},
    {"php", "php", "php"},
    {"nodejs", "nodejs", "nodejs"},
    {"nginx", "nginx", "nginx"}
};

typedef struct {
    char *data;
    size_t length;
    size_t capacity;
} StringBuilder;

static int builder_reserve(StringBuilder *builder, size_t additional)
{
    if (additional > (size_t)-1 - builder->length - 1)
        return 0;

    size_t required = builder->length + additional + 1;
    if (required <= builder->capacity)
        return 1;

    size_t capacity = builder->capacity ? builder->capacity : 64;
    while (capacity < required) {
        if (capacity > (size_t)-1 / 2) {
            capacity = required;
            break;
        }
        capacity *= 2;
    }

    char *data = realloc(builder->data, capacity);
    if (!data)
        return 0;

    builder->data = data;
    builder->capacity = capacity;
    return 1;
}

static int builder_append_n(StringBuilder *builder, const char *text, size_t length)
{
    if (!builder_reserve(builder, length))
        return 0;
    memcpy(builder->data + builder->length, text, length);
    builder->length += length;
    builder->data[builder->length] = '\0';
    return 1;
}

static int builder_append(StringBuilder *builder, const char *text)
{
    return builder_append_n(builder, text, strlen(text));
}

static char *builder_finish(StringBuilder *builder)
{
    if (!builder->data) {
        builder->data = malloc(1);
        if (!builder->data)
            return NULL;
        builder->data[0] = '\0';
    }
    char *result = builder->data;
    builder->data = NULL;
    builder->length = 0;
    builder->capacity = 0;
    return result;
}

static void set_error(char **error, const char *message)
{
    if (!error)
        return;
    free(*error);
    *error = malloc(strlen(message) + 1);
    if (*error)
        strcpy(*error, message);
}

static void set_formatted_error(char **error, const char *prefix, const char *value)
{
    if (!error)
        return;
    size_t length = strlen(prefix) + strlen(value) + 1;
    char *message = malloc(length);
    if (!message) {
        set_error(error, "Memory allocation failed");
        return;
    }
    snprintf(message, length, "%s%s", prefix, value);
    free(*error);
    *error = message;
}

static char *lowercase_copy(const char *text)
{
    size_t length = strlen(text);
    char *copy = malloc(length + 1);
    if (!copy)
        return NULL;
    for (size_t i = 0; i < length; ++i)
        copy[i] = (char)tolower((unsigned char)text[i]);
    copy[length] = '\0';
    return copy;
}

static const SystemCommand *find_command(const char *action)
{
    for (size_t i = 0; i < sizeof(COMMANDS) / sizeof(COMMANDS[0]); ++i) {
        if (strcmp(COMMANDS[i].name, action) == 0)
            return &COMMANDS[i].command;
    }
    return NULL;
}

int system_manager_init(SystemManager *manager, const char *os_type, char **error)
{
    if (error)
        *error = NULL;

    manager->os = lowercase_copy(os_type);
    if (!manager->os) {
        set_error(error, "Memory allocation failed");
        return 0;
    }

    if (strcmp(manager->os, "ubuntu") != 0 && strcmp(manager->os, "centos") != 0) {
        set_formatted_error(error, "Unsupported OS: ", os_type);
        free(manager->os);
        manager->os = NULL;
        return 0;
    }

    return 1;
}

void system_manager_destroy(SystemManager *manager)
{
    free(manager->os);
    manager->os = NULL;
}

char *system_manager_get_package_name(const SystemManager *manager, const char *software)
{
    char *normalized = lowercase_copy(software);
    if (!normalized)
        return NULL;

    for (size_t i = 0; i < sizeof(PACKAGE_MAP) / sizeof(PACKAGE_MAP[0]); ++i) {
        if (strcmp(PACKAGE_MAP[i].software, normalized) == 0) {
            const char *mapped = strcmp(manager->os, "ubuntu") == 0
                ? PACKAGE_MAP[i].ubuntu : PACKAGE_MAP[i].centos;
            char *result = malloc(strlen(mapped) + 1);
            if (result)
                strcpy(result, mapped);
            free(normalized);
            return result;
        }
    }

    free(normalized);
    char *result = malloc(strlen(software) + 1);
    if (result)
        strcpy(result, software);
    return result;
}

static const char *argument_value(const CommandArgs *args, const char *name)
{
    if (strcmp(name, "package") == 0)
        return args->package;
    if (strcmp(name, "service") == 0)
        return args->service;
    if (strcmp(name, "port") == 0)
        return args->port;
    if (strcmp(name, "proto") == 0)
        return args->proto;
    if (strcmp(name, "username") == 0)
        return args->username;
    return NULL;
}

char *system_manager_get_command(const SystemManager *manager,
                                 const char *action,
                                 const CommandArgs *args,
                                 char **error)
{
    if (error)
        *error = NULL;

    const SystemCommand *command = find_command(action);
    if (!command) {
        set_formatted_error(error, "Unknown action: ", action);
        return NULL;
    }

    const char *template = strcmp(manager->os, "ubuntu") == 0
        ? command->ubuntu : command->centos;
    StringBuilder result = {0};

    for (size_t i = 0; template[i] != '\0';) {
        if (template[i] == '{') {
            const char *end = strchr(template + i + 1, '}');
            if (!end) {
                set_error(error, "Invalid command template");
                free(result.data);
                return NULL;
            }

            size_t name_length = (size_t)(end - (template + i + 1));
            char name[64];
            if (name_length >= sizeof(name)) {
                set_error(error, "Invalid command template");
                free(result.data);
                return NULL;
            }
            memcpy(name, template + i + 1, name_length);
            name[name_length] = '\0';

            const char *value = argument_value(args, name);
            if (!value) {
                set_formatted_error(error, "Missing format argument: ", name);
                free(result.data);
                return NULL;
            }
            if (!builder_append(&result, value)) {
                set_error(error, "Memory allocation failed");
                free(result.data);
                return NULL;
            }
            i = (size_t)(end - template) + 1;
        } else {
            if (!builder_append_n(&result, template + i, 1)) {
                set_error(error, "Memory allocation failed");
                free(result.data);
                return NULL;
            }
            ++i;
        }
    }

    return builder_finish(&result);
}

char *system_manager_detect_os(void)
{
    FILE *file = fopen("/etc/os-release", "r");
    if (!file)
        return NULL;

    StringBuilder content = {0};
    char buffer[512];
    while (fgets(buffer, sizeof(buffer), file)) {
        for (size_t i = 0; buffer[i] != '\0'; ++i)
            buffer[i] = (char)tolower((unsigned char)buffer[i]);
        if (!builder_append(&content, buffer)) {
            fclose(file);
            free(content.data);
            return NULL;
        }
    }
    fclose(file);

    if (!content.data)
        return NULL;

    char *result = NULL;
    if (strstr(content.data, "ubuntu") || strstr(content.data, "debian")) {
        result = malloc(7);
        if (result)
            strcpy(result, "ubuntu");
    } else if (strstr(content.data, "centos") ||
               strstr(content.data, "rhel") ||
               strstr(content.data, "fedora")) {
        result = malloc(7);
        if (result)
            strcpy(result, "centos");
    }

    free(content.data);
    return result;
}

char *system_manager_generate_script(const SystemManager *manager,
                                    const ScriptAction *actions,
                                    size_t action_count,
                                    char **error)
{
    if (error)
        *error = NULL;

    StringBuilder script = {0};
    if (!builder_append(&script, "#!/bin/bash\nset -e\n\n")) {
        set_error(error, "Memory allocation failed");
        return NULL;
    }

    for (size_t i = 0; i < action_count; ++i) {
        const SystemCommand *command = find_command(actions[i].action);
        if (!command) {
            set_formatted_error(error, "Unknown action: ", actions[i].action);
            free(script.data);
            return NULL;
        }

        char *formatted = system_manager_get_command(
            manager, actions[i].action, &actions[i].args, error);
        if (!formatted) {
            free(script.data);
            return NULL;
        }

        if (!builder_append(&script, "# ") ||
            !builder_append(&script, command->description) ||
            !builder_append(&script, "\n") ||
            !builder_append(&script, formatted) ||
            !builder_append(&script, "\n\n")) {
            free(formatted);
            free(script.data);
            set_error(error, "Memory allocation failed");
            return NULL;
        }
        free(formatted);
    }

    return builder_finish(&script);
}

static void print_usage(FILE *stream, const char *program)
{
    fprintf(stream,
            "usage: %s --os {ubuntu,centos} --action ACTION "
            "[--package PACKAGE] [--service SERVICE] [--port PORT] "
            "[--proto PROTO] [--username USERNAME] [--generate]\n",
            program);
}

static int argument_error(const char *program, const char *message)
{
    fprintf(stderr, "%s: error: %s\n", program, message);
    print_usage(stderr, program);
    return 2;
}

static int main_cli(int argc, char **argv)
{
    const char *os = NULL;
    const char *action = NULL;
    const char *package = NULL;
    const char *service = NULL;
    const char *port = NULL;
    const char *proto = "tcp";
    const char *username = NULL;
    int generate = 0;

    for (int i = 1; i < argc; ++i) {
        const char *option = argv[i];
        const char *value = NULL;

        if (strcmp(option, "--help") == 0 || strcmp(option, "-h") == 0) {
            print_usage(stdout, argv[0]);
            return 0;
        } else if (strncmp(option, "--os=", 5) == 0) {
            value = option + 5;
            os = value;
        } else if (strncmp(option, "--action=", 9) == 0) {
            value = option + 9;
            action = value;
        } else if (strncmp(option, "--package=", 10) == 0) {
            value = option + 10;
            package = value;
        } else if (strncmp(option, "--service=", 10) == 0) {
            value = option + 10;
            service = value;
        } else if (strncmp(option, "--port=", 7) == 0) {
            value = option + 7;
            port = value;
        } else if (strncmp(option, "--proto=", 8) == 0) {
            value = option + 8;
            proto = value;
        } else if (strncmp(option, "--username=", 11) == 0) {
            value = option + 11;
            username = value;
        } else if (strcmp(option, "--generate") == 0) {
            generate = 1;
            continue;
        } else if (strcmp(option, "--os") == 0 ||
                   strcmp(option, "--action") == 0 ||
                   strcmp(option, "--package") == 0 ||
                   strcmp(option, "--service") == 0 ||
                   strcmp(option, "--port") == 0 ||
                   strcmp(option, "--proto") == 0 ||
                   strcmp(option, "--username") == 0) {
            if (i + 1 >= argc || strncmp(argv[i + 1], "--", 2) == 0)
                return argument_error(argv[0], "expected one argument");
            value = argv[++i];

            if (strcmp(option, "--os") == 0)
                os = value;
            else if (strcmp(option, "--action") == 0)
                action = value;
            else if (strcmp(option, "--package") == 0)
                package = value;
            else if (strcmp(option, "--service") == 0)
                service = value;
            else if (strcmp(option, "--port") == 0)
                port = value;
            else if (strcmp(option, "--proto") == 0)
                proto = value;
            else
                username = value;
        } else {
            char message[512];
            snprintf(message, sizeof(message), "unrecognized arguments: %s", option);
            return argument_error(argv[0], message);
        }
    }

    if (!os)
        return argument_error(argv[0], "the following arguments are required: --os");
    if (strcmp(os, "ubuntu") != 0 && strcmp(os, "centos") != 0)
        return argument_error(argv[0], "argument --os: invalid choice");
    if (!action)
        return argument_error(argv[0], "the following arguments are required: --action");

    SystemManager manager;
    char *error = NULL;
    if (!system_manager_init(&manager, os, &error)) {
        fprintf(stderr, "%s\n", error ? error : "Unable to initialize system manager");
        free(error);
        return 1;
    }

    CommandArgs args = {0};
    char *mapped_package = NULL;
    if (package && package[0] != '\0') {
        mapped_package = system_manager_get_package_name(&manager, package);
        if (!mapped_package) {
            system_manager_destroy(&manager);
            fprintf(stderr, "Memory allocation failed\n");
            return 1;
        }
        args.package = mapped_package;
    }
    if (service && service[0] != '\0')
        args.service = service;
    if (port && port[0] != '\0') {
        args.port = port;
        args.proto = proto;
    }
    if (username && username[0] != '\0')
        args.username = username;

    char *command = system_manager_get_command(&manager, action, &args, &error);
    free(mapped_package);

    if (!command) {
        fprintf(stderr, "%s\n", error ? error : "Unable to create command");
        free(error);
        system_manager_destroy(&manager);
        return 1;
    }

    if (generate)
        printf("%s\n", command);
    else
        printf("Executing: %s\n", command);

    free(command);
    system_manager_destroy(&manager);
    return 0;
}

int main(int argc, char **argv)
{
    return main_cli(argc, argv);
}
