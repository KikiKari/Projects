// abstraction-provenance: {"artifact_sha256": "93130b4da85d7402ddcae9b0d9e57bce0bb5b45f7bc83e601455d7eb1f91f75d", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "c"}
// pplx-refresh.sh — portiert nach c
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <errno.h>

#define MAX_PATH 1024
#define MAX_LINE 4096

// Helper function to execute command and capture output
char* exec_cmd(const char* cmd) {
    static char buffer[MAX_LINE];
    FILE *fp;
    if ((fp = popen(cmd, "r")) == NULL) {
        fprintf(stderr, "Failed to run command\n");
        exit(1);
    }
    if (fgets(buffer, sizeof(buffer), fp) != NULL) {
        // Remove newline
        buffer[strcspn(buffer, "\n")] = 0;
    } else {
        buffer[0] = '\0';
    }
    pclose(fp);
    return buffer;
}

// Check if file exists and is not empty
int file_exists_and_not_empty(const char* path) {
    struct stat st;
    return (stat(path, &st) == 0) && (st.st_size > 0);
}

// Read environment variable from /proc/[pid]/environ
char* get_env_var_from_pid(int pid, const char* var_name) {
    static char result[MAX_LINE];
    char path[MAX_PATH];
    snprintf(path, sizeof(path), "/proc/%d/environ", pid);

    int fd = open(path, O_RDONLY);
    if (fd < 0) {
        return NULL;
    }

    char buf[4096];
    ssize_t nread;
    while ((nread = read(fd, buf, sizeof(buf)-1)) > 0) {
        buf[nread] = '\0';
        char *token = strtok(buf, "\0");
        while (token != NULL) {
            if (strncmp(token, var_name, strlen(var_name)) == 0 && token[strlen(var_name)] == '=') {
                strncpy(result, token + strlen(var_name) + 1, sizeof(result));
                close(fd);
                return result;
            }
            token = strtok(NULL, "\0");
        }
    }
    close(fd);
    return NULL;
}

