// abstraction-provenance: {"artifact_sha256": "3e4cad21482c26200fd5c8805cc64014064083005f485e0bdf8ae61ee40131b0", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "java"}
// system_manager.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;

/**
 * System management abstraction for Ubuntu and CentOS 8.
 * Provides command matrix for packages, services, networking.
 */
class SystemCommand {
    public final String ubuntu;
    public final String centos;
    public final String description;

    public SystemCommand(String ubuntu, String centos, String description) {
        this.ubuntu = ubuntu;
        this.centos = centos;
        this.description = description;
    }
}

class SystemManager {
    /**
     * Ubuntu vs CentOS 8 command matrix.
     */
    
    private static final Map<String, SystemCommand> COMMANDS = new HashMap<>();
    
    static {
        COMMANDS.put("install", new SystemCommand(
            "apt-get install -y {package}",
            "dnf install -y {package}",
            "Install a package"
        ));
        COMMANDS.put("remove", new SystemCommand(
            "apt-get remove -y {package}",
            "dnf remove -y {package}",
            "Remove a package"
        ));
        COMMANDS.put("update", new SystemCommand(
            "apt-get update && apt-get upgrade -y",
            "dnf update -y",
            "Update all packages"
        ));
        COMMANDS.put("search", new SystemCommand(
            "apt-cache search {package}",
            "dnf search {package}",
            "Search for package"
        ));
        COMMANDS.put("service_start", new SystemCommand(
            "systemctl start {service}",
            "systemctl start {service}",
            "Start a service"
        ));
        COMMANDS.put("service_stop", new SystemCommand(
            "systemctl stop {service}",
            "systemctl stop {service}",
            "Stop a service"
        ));
        COMMANDS.put("service_enable", new SystemCommand(
            "systemctl enable {service}",
            "systemctl enable {service}",
            "Enable service at boot"
        ));
        COMMANDS.put("service_status", new SystemCommand(
            "systemctl status {service}",
            "systemctl status {service}",
            "Check service status"
        ));
        COMMANDS.put("firewall_allow", new SystemCommand(
            "ufw allow {port}/{proto}",
            "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
            "Open firewall port"
        ));
        COMMANDS.put("firewall_status", new SystemCommand(
            "ufw status",
            "firewall-cmd --list-all",
            "Check firewall status"
        ));
        COMMANDS.put("add_user", new SystemCommand(
            "adduser --disabled-password --gecos '' {username}",
            "adduser {username}",
            "Add system user"
        ));
        COMMANDS.put("add_to_sudo", new SystemCommand(
            "usermod -aG sudo {username}",
            "usermod -aG wheel {username}",
            "Add user to sudoers"
        ));
    }
    
    // Package name mappings (same software, different package names)
    private static final Map<String, Map<String, String>> PACKAGE_MAP = new HashMap<>();
    
    static {
        Map<String, String> apacheMap = new HashMap<>();
        apacheMap.put("ubuntu", "apache2");
        apacheMap.put("centos", "httpd");
        PACKAGE_MAP.put("apache", apacheMap);
        
        Map<String, String> mysqlMap = new HashMap<>();
        mysqlMap.put("ubuntu", "mysql-server");
        mysqlMap.put("centos", "mysql-server");
        PACKAGE_MAP.put("mysql", mysqlMap);
        
        Map<String, String> phpMap = new HashMap<>();
        phpMap.put("ubuntu", "php");
        phpMap.put("centos", "php");
        PACKAGE_MAP.put("php", phpMap);
        
        Map<String, String> nodejsMap = new HashMap<>();
        nodejsMap.put("ubuntu", "nodejs");
        nodejsMap.put("centos", "nodejs");
        PACKAGE_MAP.put("nodejs", nodejsMap);
        
        Map<String, String> nginxMap = new HashMap<>();
        nginxMap.put("ubuntu", "nginx");
        nginxMap.put("centos", "nginx");
        PACKAGE_MAP.put("nginx", nginxMap);
    }
    
    private String os;
    
    public SystemManager(String osType) {
        this.os = osType.toLowerCase();
        if (!this.os.equals("ubuntu") && !this.os.equals("centos")) {
            throw new IllegalArgumentException("Unsupported OS: " + osType);
        }
    }
    
