// abstraction-provenance: {"artifact_sha256": "4e5f8d0899eb30118cb52c597524a1164088c95d03b284c0e40f655de38a1ddf", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "java"}
// pplx-status.sh — portiert nach java
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;

public class PplxStatus {
    // Quick status of the codespace Perplexity daemon session.
    public static void main(String[] args) {
        String cfg = System.getenv().getOrDefault("PERPLEXITY_CONFIG_DIR", 
            Paths.get(System.getProperty("user.home"), ".perplexity-mcp").toString());
        String profile = System.getenv().getOrDefault("PERPLEXITY_PROFILE", "codespace");
        String stat = Paths.get(cfg, "profiles", profile, "daemon-status.json").toString();
        
        File statFile = new File(stat);
        if (statFile.exists()) {
            try {
                String content = Files.readString(Paths.get(stat));
                // Pretty print JSON by adding basic indentation
                System.out.println(formatJson(content));
            } catch (IOException e) {
                System.err.println("Error reading file: " + e.getMessage());
            }
        } else {
            System.out.println("no daemon-status.json at " + stat);
        }
        
        System.out.println("--- recent auth lines ---");
        File logFile = new File(cfg, "daemon.log");
        if (logFile.exists()) {
            try {
                List<String> lines = Files.lines(Paths.get(logFile.toString()))
                    .filter(line -> line.toLowerCase().matches(".*authenticated as user.*|.*account tier.*|.*injected .* cookies.*|.*reinit requested.*|.*not-logged-in.*"))
                    .collect(Collectors.toList());
                
                // Print last 6 matching lines
                int start = Math.max(0, lines.size() - 6);
                for (int i = start; i < lines.size(); i++) {
                    System.out.println(lines.get(i));
                }
            } catch (IOException e) {
                // Ignore errors like the original script
            }
        }
    }
    
    // Basic JSON formatting to mimic python's json.tool
    private static String formatJson(String json) {
        StringBuilder formatted = new StringBuilder();
        int indent = 0;
        boolean inString = false;
        boolean escapeNext = false;
        
        for (char c : json.toCharArray()) {
            if (escapeNext) {
                escapeNext = false;
                formatted.append(c);
                continue;
            }
            
            if (c == '\\' && inString) {
                escapeNext = true;
                formatted.append(c);
                continue;
            }
            
            if (c == '"') {
                inString = !inString;
            }
            
            if (!inString) {
                switch (c) {
                    case '{':
                    case '[':
                        formatted.append(c).append("\n");
                        indent++;
                        addIndent(formatted, indent);
                        break;
                    case '}':
                    case ']':
                        formatted.append("\n");
                        indent--;
                        addIndent(formatted, indent);
                        formatted.append(c);
                        break;
                    case ',':
                        formatted.append(c).append("\n");
                        addIndent(formatted, indent);
                        break;
                    case ':':
                        formatted.append(": ");
                        break;
                    default:
                        formatted.append(c);
                        break;
                }
            } else {
                formatted.append(c);
            }
        }
        return formatted.toString();
    }
    
    private static void addIndent(StringBuilder sb, int level) {
        for (int i = 0; i < level; i++) {
            sb.append("  ");
        }
    }
}
