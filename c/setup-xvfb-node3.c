// abstraction-provenance: {"artifact_sha256": "809827eaac3c7925b5266ab5c91a743c88f9206e870372d691d6f25165c821d9", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "c"}
// setup-xvfb-node3.sh — portiert nach c
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

// Funktion zum Ausführen von Shell-Befehlen
int execute_command(const char* command) {
    printf("Führe aus: %s\n", command);
    return system(command);
}

// Funktion zum Schreiben einer Datei mit Inhalt
void write_file(const char* filename, const char* content) {
    FILE* file = fopen(filename, "w");
    if (file == NULL) {
        perror("Fehler beim Öffnen der Datei");
        exit(1);
    }
    fprintf(file, "%s", content);
    fclose(file);
}

int main() {
    printf("=== Xvfb + Chromium Setup für Node 3 ===\n");
    printf("=== Entferne altes VNC-Setup ===\n");

    // Altes VNC stoppen & entfernen (falls vorhanden)
    execute_command("sudo systemctl stop vncserver@* 2>/dev/null || true");
    execute_command("sudo systemctl disable vncserver@* 2>/dev/null || true");
    execute_command("sudo apt-get remove -y tightvncserver tigervnc-standalone-server 2>/dev/null || true");
    execute_command("sudo rm -rf ~/.vnc /tmp/.X11-unix/X* 2>/dev/null || true");

    printf("=== Installiere Xvfb + Chromium ===\n");

    // Update & Install
    execute_command("sudo apt-get update");
    
    const char* packages[] = {
        "xvfb",
        "chromium",
        "chromium-driver",
        "fonts-liberation",
        "libappindicator3-1",
        "libasound2",
        "libatk-bridge2.0-0",
        "libatk1.0-0",
        "libcups2",
        "libgtk-3-0",
        "libnspr4",
        "libnss3",
        "libxss1",
        "xdg-utils",
        NULL
    };
    
    char install_cmd[2048] = "sudo apt-get install -y";
    for (int i = 0; packages[i] != NULL; i++) {
        strcat(install_cmd, " ");
        strcat(install_cmd, packages[i]);
    }
    
    execute_command(install_cmd);

    // Xvfb Systemd Service erstellen
    const char* service_content = 
"[Unit]\n"
"Description=X Virtual Framebuffer\n"
"After=network.target\n"
"\n"
"[Service]\n"
"Type=simple\n"
"User=root\n"
"ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset\n"
"Restart=always\n"
"RestartSec=5\n"
"\n"
"[Install]\n"
"WantedBy=multi-user.target\n";

    write_file("/tmp/xvfb.service", service_content);
    execute_command("sudo mv /tmp/xvfb.service /etc/systemd/system/xvfb.service");

    // Service aktivieren
    execute_command("sudo systemctl daemon-reload");
    execute_command("sudo systemctl enable xvfb");
    execute_command("sudo systemctl start xvfb");

    printf("=== Xvfb läuft auf DISPLAY :99 ===\n");
    printf("Chromium Version:\n");
    
    if (execute_command("chromium --version") != 0) {
        printf("Chromium nicht gefunden\n");
    }

    printf("=== Setup abgeschlossen ===\n");
    printf("=== Altes VNC-Setup wurde entfernt ===\n");

    return 0;
}
