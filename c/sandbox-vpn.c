// abstraction-provenance: {"artifact_sha256": "baa320188a98a62561b1b63fd9a5dad8e1e1151129ae1678963271e5c2016d1e", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "c"}
// sandbox-vpn.sh — portiert nach c
// Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <errno.h>

// Prototypen
void log_message(const char *format, ...);
char* read_env_key(void);
int command_exists(const char *cmd);
void install_tailscale(void);
int tailscale_status(void);
void start_tailscaled(void);
void tailscale_up(const char *key);
void enable_ssh(void);
char* get_tailscale_ip(void);

int main() {
    // Wechsel ins übergeordnete Verzeichnis
    if (chdir("../") == -1) {
        log_message("konnte nicht ins übergeordnete Verzeichnis wechseln");
        return 1;
    }

    // Auth-Key aus .env lesen
    char *key = read_env_key();
    if (!key || strlen(key) == 0) {
        log_message("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN");
        free(key);
        return 0;
    }

    // Tailscale installieren, falls nicht vorhanden
    if (!command_exists("tailscale")) {
        log_message("installiere Tailscale …");
        install_tailscale();
        if (!command_exists("tailscale")) {
            log_message("WARNUNG: Tailscale-Install fehlgeschlagen");
            free(key);
            return 0;
        }
    }

    // tailscaled im userspace-Modus starten
    if (!tailscale_status()) {
        log_message("starte tailscaled (userspace, SOCKS5 localhost:1055) …");
        start_tailscaled();
        sleep(4);
    }

    // Ins Tailnet, mit Tailscale-SSH aktiviert
    if (!tailscale_status() || system("tailscale status 2>/dev/null | grep -q claude-sandbox") != 0) {
        log_message("tailscale up (hostname=claude-sandbox, --ssh) …");
        tailscale_up(key);
    } else {
        enable_ssh();
    }

    if (tailscale_status()) {
        char *ip = get_tailscale_ip();
        log_message("im Tailnet: claude-sandbox %s · SSH aktiv · SOCKS5 localhost:1055", ip ? ip : "?");
        free(ip);
    }

    free(key);
    return 0;
}

void log_message(const char *format, ...) {
    va_list args;
    va_start(args, format);
    fprintf(stderr, "[sandbox-vpn] ");
    vfprintf(stderr, format, args);
    fprintf(stderr, "\n");
    va_end(args);
}

char* read_env_key(void) {
    FILE *file = fopen(".env", "r");
    if (!file) return NULL;

    char line[1024];
    while (fgets(line, sizeof(line), file)) {
        if (strncmp(line, "TAILSCALE_AUTH_KEY=\"", 20) == 0) {
            char *start = line + 20;
            char *end = strchr(start, '"');
            if (end) {
                *end = '\0';
                fclose(file);
                return strdup(start);
            }
        }
    }
    fclose(file);
    return NULL;
}

int command_exists(const char *cmd) {
    return system(cmd) == 0;
}

void install_tailscale(void) {
    int devnull = open("/dev/null", O_WRONLY);
    pid_t pid = fork();
    
    if (pid == 0) {
        dup2(devnull, STDOUT_FILENO);
        dup2(devnull, STDERR_FILENO);
        execl("/bin/sh", "sh", "-c", "curl -fsSL https://tailscale.com/install.sh | sh", NULL);
        exit(1);
    } else if (pid > 0) {
        int status;
        waitpid(pid, &status, 0);
    }
    close(devnull);
}

int tailscale_status(void) {
    return system("tailscale status >/dev/null 2>&1") == 0;
}

void start_tailscaled(void) {
    mkdir("/var/lib/tailscale", 0755);
    
    pid_t pid = fork();
    if (pid == 0) {
        int log_fd = open("/tmp/tailscaled.log", O_WRONLY | O_CREAT | O_APPEND, 0644);
        dup2(log_fd, STDOUT_FILENO);
        dup2(log_fd, STDERR_FILENO);
        close(log_fd);
        
        execlp("nohup", "nohup", "tailscaled", 
               "--tun=userspace-networking",
               "--socks5-server=localhost:1055",
               "--outbound-http-proxy-listen=localhost:1056",
               "--statedir=/var/lib/tailscale",
               NULL);
        exit(1);
    }
}

void tailscale_up(const char *key) {
    char cmd[1024];
    snprintf(cmd, sizeof(cmd),
             "tailscale up --authkey=\"%s\" --hostname=claude-sandbox --ssh --accept-routes >/dev/null 2>&1", key);
    
    if (system(cmd) != 0) {
        log_message("WARNUNG: tailscale up fehlgeschlagen");
    }
}

void enable_ssh(void) {
    system("tailscale set --ssh >/dev/null 2>&1");
}

char* get_tailscale_ip(void) {
    FILE *fp = popen("tailscale ip -4 2>/dev/null | head -1", "r");
    if (!fp) return NULL;
    
    char *line = malloc(256);
    if (fgets(line, 256, fp)) {
        line[strcspn(line, "\n")] = 0; // Entferne Newline
        pclose(fp);
        return line;
    }
    
    free(line);
    pclose(fp);
    return NULL;
}
