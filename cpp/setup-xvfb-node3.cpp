// abstraction-provenance: {"artifact_sha256": "845afd7c4474dba4f08372b19722322d6e999b13a49bf608650c019356fce24d", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "cpp"}
// setup-xvfb-node3.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <cstdlib>
#include <unistd.h>
#include <sys/wait.h>

void executeCommand(const std::string& command) {
    int result = std::system(command.c_str());
    if (result != 0) {
        std::cerr << "Befehl fehlgeschlagen: " << command << std::endl;
    }
}

int main() {
    // Prüfe ob root-Rechte vorhanden sind
    if (geteuid() != 0) {
        std::cerr << "Dieses Skript muss mit root-Rechten ausgeführt werden." << std::endl;
        return 1;
    }

    std::cout << "=== Xvfb + Chromium Setup für Node 3 ===" << std::endl;
    std::cout << "=== Entferne altes VNC-Setup ===" << std::endl;

    // Altes VNC stoppen & entfernen (falls vorhanden)
    executeCommand("systemctl stop vncserver@* 2>/dev/null || true");
    executeCommand("systemctl disable vncserver@* 2>/dev/null || true");
    executeCommand("apt-get remove -y tightvncserver tigervnc-standalone-server 2>/dev/null || true");
    executeCommand("rm -rf ~/.vnc /tmp/.X11-unix/X* 2>/dev/null || true");

    std::cout << "=== Installiere Xvfb + Chromium ===" << std::endl;

    // Update & Install
    executeCommand("apt-get update");
    executeCommand("apt-get install -y xvfb chromium chromium-driver fonts-liberation libappindicator3-1 libasound2 libatk-bridge2.0-0 libatk1.0-0 libcups2 libgtk-3-0 libnspr4 libnss3 libxss1 xdg-utils");

    // Xvfb Systemd Service erstellen
    const char* serviceContent = R"([Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
)";

    FILE* file = fopen("/etc/systemd/system/xvfb.service", "w");
    if (file != nullptr) {
        fputs(serviceContent, file);
        fclose(file);
    } else {
        std::cerr << "Fehler beim Erstellen der Service-Datei" << std::endl;
        return 1;
    }

    // Service aktivieren
    executeCommand("systemctl daemon-reload");
    executeCommand("systemctl enable xvfb");
    executeCommand("systemctl start xvfb");

    std::cout << "=== Xvfb läuft auf DISPLAY :99 ===" << std::endl;
    std::cout << "Chromium Version:" << std::endl;
    
    int result = system("chromium --version");
    if (result != 0) {
        std::cout << "Chromium nicht gefunden" << std::endl;
    }

    std::cout << "=== Setup abgeschlossen ===" << std::endl;
    std::cout << "=== Altes VNC-Setup wurde entfernt ===" << std::endl;

    return 0;
}
