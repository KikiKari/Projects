// abstraction-provenance: {"artifact_sha256": "5f5830aebad418c8dd0be761f0b6211658385990dac06370a949ae618832dd0e", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "c"}
// serve_compare_transfer.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <dirent.h>
#include <arpa/inet.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <signal.h>

#define COMPARE_DIR "/home/openclaw/.openclaw/workspace/vscode/compare"
#define TRANSFER_DIR "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
#define HOST_IP "89.58.15.220"
#define PORT 80
#define MAX_FILES 1024
#define MAX_PATH_LENGTH 4096

volatile sig_atomic_t server_running = 1;

void signal_handler(int sig) {
    server_running = 0;
}

int compare_strings(const void *a, const void *b) {
    return strcmp(*(const char **)a, *(const char **)b);
}

int is_directory(const char *path) {
    struct stat statbuf;
    if (stat(path, &statbuf) != 0)
        return 0;
    return S_ISDIR(statbuf.st_mode);
}

void get_files_in_directory(const char *dir_path, char *files[], int *file_count, const char *exclude_path) {
    DIR *dir = opendir(dir_path);
    if (!dir) {
        perror("opendir");
        return;
    }

    struct dirent *entry;
    while ((entry = readdir(dir)) != NULL && *file_count < MAX_FILES) {
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
            continue;

        char full_path[MAX_PATH_LENGTH];
        snprintf(full_path, sizeof(full_path), "%s/%s", dir_path, entry->d_name);

        if (strcmp(full_path, exclude_path) == 0)
            continue;

        struct stat statbuf;
        if (stat(full_path, &statbuf) == 0 && S_ISREG(statbuf.st_mode)) {
            files[*file_count] = malloc(strlen(entry->d_name) + 1);
            strcpy(files[*file_count], entry->d_name);
            (*file_count)++;
        }
    }
    closedir(dir);
}

void free_files(char *files[], int file_count) {
    for (int i = 0; i < file_count; i++) {
        free(files[i]);
    }
}

int send_file(int client_sock, const char *filepath) {
    FILE *file = fopen(filepath, "rb");
    if (!file) {
        return -1;
    }

    fseek(file, 0, SEEK_END);
    long file_size = ftell(file);
    rewind(file);

    char *buffer = malloc(file_size);
    if (!buffer) {
        fclose(file);
        return -1;
    }

    fread(buffer, 1, file_size, file);
    send(client_sock, buffer, file_size, 0);
    
    free(buffer);
    fclose(file);
    return 0;
}

void handle_client(int client_sock, const char *compare_dir, char *files[], int file_count) {
    char request[4096];
    int bytes_received = recv(client_sock, request, sizeof(request) - 1, 0);
    if (bytes_received <= 0) {
        close(client_sock);
        return;
    }

    request[bytes_received] = '\0';

    char *method = strtok(request, " ");
    char *path = strtok(NULL, " ");

    if (!method || !path || strcmp(method, "GET") != 0) {
        const char *response = "HTTP/1.1 405 Method Not Allowed\r\n\r\n";
        send(client_sock, response, strlen(response), 0);
        close(client_sock);
        return;
    }

    if (strcmp(path, "/") == 0) {
        const char *header = "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\n\r\n<html><body><ul>";
        send(client_sock, header, strlen(header), 0);

        for (int i = 0; i < file_count; i++) {
            char link[512];
            snprintf(link, sizeof(link), "<li><a href=\"/%s\">%s</a></li>", files[i], files[i]);
            send(client_sock, link, strlen(link), 0);
        }

        const char *footer = "</ul></body></html>";
        send(client_sock, footer, strlen(footer), 0);
    } else {
        char filename[256];
        strncpy(filename, path + 1, sizeof(filename) - 1);
        filename[sizeof(filename) - 1] = '\0';

        int found = 0;
        for (int i = 0; i < file_count; i++) {
            if (strcmp(files[i], filename) == 0) {
                found = 1;
                break;
            }
        }

        if (found) {
            char filepath[MAX_PATH_LENGTH];
            snprintf(filepath, sizeof(filepath), "%s/%s", compare_dir, filename);
            
            const char *header = "HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\n\r\n";
            send(client_sock, header, strlen(header), 0);
            
            send_file(client_sock, filepath);
        } else {
            const char *response = "HTTP/1.1 404 Not Found\r\n\r\n";
            send(client_sock, response, strlen(response), 0);
        }
    }

    close(client_sock);
}

int start_server(int port, const char *compare_dir, char *files[], int file_count) {
    int server_fd;
    struct sockaddr_in address;
    int opt = 1;
    int addrlen = sizeof(address);

    if ((server_fd = socket(AF_INET, SOCK_STREAM, 0)) == 0) {
        perror("socket failed");
        return -1;
    }

    if (setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt))) {
        perror("setsockopt");
        close(server_fd);
        return -1;
    }

    address.sin_family = AF_INET;
    address.sin_addr.s_addr = INADDR_ANY;
    address.sin_port = htons(port);

    if (bind(server_fd, (struct sockaddr *)&address, sizeof(address)) < 0) {
        perror("bind failed");
        close(server_fd);
        return -1;
    }

    if (listen(server_fd, 10) < 0) {
        perror("listen");
        close(server_fd);
        return -1;
    }

    printf("\nServer auf Port %d aktiv. Beenden mit STRG+C.\n", port);

    signal(SIGINT, signal_handler);

    while (server_running) {
        int client_sock = accept(server_fd, (struct sockaddr *)&address, (socklen_t*)&addrlen);
        if (client_sock >= 0) {
            handle_client(client_sock, compare_dir, files, file_count);
        }
    }

    close(server_fd);
    return 0;
}

int main() {
    char self_path[MAX_PATH_LENGTH];
    ssize_t len = readlink("/proc/self/exe", self_path, sizeof(self_path) - 1);
    if (len != -1) {
        self_path[len] = '\0';
    } else {
        strcpy(self_path, "");
    }

    char *files[MAX_FILES];
    int file_count = 0;

    get_files_in_directory(COMPARE_DIR, files, &file_count, self_path);

    if (file_count == 0) {
        printf("Keine Dateien in %s gefunden.\n", COMPARE_DIR);
        return 1;
    }

    qsort(files, file_count, sizeof(char *), compare_strings);

    printf("\nBereitgestellte Dateien aus %s:\n", COMPARE_DIR);
    for (int i = 0; i < file_count; i++) {
        printf("- %s\n", files[i]);
    }

    printf("\nCopy/Paste auf anderem Gateway (Download nach %s):\n", TRANSFER_DIR);
    for (int i = 0; i < file_count; i++) {
        printf("curl -fL --retry 3 --connect-timeout 10 -o %s/%s http://%s:%d/%s\n", 
               TRANSFER_DIR, files[i], HOST_IP, PORT, files[i]);
    }

    start_server(PORT, COMPARE_DIR, files, file_count);

    free_files(files, file_count);
    return 0;
}