    /**
     * Get the command for an action.
     */
    public String getCommand(String action, Map<String, String> kwargs) {
        SystemCommand cmdTemplate = COMMANDS.get(action);
        if (cmdTemplate == null) {
            throw new IllegalArgumentException("Unknown action: " + action);
        }
        
        // Get OS-specific command
        String cmd;
        if (this.os.equals("ubuntu")) {
            cmd = cmdTemplate.ubuntu;
        } else {
            cmd = cmdTemplate.centos;
        }
        
        // Format with arguments
        for (Map.Entry<String, String> entry : kwargs.entrySet()) {
            cmd = cmd.replace("{" + entry.getKey() + "}", entry.getValue());
        }
        
        return cmd;
    }
    
    /**
     * Get correct package name for OS.
     */
    public String getPackageName(String software) {
        Map<String, String> mapping = PACKAGE_MAP.get(software.toLowerCase());
        if (mapping != null) {
            String packageName = mapping.get(this.os);
            if (packageName != null) {
                return packageName;
            }
        }
        return software;
    }
    
    /**
     * Auto-detect OS type.
     */
    public String detectOs() {
        try {
            String content = new String(Files.readAllBytes(Paths.get("/etc/os-release"))).toLowerCase();
            if (content.contains("ubuntu") || content.contains("debian")) {
                return "ubuntu";
            } else if (content.contains("centos") || content.contains("rhel") || content.contains("fedora")) {
                return "centos";
            }
        } catch (IOException e) {
            // File not found or other I/O error
        }
        return null;
    }
    
    /**
     * Generate a shell script for multiple actions.
     */
    public String generateScript(List<Map<String, Object>> actions) {
        List<String> lines = new ArrayList<>();
        lines.add("#!/bin/bash");
        lines.add("set -e");
        lines.add("");
        
        for (Map<String, Object> action : actions) {
            @SuppressWarnings("unchecked")
            Map<String, String> kwargs = (Map<String, String>) action.clone();
            String cmdName = (String) kwargs.remove("action");
            
            SystemCommand cmdInfo = COMMANDS.get(cmdName);
            if (cmdInfo != null) {
                lines.add("# " + cmdInfo.description);
            }
            
            lines.add(getCommand(cmdName, kwargs));
            lines.add("");
        }
        
        return String.join("\n", lines);
    }
    
    public static void main(String[] args) {
        // Simple argument parsing simulation
        // In a real application, you would use a proper argument parser library
        
        if (args.length < 4) {
            System.out.println("Usage: java SystemManager --os [ubuntu|centos] --action ACTION [--package PACKAGE] [--service SERVICE] [--port PORT] [--proto PROTO] [--username USERNAME] [--generate]");
            return;
        }
        
        String os = null;
        String action = null;
        String packageArg = null;
        String service = null;
        String port = null;
        String proto = "tcp";
        String username = null;
        boolean generate = false;
        
        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--os":
                    if (i + 1 < args.length) os = args[++i];
                    break;
                case "--action":
                    if (i + 1 < args.length) action = args[++i];
                    break;
                case "--package":
                    if (i + 1 < args.length) packageArg = args[++i];
                    break;
                case "--service":
                    if (i + 1 < args.length) service = args[++i];
                    break;
                case "--port":
                    if (i + 1 < args.length) port = args[++i];
                    break;
                case "--proto":
                    if (i + 1 < args.length) proto = args[++i];
                    break;
                case "--username":
                    if (i + 1 < args.length) username = args[++i];
                    break;
                case "--generate":
                    generate = true;
                    break;
            }
        }
        
        if (os == null || action == null) {
            System.err.println("Both --os and --action are required");
            return;
        }
        
        SystemManager manager = new SystemManager(os);
        
        // Build kwargs from args
        Map<String, String> kwargs = new HashMap<>();
        if (packageArg != null) {
            kwargs.put("package", manager.getPackageName(packageArg));
        }
        if (service != null) {
            kwargs.put("service", service);
        }
        if (port != null) {
            kwargs.put("port", port);
            kwargs.put("proto", proto);
        }
        if (username != null) {
            kwargs.put("username", username);
        }
        
        String cmd = manager.getCommand(action, kwargs);
        
        if (generate) {
            System.out.println(cmd);
        } else {
            System.out.println("Executing: " + cmd);
            // Process execution would go here
            // ProcessBuilder pb = new ProcessBuilder("bash", "-c", cmd);
            // pb.inheritIO();
            // pb.start();
        }
    }
}
