// abstraction-provenance: {"artifact_sha256": "f9ad4484a1caeed651576c8a5eb4c5c64e20aff1242c1e34175d207cabf57e73", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "c"}
// pplx-setup.sh — portiert nach c
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <glob.h>
#include <libgen.h>

// Function to execute command and return output
char* exec_cmd(const char* cmd) {
    FILE* fp;
    static char buffer[4096];
    char* result = NULL;
    
    fp = popen(cmd, "r");
    if (fp == NULL) {
        return NULL;
    }
    
    if (fgets(buffer, sizeof(buffer), fp) != NULL) {
        // Remove newline if present
        buffer[strcspn(buffer, "\n")] = 0;
        result = strdup(buffer);
    }
    
    pclose(fp);
    return result;
}

// Function to check if file exists and is executable
int is_executable(const char* path) {
    struct stat st;
    return (stat(path, &st) == 0) && (st.st_mode & S_IXUSR);
}

int main() {
    // One-time (idempotent): make sure the Perplexity VS Code extension daemon can
    // find a Chromium. The daemon uses its OWN bundled patchright, which pins a
    // specific chromium revision; install exactly that revision.
    
    char home_dir[256];
    char pattern[512];
    char* extpr = NULL;
    char* exp = NULL;
    char cmd[1024];
    
    // Get home directory
    char* home_env = getenv("HOME");
    if (home_env == NULL) {
        fprintf(stderr, "HOME environment variable not set\n");
        return 1;
    }
    strncpy(home_dir, home_env, sizeof(home_dir) - 1);
    home_dir[sizeof(home_dir) - 1] = '\0';
    
    // Find the latest patchright directory
    snprintf(pattern, sizeof(pattern), 
             "%s/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright", 
             home_dir);
    
    glob_t glob_result;
    if (glob(pattern, GLOB_NOSORT, NULL, &glob_result) == 0 && glob_result.gl_pathc > 0) {
        // Sort and get the last entry (equivalent to sort -V | tail -1)
        // For simplicity, we'll just take the last match
        extpr = strdup(glob_result.gl_pathv[glob_result.gl_pathc - 1]);
    }
    globfree(&glob_result);
    
    if (extpr == NULL) {
        printf("[setup] extension patchright not found — is the Perplexity extension installed?\n");
        return 0;
    }
    
    // Get chromium executable path
    snprintf(cmd, sizeof(cmd), 
             "node -e \"const {chromium}=require('%s');console.log(chromium.executablePath())\" 2>/dev/null", 
             extpr);
    
    exp = exec_cmd(cmd);
    
    if (exp != NULL && is_executable(exp)) {
        printf("[setup] daemon browser already present: %s\n", exp);
        free(extpr);
        free(exp);
        return 0;
    }
    
    printf("[setup] installing matching chromium for the extension daemon (expected: %s)...\n", 
           exp ? exp : "unknown");
    
    // Install chromium
    snprintf(cmd, sizeof(cmd), "node \"%s/cli.js\" install chromium", extpr);
    int result = system(cmd);
    
    if (result == 0) {
        printf("[setup] done.\n");
    } else {
        fprintf(stderr, "[setup] failed to install chromium\n");
    }
    
    free(extpr);
    if (exp) free(exp);
    
    return result == 0 ? 0 : 1;
}
