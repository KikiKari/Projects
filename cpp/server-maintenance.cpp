// abstraction-provenance: {"artifact_sha256": "205ef5810fb762a58b24859ebb006209af2e8e8d1a71607af55253aca09e1f01", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "cpp"}
// server-maintenance.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <sstream>
#include <ctime>
#include <iomanip>
#include <cstdlib>
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <chrono>
#include <thread>

class ServerMaintenance {
private:
    std::string LOG_FILE = "/var/log/server-maintenance.log";
    std::string DATE;
    std::string HOST;

    // ANSI color codes
    std::string RED = "\033[0;31m";
    std::string GREEN = "\033[0;32m";
    std::string YELLOW = "\033[1;33m";
    std::string NC = "\033[0m";

    void getCurrentDate() {
        auto now = std::chrono::system_clock::now();
        auto time_t = std::chrono::system_clock::to_time_t(now);
        std::stringstream ss;
        ss << std::put_time(std::localtime(&time_t), "%Y-%m-%d %H:%M:%S");
        DATE = ss.str();
    }

    std::string exec(const char* cmd) {
        std::array<char, 128> buffer;
        std::string result;
        std::unique_ptr<FILE, decltype(&pclose)> pipe(popen(cmd, "r"), pclose);
        if (!pipe) {
            throw std::runtime_error("popen() failed!");
        }
        while (fgets(buffer.data(), buffer.size(), pipe.get()) != nullptr) {
            result += buffer.data();
        }
        return result;
    }

    void logMessage(const std::string& message) {
        std::cout << "[" << DATE << "] " << message << std::endl;
        
        std::ofstream file(LOG_FILE, std::ios::app);
        if (file.is_open()) {
            file << "[" << DATE << "] " << message << std::endl;
            file.close();
        }
    }

    std::vector<std::string> splitString(const std::string& str, char delimiter) {
        std::vector<std::string> tokens;
        std::stringstream ss(str);
        std::string token;
        while (std::getline(ss, token, delimiter)) {
            tokens.push_back(token);
        }
        return tokens;
    }

public:
    ServerMaintenance() {
        getCurrentDate();
        char hostname[1024];
        hostname[1023] = '\0';
        gethostname(hostname, 1023);
        HOST = std::string(hostname);
    }

    void runMaintenance() {
        logMessage("=== Server Maintenance Check ===");

        // 1. APT Update Check
        logMessage("Checking for updates...");
        try {
            std::string aptUpdateResult = exec("apt update -qq 2>&1 | tail -5");
            logMessage(aptUpdateResult);
            
            std::string upgradableResult = exec("apt list --upgradable 2>/dev/null | wc -l");
            int updates = std::stoi(upgradableResult);
            if (updates > 1) {
                logMessage("⚠️ " + std::to_string(updates) + " packages can be upgraded");
            }
        } catch (const std::exception& e) {
            logMessage("Error checking updates: " + std::string(e.what()));
        }

        // 2. RAM Check (8GB total)
        logMessage("Checking RAM usage...");
        try {
            const int RAM_TOTAL = 8192; // 8GB in MB
            std::string freeResult = exec("free -m | awk '/^Mem:/{print $3}'");
            int ramUsed = std::stoi(freeResult);
            int ramPercent = (ramUsed * 100) / RAM_TOTAL;
            logMessage("RAM: " + std::to_string(ramUsed) + "MB / " + std::to_string(RAM_TOTAL) + "MB (" + std::to_string(ramPercent) + "%)");
            
            if (ramPercent > 90) {
                logMessage("🔴 WARNING: RAM usage > 90%!");
            } else if (ramPercent > 80) {
                logMessage("🟡 WARNING: RAM usage > 80%");
            }
        } catch (const std::exception& e) {
            logMessage("Error checking RAM: " + std::string(e.what()));
        }

        // 3. Disk Space Check
        logMessage("Checking disk space...");
        try {
            std::string dfResult = exec("df -h / | tail -1");
            std::vector<std::string> parts = splitString(dfResult, ' ');
            std::string diskInfo = "Disk: " + parts[2] + " / " + parts[1] + " (" + parts[4] + " used)";
            logMessage(diskInfo);
            
            std::string percentStr = exec("df / | tail -1 | awk '{print $5}' | sed 's/%//'"); 
            int diskPercent = std::stoi(percentStr);
            
            if (diskPercent > 90) {
                logMessage("🔴 WARNING: Disk > 90%!");
            } else if (diskPercent > 80) {
                logMessage("🟡 WARNING: Disk > 80%");
            }
        } catch (const std::exception& e) {
            logMessage("Error checking disk space: " + std::string(e.what()));
        }

        // 4. NTP Check
        logMessage("Checking NTP sync...");
        try {
            std::string ntpResult = exec("timedatectl status");
            if (ntpResult.find("NTP synchronized: yes") != std::string::npos) {
                logMessage("✅ NTP synchronized");
            } else {
                logMessage("⚠️ NTP not synchronized");
            }
        } catch (const std::exception& e) {
            logMessage("Error checking NTP: " + std::string(e.what()));
        }

        // 5. OpenClaw Gateway Status
        logMessage("Checking OpenClaw Gateway...");
        try {
            int status = system("systemctl is-active --quiet openclaw-gateway");
            if (status == 0) {
                logMessage("✅ OpenClaw Gateway running");
            } else {
                logMessage("🔴 OpenClaw Gateway NOT running!");
                system("systemctl restart openclaw-gateway");
            }
        } catch (const std::exception& e) {
            logMessage("Error checking OpenClaw Gateway: " + std::string(e.what()));
        }

        // 6. Load Average
        try {
            std::string uptimeResult = exec("uptime");
            size_t pos = uptimeResult.find("load average:");
            if (pos != std::string::npos) {
                std::string loadPart = uptimeResult.substr(pos + 14);
                std::vector<std::string> loads = splitString(loadPart, ',');
                std::string load = loads[0];
                // Remove any trailing spaces
                load.erase(0, load.find_first_not_of(" "));
                logMessage("Load Average: " + load);
            }
        } catch (const std::exception& e) {
            logMessage("Error checking load average: " + std::string(e.what()));
        }

        logMessage("=== Maintenance Complete ===");
        logMessage("");
    }
};

int main() {
    ServerMaintenance maintenance;
    maintenance.runMaintenance();
    return 0;
}
