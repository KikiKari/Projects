// abstraction-provenance: {"artifact_sha256": "ddb0c256e1c09fc29b0ef177549861a45cbb4e034f9d79e83f1d3fa62ac72c42", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "c"}
// server-maintenance.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/statvfs.h>
#include <sys/utsname.h>

#define LOG_FILE "/var/log/server-maintenance.log"
#define RED "\033[0;31m"
#define GREEN "\033[0;32m"
#define YELLOW "\033[1;33m"
#define NC "\033[0m"

void get_current_time(char* buffer, size_t size) {
    time_t rawtime;
    struct tm* timeinfo;
    
    time(&rawtime);
    timeinfo = localtime(&rawtime);
    strftime(buffer, size, "%Y-%m-%d %H:%M:%S", timeinfo);
}

void log_message(const char* message) {
    FILE* log_file = fopen(LOG_FILE, "a");
    if (log_file != NULL) {
        char timestamp[64];
        get_current_time(timestamp, sizeof(timestamp));
        fprintf(log_file, "[%s] %s\n", timestamp, message);
        fclose(log_file);
    }
    printf("[%s] %s\n", timestamp, message);
}

int execute_command_and_log_output(const char* command, int lines_to_show) {
    FILE* fp;
    char path[1024];
    int line_count = 0;
    
    fp = popen(command, "r");
    if (fp == NULL) {
        log_message("Failed to run command");
        return -1;
    }
    
    while (fgets(path, sizeof(path), fp) != NULL) {
        line_count++;
        // Only show last N lines
        if (line_count >= lines_to_show) {
            path[strcspn(path, "\n")] = 0; // Remove newline
            log_message(path);
        }
    }
    
    int status = pclose(fp);
    return WEXITSTATUS(status);
}

int main() {
    char timestamp[64];
    char hostname[256];
    get_current_time(timestamp, sizeof(timestamp));
    gethostname(hostname, sizeof(hostname));
    
    char message[512];
    snprintf(message, sizeof(message), "=== Server Maintenance Check ===");
    log_message(message);
    
    // 1. APT Update Check
    log_message("Checking for updates...");
    execute_command_and_log_output("apt update -qq 2>&1 | tail -5", 5);
    
    FILE* fp = popen("apt list --upgradable 2>/dev/null | wc -l", "r");
    int updates = 0;
    if (fp != NULL) {
        fscanf(fp, "%d", &updates);
        pclose(fp);
    }
    
    if (updates > 1) {
        snprintf(message, sizeof(message), "⚠️ %d packages can be upgraded", updates);
        log_message(message);
    }
    
    // 2. RAM Check (8GB total)
    log_message("Checking RAM usage...");
    fp = popen("free -m | awk '/^Mem:/{print $3}'", "r");
    int ram_used = 0;
    if (fp != NULL) {
        fscanf(fp, "%d", &ram_used);
        pclose(fp);
    }
    
    int ram_total = 8192; // 8GB in MB
    int ram_percent = (ram_used * 100) / ram_total;
    snprintf(message, sizeof(message), "RAM: %dMB / %dMB (%d%%)", ram_used, ram_total, ram_percent);
    log_message(message);
    
    if (ram_percent > 90) {
        log_message("🔴 WARNING: RAM usage > 90%!");
    } else if (ram_percent > 80) {
        log_message("🟡 WARNING: RAM usage > 80%");
    }
    
    // 3. Disk Space Check
    log_message("Checking disk space...");
    struct statvfs buf;
    if (statvfs("/", &buf) == 0) {
        unsigned long long total = ((unsigned long long)buf.f_blocks * (unsigned long long)buf.f_frsize) / (1024*1024*1024); // GB
        unsigned long long free_space = ((unsigned long long)buf.f_bavail * (unsigned long long)buf.f_frsize) / (1024*1024*1024); // GB
        unsigned long long used = total - free_space;
        int disk_percent = ((total - free_space) * 100) / total;
        
        snprintf(message, sizeof(message), "Disk: %lluG / %lluG (%d%% used)", used, total, disk_percent);
        log_message(message);
        
        if (disk_percent > 90) {
            log_message("🔴 WARNING: Disk > 90%!");
        } else if (disk_percent > 80) {
            log_message("🟡 WARNING: Disk > 80%");
        }
    }
    
    // 4. NTP Check
    log_message("Checking NTP sync...");
    if (system("timedatectl status | grep -q \"NTP synchronized: yes\"") == 0) {
        log_message("✅ NTP synchronized");
    } else {
        log_message("⚠️ NTP not synchronized");
    }
    
    // 5. OpenClaw Gateway Status
    log_message("Checking OpenClaw Gateway...");
    if (system("systemctl is-active --quiet openclaw-gateway") == 0) {
        log_message("✅ OpenClaw Gateway running");
    } else {
        log_message("🔴 OpenClaw Gateway NOT running!");
        system("systemctl restart openclaw-gateway");
    }
    
    // 6. Load Average
    fp = popen("uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//'", "r");
    if (fp != NULL) {
        char load_avg[32];
        if (fgets(load_avg, sizeof(load_avg), fp) != NULL) {
            load_avg[strcspn(load_avg, "\n")] = 0; // Remove newline
            snprintf(message, sizeof(message), "Load Average: %s", load_avg);
            log_message(message);
        }
        pclose(fp);
    }
    
    log_message("=== Maintenance Complete ===");
    log_message("");
    
    return 0;
}