int main(int argc, char *argv[]) {
    char here[MAX_PATH];
    char cfg[MAX_PATH];
    char profile[MAX_PATH];
    char cookie_file[MAX_PATH];

    // Get script directory
    if (getcwd(here, sizeof(here)) == NULL) {
        perror("getcwd() error");
        exit(1);
    }

    // Set config dir
    char *cfg_env = getenv("PERPLEXITY_CONFIG_DIR");
    if (cfg_env) {
        strcpy(cfg, cfg_env);
    } else {
        strcpy(cfg, getenv("HOME"));
        strcat(cfg, "/.perplexity-mcp");
    }

    // Set profile
    char *profile_env = getenv("PERPLEXITY_PROFILE");
    if (profile_env) {
        strcpy(profile, profile_env);
    } else {
        strcpy(profile, "codespace");
    }

    // Set cookie file
    if (argc > 1) {
        strcpy(cookie_file, argv[1]);
    } else {
        strcpy(cookie_file, getenv("HOME"));
        strcat(cookie_file, "/pplx-cookies.txt");
    }

    // Check cookie file
    if (!file_exists_and_not_empty(cookie_file)) {
        fprintf(stderr, "✗ Cookie file empty/missing: %s\n", cookie_file);
        fprintf(stderr, "  Export __Secure-next-auth.session-token from your local browser\n");
        fprintf(stderr, "  (DevTools → Application → Cookies → www.perplexity.ai) into that file.\n");
        exit(1);
    }

    // 1. ensure the extension daemon has a usable browser (idempotent)
    char setup_script[MAX_PATH];
    snprintf(setup_script, sizeof(setup_script), "%s/pplx-setup.sh", here);
    if (access(setup_script, X_OK) == 0) {
        int status = system(setup_script);
        if (WIFEXITED(status) && WEXITSTATUS(status) != 0) {
            exit(1);
        }
    } else {
        fprintf(stderr, "Setup script not found or not executable: %s\n", setup_script);
        exit(1);
    }

    // 2. daemon pid + vault passphrase
    char lock_path[MAX_PATH];
    snprintf(lock_path, sizeof(lock_path), "%s/daemon.lock", cfg);
    if (access(lock_path, F_OK) != 0) {
        fprintf(stderr, "✗ no daemon.lock at %s — is the extension running?\n", lock_path);
        exit(1);
    }

    char pid_cmd[MAX_PATH];
    snprintf(pid_cmd, sizeof(pid_cmd), "python3 -c \"import json;print(json.load(open('%s'))['pid'])\"", lock_path);
    char *pid_str = exec_cmd(pid_cmd);
    if (strlen(pid_str) == 0) {
        fprintf(stderr, "✗ Could not get daemon PID\n");
        exit(1);
    }
    int pid = atoi(pid_str);

    // Check if process is running
    char ps_cmd[128];
    snprintf(ps_cmd, sizeof(ps_cmd), "ps -p %d -o pid=", pid);
    char *ps_out = exec_cmd(ps_cmd);
    if (strlen(ps_out) == 0) {
        fprintf(stderr, "✗ daemon pid %d not running\n", pid);
        exit(1);
    }

    // Get passphrase from environment
    char *pass = get_env_var_from_pid(pid, "PERPLEXITY_VAULT_PASSPHRASE");
    if (!pass || strlen(pass) == 0) {
        fprintf(stderr, "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env\n");
        exit(1);
    }

    // 3. locate the perplexity-user-mcp dist
    char find_cmd[MAX_PATH * 2];
    snprintf(find_cmd, sizeof(find_cmd), "find \"$HOME/.npm/_npx\" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1");
    char *dist = exec_cmd(find_cmd);

    if (strlen(dist) == 0) {
        system("npx -y perplexity-user-mcp --version >/dev/null 2>&1 || true");
        dist = exec_cmd(find_cmd);
    }

    if (strlen(dist) == 0) {
        fprintf(stderr, "Could not locate perplexity-user-mcp dist\n");
        exit(1);
    }

    // 4. inject
    setenv("PERPLEXITY_VAULT_PASSPHRASE", pass, 1);
    setenv("PERPLEXITY_CONFIG_DIR", cfg, 1);
    setenv("PERPLEXITY_PROFILE", profile, 1);
    setenv("PPLX_DIST", dist, 1);

    char inject_script[MAX_PATH];
    snprintf(inject_script, sizeof(inject_script), "%s/pplx-inject.mjs", here);
    char node_cmd[MAX_PATH * 2];
    snprintf(node_cmd, sizeof(node_cmd), "node \"%s\" \"%s\"", inject_script, cookie_file);
    int status = system(node_cmd);
    if (WIFEXITED(status) && WEXITSTATUS(status) != 0) {
        exit(1);
    }

    // 5. trigger daemon reinit
    char reinit_path[MAX_PATH];
    snprintf(reinit_path, sizeof(reinit_path), "%s/profiles/%s/.reinit", cfg, profile);
    
    // Create directories if they don't exist
    char dir_path[MAX_PATH];
    snprintf(dir_path, sizeof(dir_path), "%s/profiles/%s", cfg, profile);
    mkdir(dir_path, 0755);
    
    FILE *reinit_fp = fopen(reinit_path, "w");
    if (reinit_fp) {
        time_t t = time(NULL);
        fprintf(reinit_fp, "%ld\n", t);
        fclose(reinit_fp);
    } else {
        perror("Failed to create .reinit file");
        exit(1);
    }
    
    printf("→ reinit triggered, waiting for daemon...\n");

    // 6. verify
    char stat_path[MAX_PATH];
    snprintf(stat_path, sizeof(stat_path), "%s/profiles/%s/daemon-status.json", cfg, profile);

    for (int i = 1; i <= 20; i++) {
        sleep(1);
        
        char auth_cmd[MAX_PATH * 2];
        snprintf(auth_cmd, sizeof(auth_cmd), 
                 "python3 -c \"import json;print(json.load(open('%s')).get('authenticated'))\" 2>/dev/null || echo \"\"",
                 stat_path);
        char *auth_result = exec_cmd(auth_cmd);
        
        char tier_cmd[MAX_PATH * 2];
        snprintf(tier_cmd, sizeof(tier_cmd),
                 "python3 -c \"import json;print(json.load(open('%s')).get('tier'))\" 2>/dev/null || echo \"\"",
                 stat_path);
        char *tier_result = exec_cmd(tier_cmd);
        
        if (strcmp(auth_result, "True") == 0) {
            printf("✅ authenticated — tier: %s\n", tier_result[0] ? tier_result : "unknown");
            exit(0);
        }
    }
    
    fprintf(stderr, "⚠️  not authenticated yet. Check: tail -20 %s/daemon.log\n", cfg);
    exit(1);
}
