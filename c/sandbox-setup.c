// abstraction-provenance: {"artifact_sha256": "441ce9219f1048144579e63972fb37951f8a366034d54ef4181e026e4bce7c85", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "c"}
// sandbox-setup.sh — portiert nach c
// Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <errno.h>

#define MAX_CMD_LEN 4096
#define MAX_OUTPUT_LEN 8192

static int SKIP_HEAVY = 0;
static int APT_UPDATED = 0;

void log_msg(const char *msg) {
    printf("[sandbox-setup] %s\n", msg);
    fflush(stdout);
}

void log_fmt(const char *fmt, const char *arg) {
    char buffer[MAX_CMD_LEN];
    snprintf(buffer, sizeof(buffer), fmt, arg);
    log_msg(buffer);
}

int file_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0;
}

int dir_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0 && S_ISDIR(st.st_mode);
}

char* get_cmd_output(const char *cmd, int *status) {
    static char output[MAX_OUTPUT_LEN];
    FILE *fp = popen(cmd, "r");
    if (!fp) {
        *status = -1;
        return NULL;
    }
    
    char *result = fgets(output, sizeof(output), fp);
    *status = pclose(fp);
    return result ? output : NULL;
}

int run_cmd_silent(const char *cmd) {
    int devnull = open("/dev/null", O_WRONLY);
    if (devnull < 0) return -1;
    
    pid_t pid = fork();
    if (pid == 0) {
        dup2(devnull, STDOUT_FILENO);
        dup2(devnull, STDERR_FILENO);
        close(devnull);
        execl("/bin/sh", "sh", "-c", cmd, NULL);
        exit(127);
    }
    
    close(devnull);
    if (pid < 0) return -1;
    
    int status;
    waitpid(pid, &status, 0);
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

int run_cmd_quiet(const char *cmd) {
    return run_cmd_silent(cmd);
}

int command_exists(const char *cmd) {
    char full_cmd[MAX_CMD_LEN];
    snprintf(full_cmd, sizeof(full_cmd), "command -v %s >/dev/null 2>&1", cmd);
    return system(full_cmd) == 0;
}

void apt_update() {
    if (APT_UPDATED) return;
    
    setenv("DEBIAN_FRONTEND", "noninteractive", 1);
    if (run_cmd_quiet("apt-get update -qq") == 0) {
        APT_UPDATED = 1;
    }
}

void apt_install(const char *pkg, const char *binary) {
    if (command_exists(binary)) {
        char version_cmd[MAX_CMD_LEN];
        char *version_output;
        int status;
        
        snprintf(version_cmd, sizeof(version_cmd), "%s --version 2>&1 | head -1", binary);
        version_output = get_cmd_output(version_cmd, &status);
        
        char msg[MAX_CMD_LEN];
        snprintf(msg, sizeof(msg), "%s bereits vorhanden (%s)", pkg, 
                 version_output ? version_output : "unknown");
        log_msg(msg);
        return;
    }
    
    char msg[MAX_CMD_LEN];
    snprintf(msg, sizeof(msg), "Installiere %s …", pkg);
    log_msg(msg);
    
    apt_update();
    
    char install_cmd[MAX_CMD_LEN];
    snprintf(install_cmd, sizeof(install_cmd), 
             "DEBIAN_FRONTEND=noninteractive apt-get install -y -qq %s", pkg);
    
    if (run_cmd_silent(install_cmd) != 0) {
        char warn_msg[MAX_CMD_LEN];
        snprintf(warn_msg, sizeof(warn_msg), 
                "WARNUNG: %s konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt", pkg);
        log_msg(warn_msg);
    }
}

void setup_node_deps() {
    log_msg("Node-Dependencies (npm install) …");
    if (run_cmd_silent("npm install --no-audit --no-fund") != 0) {
        log_msg("FEHLER: npm install fehlgeschlagen");
        exit(1);
    }
}

void setup_python_deps() {
    log_msg("Python-Dependencies (backend/requirements-dev.txt) …");
    if (run_cmd_silent("pip3 install --quiet -r backend/requirements-dev.txt") != 0) {
        log_msg("FEHLER: pip install fehlgeschlagen");
        exit(1);
    }
}

void setup_media_tools() {
    apt_install("ffmpeg", "ffmpeg");
    apt_install("imagemagick", "convert");
    
    if (!SKIP_HEAVY) {
        apt_install("gimp", "gimp");
        apt_install("blender", "blender");
    }
}

void setup_visual_qa() {
    apt_install("xvfb", "Xvfb");
    apt_install("x11-utils", "xdpyinfo");
    apt_install("libnss3-tools", "certutil");
    
    if (!command_exists("google-chrome-stable")) {
        log_msg("Installiere Google Chrome Stable …");
        char tmp_deb[] = "/tmp/chrome-XXXXXX.deb";
        int fd = mkstemps(tmp_deb, 4);
        if (fd >= 0) {
            close(fd);
            
            char download_cmd[MAX_CMD_LEN];
            snprintf(download_cmd, sizeof(download_cmd),
                    "curl -fsSL -o %s https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb", tmp_deb);
            
            if (system(download_cmd) == 0) {
                char install_cmd[MAX_CMD_LEN];
                snprintf(install_cmd, sizeof(install_cmd),
                        "DEBIAN_FRONTEND=noninteractive apt-get install -y -qq %s", tmp_deb);
                
                if (run_cmd_silent(install_cmd) == 0) {
                    int status;
                    char *version = get_cmd_output("google-chrome-stable --version 2>/dev/null", &status);
                    if (version) {
                        char msg[MAX_CMD_LEN];
                        snprintf(msg, sizeof(msg), "Chrome installiert: %s", version);
                        char *newline = strchr(msg, '\n');
                        if (newline) *newline = '\0';
                        log_msg(msg);
                    }
                } else {
                    log_msg("WARNUNG: Chrome-Installation fehlgeschlagen");
                }
            } else {
                log_msg("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)");
            }
            
            unlink(tmp_deb);
        }
    }
    
    // Proxy-CA import
    if (command_exists("certutil") && file_exists("/root/.ccr/ca-bundle.crt")) {
        system("mkdir -p \"$HOME/.pki/nssdb\"");
        system("certutil -d sql:\"$HOME/.pki/nssdb\" -N --empty-password 2>/dev/null || true");
        
        if (system("certutil -d sql:\"$HOME/.pki/nssdb\" -L 2>/dev/null | grep -q ccr-proxy-ca") != 0) {
            if (system("certutil -d sql:\"$HOME/.pki/nssdb\" -A -t \"C,,\" -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>/dev/null") == 0) {
                log_msg("Proxy-CA in Chrome-NSS-Store importiert");
            }
        }
    }
    
    // Playwright installation
    if (dir_exists("node_modules") && !file_exists("node_modules/playwright")) {
        if (command_exists("npm")) {
            if (run_cmd_silent("npm install --no-audit --no-fund --no-save playwright") == 0) {
                log_msg("Playwright (Node) installiert");
            } else {
                log_msg("WARNUNG: Playwright-npm-Install fehlgeschlagen");
            }
        }
    }
}

void setup_git_push() {
    if (system("git rev-parse --is-inside-work-tree >/dev/null 2>&1") == 0) {
        system("git config credential.\"https://x-access-token@github.com\".helper \"!$(pwd)/.claude/git-credential-pat.sh\"");
        system("git remote set-url --push origin \"https://x-access-token@github.com/KikiKari/Onboarding.git\"");
        log_msg("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
    }
}

void setup_docker_daemon() {
    if (command_exists("dockerd") && system("docker info >/dev/null 2>&1") != 0) {
        log_msg("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
        system("mkdir -p /etc/docker");
        
        if (!file_exists("/etc/docker/daemon.json")) {
            system("echo '{\"registry-mirrors\":[\"https://mirror.gcr.io\"]}' > /etc/docker/daemon.json");
        }
        
        if (system("(dockerd >/tmp/dockerd.log 2>&1 &)") == 0) {
            for (int i = 0; i < 15; i++) {
                if (system("docker info >/dev/null 2>&1") == 0) break;
                sleep(1);
            }
            
            if (system("docker info >/dev/null 2>&1") == 0) {
                log_msg("Docker-Daemon laeuft");
            } else {
                log_msg("WARNUNG: Docker-Daemon nicht gestartet");
            }
        }
    }
}

void print_versions() {
    log_msg("Fertig. Versionen:");
    
    int status;
    char *output;
    
    output = get_cmd_output("node --version", &status);
    if (output) {
        char msg[MAX_CMD_LEN];
        snprintf(msg, sizeof(msg), "  node %s", output);
        char *newline = strchr(msg, '\n');
        if (newline) *newline = '\0';
        log_fmt("%s", msg + 16); // Skip "[sandbox-setup] "
    }
    
    output = get_cmd_output("python3 --version", &status);
    if (output) {
        char *newline = strchr(output, '\n');
        if (newline) *newline = '\0';
        log_fmt("  %s", output);
    }
    
    if (command_exists("ffmpeg")) {
        output = get_cmd_output("ffmpeg -version 2>/dev/null | head -1", &status);
        if (output) {
            char *newline = strchr(output, '\n');
            if (newline) *newline = '\0';
            log_fmt("  %s", output);
        }
    }
    
    if (command_exists("convert")) {
        output = get_cmd_output("convert -version 2>/dev/null | head -1", &status);
        if (output) {
            char *newline = strchr(output, '\n');
            if (newline) *newline = '\0';
            log_fmt("  %s", output);
        }
    }
    
    if (command_exists("gimp")) {
        output = get_cmd_output("gimp --version 2>/dev/null | head -1", &status);
        if (output) {
            char *newline = strchr(output, '\n');
            if (newline) *newline = '\0';
            log_fmt("  %s", output);
        }
    }
    
    if (command_exists("blender")) {
        output = get_cmd_output("blender --version 2>/dev/null | head -1", &status);
        if (output) {
            char *newline = strchr(output, '\n');
            if (newline) *newline = '\0';
            log_fmt("  %s", output);
        }
    }
}

int main(int argc, char *argv[]) {
    if (argc > 1 && strcmp(argv[1], "--skip-heavy") == 0) {
        SKIP_HEAVY = 1;
    }
    
    char cwd[MAX_CMD_LEN];
    if (getcwd(cwd, sizeof(cwd))) {
        char parent_dir[MAX_CMD_LEN];
        snprintf(parent_dir, sizeof(parent_dir), "%s/..", cwd);
        chdir(parent_dir);
    }
    
    setup_node_deps();
    setup_python_deps();
    setup_media_tools();
    setup_visual_qa();
    setup_git_push();
    setup_docker_daemon();
    print_versions();
    
    return 0;
}
