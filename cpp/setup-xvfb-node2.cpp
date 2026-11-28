// abstraction-provenance: {"artifact_sha256": "f3b315f07a1f0584b55a71e1c48636ea094c34ca6e7e6ea4de41fe80e6a6b545", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "cpp"}
// setup-xvfb-node2.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <cstdlib>
#include <unistd.h>
#include <sys/wait.h>
#include <fstream>
#include <vector>
#include <string>

// Xvfb Setup für Node 2 (Netcup VPS)
// Erstellt: 2026-04-09

void executeCommand(const std::string& command) {
    int result = system(command.c_str());
    if (result != 0) {
        std::cerr << "Fehler beim Ausführen: " << command << std::endl;
        exit(EXIT_FAILURE);
    }
}

void writeServiceFile() {
    std::ofstream serviceFile("/tmp/xvfb.service");
    if (!serviceFile.is_open()) {
        std::cerr << "Fehler beim Erstellen der Service-Datei" << std::endl;
        exit(EXIT_FAILURE);
    }

    serviceFile << "[Unit]\n";
    serviceFile << "Description=X Virtual Framebuffer\n";
    serviceFile << "After=network.target\n\n";
    
    serviceFile << "[Service]\n";
    serviceFile << "Type=simple\n";
    serviceFile << "User=openclaw\n";
    serviceFile << "ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset\n";
    serviceFile << "Restart=always\n";
    serviceFile << "RestartSec=5\n\n";
    
    serviceFile << "[Install]\n";
    serviceFile << "WantedBy=multi-user.target\n";
    
    serviceFile.close();
}

int main() {
    std::cout << "=== Xvfb + Chromium Setup für Node 2 ===" << std::endl;

    // Prüfe Root-Rechte
    if (geteuid() != 0) {
        std::cerr << "Dieses Skript benötigt Root-Rechte. Bitte mit sudo ausführen." << std::endl;
        return EXIT_FAILURE;
    }

    // Update & Install
    executeCommand("apt-get update");
    executeCommand("apt-get install -y xvfb chromium-browser chromium-chromedriver fonts-liberation libappindicator3-1 libasound2 libatk-bridge2.0-0 libatk1.0-0 libcups2 libgtk-3-0 libnspr4 libnss3 libxss1 xdg-utils");

    // Xvfb Systemd Service erstellen
    writeServiceFile();
    executeCommand("cp /tmp/xvfb.service /etc/systemd/system/xvfb.service");

    // Service aktivieren
    executeCommand("systemctl daemon-reload");
    executeCommand("systemctl enable xvfb");
    executeCommand("systemctl start xvfb");

    std::cout << "=== Xvfb läuft auf DISPLAY :99 ===" << std::endl;
    std::cout << "Chromium Version:" << std::endl;
    
    // Versuche Chromium-Version auszugeben
    int result = system("chromium-browser --version");
    if (result != 0) {
        std::cout << "Chromium nicht gefunden" << std::endl;
    }

    std::cout << "=== Setup abgeschlossen ===" << std::endl;

    return EXIT_SUCCESS;
}
