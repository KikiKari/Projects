// abstraction-provenance: {"artifact_sha256": "3f6337df4e1bf6bbc8c15e8d81a1f0fdba0ceb7c9a060a73af1bd92d7b72e1e4", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "java"}
// update-nodes-report.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.FormatStyle;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class UpdateNodesReport {
    private static final String GREEN = "\u001B[32m";
    private static final String YELLOW = "\u001B[33m";
    private static final String RED = "\u001B[31m";
    private static final String BLUE = "\u001B[34m";
    private static final String RESET = "\u001B[0m";

    private static final Path DASHBOARD_PATH = getDashboardPath();

    private static Path getDashboardPath() {
        try {
            Path location = Paths.get(UpdateNodesReport.class.getProtectionDomain()
                    .getCodeSource().getLocation().toURI());
            if (!Files.isDirectory(location)) {
                location = location.getParent();
            }
            if (location == null) {
                location = Paths.get("").toAbsolutePath();
            }
            return location.resolve("../dashboards/nodes-overview.md").normalize();
        } catch (Exception e) {
            return Paths.get("..", "dashboards", "nodes-overview.md").toAbsolutePath().normalize();
        }
    }

    private static Object getNodeStatus() {
        try {
            Process process = new ProcessBuilder("openclaw", "nodes", "status", "--json").start();
            byte[] stdout = readAll(process.getInputStream());
            byte[] stderr = readAll(process.getErrorStream());
            int exitCode = process.waitFor();

            if (exitCode != 0) {
                String message = "Command failed: openclaw nodes status --json";
                String stderrText = new String(stderr, StandardCharsets.UTF_8);
                if (!stderrText.isEmpty()) {
                    message += "\n" + stderrText;
                }
                throw new IOException(message);
            }

            return new JsonParser(new String(stdout, StandardCharsets.UTF_8)).parse();
        } catch (Exception err) {
            System.err.println(RED + "❌ Fehler beim Abrufen des Node-Status:" + RESET + " " + err.getMessage());
            return new ArrayList<>();
        }
    }

    private static byte[] readAll(InputStream input) throws IOException {
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        byte[] buffer = new byte[8192];
        int count;
        while ((count = input.read(buffer)) != -1) {
            output.write(buffer, 0, count);
        }
        return output.toByteArray();
    }

    private static void updateDashboard(Object nodeData) {
        String now = formatDateTime(Instant.now(), ZoneId.of("Europe/Berlin"));

        // Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
        Map<String, NodeConfig> nodeConfig = new LinkedHashMap<>();
        nodeConfig.put("1", new NodeConfig("Gateway", "Ubuntu 22.04", "152.53.145.65", "10.10.0.1", "–", "Gateway"));
        nodeConfig.put("2", new NodeConfig("Netcup Server", "Ubuntu 22.04", "78.46.123.10", "10.10.0.2", "–", "Node"));
        nodeConfig.put("3", new NodeConfig("xNetX VPS", "Debian 11", "5.45.105.20", "–", "Port 18794", "Node"));
        nodeConfig.put("4", new NodeConfig("Webhosting", "Shared Linux", "–", "–", "–", "–"));
        nodeConfig.put("5", new NodeConfig("Redmi Note 11", "Android", "–", "10.10.0.5", "–", "Node"));
        nodeConfig.put("6", new NodeConfig("Lenovo (Win)", "Windows 11", "–", "–", "–", "Node"));

        List<?> nodes = (List<?>) nodeData;
        List<String> rows = new ArrayList<>();

        for (Map.Entry<String, NodeConfig> entry : nodeConfig.entrySet()) {
            String nodeId = entry.getKey();
            NodeConfig cfg = entry.getValue();
            Map<String, Object> node = findNode(nodes, nodeId, firstWord(cfg.name));

            String statusVPN = node != null
                    ? ("paired".equals(node.get("status")) ? "✅" : "🔴")
                    : "⚠️";
            String statusSSH = !"–".equals(cfg.tunnel) ? "✅" : "❌";
            String sshKey;
            if ("2".equals(nodeId) || "3".equals(nodeId)) {
                sshKey = "❌ (Pending)";
            } else if ("1".equals(nodeId)) {
                sshKey = "Local (id_ed25519)";
            } else {
                sshKey = "❌";
            }

            String lastCheck = node != null
                    ? formatLastSeen(node.get("lastSeen"))
                    : "–";

            rows.add("| " + nodeId + "    | " + cfg.name + " | " + cfg.os + " | " + cfg.ip
                    + " | " + cfg.mode + "       | " + cfg.wg + "             | " + cfg.tunnel
                    + " | " + statusVPN + " | " + statusSSH + " | " + sshKey + " | " + lastCheck + " |");
        }

        String content = "# Nodes Overview (Network Status)\n"
                + "\n"
                + "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |\n"
                + "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|\n"
                + String.join("\n", rows)
                + "\n"
                + "\n"
                + "> 💡 **Legende:** \n"
                + "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes\n"
                + "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)\n"
                + "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard\n"
                + "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv\n"
                + "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist\n"
                + "> - Letzter Stand: **" + now + " CET**\n"
                + "\n"
                + "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*";

        try {
            Files.write(DASHBOARD_PATH, content.getBytes(StandardCharsets.UTF_8));
            System.out.println(GREEN + "✅ Dashboard aktualisiert:" + RESET + " " + DASHBOARD_PATH);
        } catch (Exception err) {
            System.err.println(RED + "❌ Fehler beim Schreiben der Datei:" + RESET + " " + err.getMessage());
        }
    }

    private static Map<String, Object> findNode(List<?> nodes, String nodeId, String namePrefix) {
        for (Object value : nodes) {
            Map<String, Object> node = castObject(value);
            if (nodeId.equals(node.get("nodeId"))) {
                return node;
            }
            Object name = node.get("name");
            if (name instanceof String && ((String) name).contains(namePrefix)) {
                return node;
            }
        }
        return null;
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> castObject(Object value) {
        return (Map<String, Object>) value;
    }

    private static String firstWord(String name) {
        int space = name.indexOf(' ');
        return space < 0 ? name : name.substring(0, space);
    }

    private static String formatLastSeen(Object value) {
        double seconds;
        if (value == null) {
            seconds = 0;
        } else if (value instanceof Number) {
            seconds = ((Number) value).doubleValue();
        } else if (value instanceof Boolean) {
            seconds = (Boolean) value ? 1 : 0;
        } else {
            try {
                seconds = Double.parseDouble(String.valueOf(value));
            } catch (NumberFormatException e) {
                return "Invalid Date";
            }
        }

        double milliseconds = seconds * 1000.0;
        if (!Double.isFinite(milliseconds) || Math.abs(milliseconds) > 8.64e15) {
            return "Invalid Date";
        }

        try {
            long epochMillis = (long) milliseconds;
            return formatDateTime(Instant.ofEpochMilli(epochMillis), ZoneId.systemDefault());
        } catch (Exception e) {
            return "Invalid Date";
        }
    }

    private static String formatDateTime(Instant instant, ZoneId zone) {
        DateTimeFormatter formatter = DateTimeFormatter
                .ofLocalizedDateTime(FormatStyle.MEDIUM)
                .withLocale(Locale.GERMANY);
        return formatter.format(ZonedDateTime.ofInstant(instant, zone));
    }

    private static final class NodeConfig {
        final String name;
        final String os;
        final String ip;
        final String wg;
        final String tunnel;
        final String mode;

        NodeConfig(String name, String os, String ip, String wg, String tunnel, String mode) {
            this.name = name;
            this.os = os;
            this.ip = ip;
            this.wg = wg;
            this.tunnel = tunnel;
            this.mode = mode;
        }
    }

    private static final class JsonParser {
        private final String text;
        private int index;

        JsonParser(String text) {
            this.text = text;
        }

        Object parse() {
            skipWhitespace();
            Object value = parseValue();
            skipWhitespace();
            if (index != text.length()) {
                throw error("Unexpected trailing content");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (index >= text.length()) {
                throw error("Unexpected end of input");
            }

            char c = text.charAt(index);
            if (c == '{') {
                return parseObject();
            }
            if (c == '[') {
                return parseArray();
            }
            if (c == '"') {
                return parseString();
            }
            if (c == 't') {
                expectLiteral("true");
                return Boolean.TRUE;
            }
            if (c == 'f') {
                expectLiteral("false");
                return Boolean.FALSE;
            }
            if (c == 'n') {
                expectLiteral("null");
                return null;
            }
            if (c == '-' || (c >= '0' && c <= '9')) {
                return parseNumber();
            }
            throw error("Unexpected character");
        }

        private Map<String, Object> parseObject() {
            index++;
            Map<String, Object> object = new LinkedHashMap<>();
            skipWhitespace();
            if (consume('}')) {
                return object;
            }

            while (true) {
                skipWhitespace();
                if (index >= text.length() || text.charAt(index) != '"') {
                    throw error("Expected property name");
                }
                String key = parseString();
                skipWhitespace();
                if (!consume(':')) {
                    throw error("Expected ':'");
                }
                object.put(key, parseValue());
                skipWhitespace();
                if (consume('}')) {
                    return object;
                }
                if (!consume(',')) {
                    throw error("Expected ',' or '}'");
                }
            }
        }

        private List<Object> parseArray() {
            index++;
            List<Object> array = new ArrayList<>();
            skipWhitespace();
            if (consume(']')) {
                return array;
            }

            while (true) {
                array.add(parseValue());
                skipWhitespace();
                if (consume(']')) {
                    return array;
                }
                if (!consume(',')) {
                    throw error("Expected ',' or ']'");
                }
            }
        }

        private String parseString() {
            index++;
            StringBuilder result = new StringBuilder();
            while (index < text.length()) {
                char c = text.charAt(index++);
                if (c == '"') {
                    return result.toString();
                }
                if (c == '\\') {
                    if (index >= text.length()) {
                        throw error("Unterminated escape sequence");
                    }
                    char escape = text.charAt(index++);
                    switch (escape) {
                        case '"':
                        case '\\':
                        case '/':
                            result.append(escape);
                            break;
                        case 'b':
                            result.append('\b');
                            break;
                        case 'f':
                            result.append('\f');
                            break;
                        case 'n':
                            result.append('\n');
                            break;
                        case 'r':
                            result.append('\r');
                            break;
                        case 't':
                            result.append('\t');
                            break;
                        case 'u':
                            if (index + 4 > text.length()) {
                                throw error("Invalid Unicode escape");
                            }
                            try {
                                result.append((char) Integer.parseInt(text.substring(index, index + 4), 16));
                            } catch (NumberFormatException e) {
                                throw error("Invalid Unicode escape");
                            }
                            index += 4;
                            break;
                        default:
                            throw error("Invalid escape character");
                    }
                } else {
                    if (c < 0x20) {
                        throw error("Unescaped control character");
                    }
                    result.append(c);
                }
            }
            throw error("Unterminated string");
        }

        private Number parseNumber() {
            int start = index;
            if (consume('-') && index >= text.length()) {
                throw error("Invalid number");
            }
            if (consume('0')) {
                if (index < text.length() && Character.isDigit(text.charAt(index))) {
                    throw error("Leading zero in number");
                }
            } else {
                if (index >= text.length() || !Character.isDigit(text.charAt(index))) {
                    throw error("Invalid number");
                }
                while (index < text.length() && Character.isDigit(text.charAt(index))) {
                    index++;
                }
            }
            if (consume('.')) {
                if (index >= text.length() || !Character.isDigit(text.charAt(index))) {
                    throw error("Invalid number");
                }
                while (index < text.length() && Character.isDigit(text.charAt(index))) {
                    index++;
                }
            }
            if (index < text.length() && (text.charAt(index) == 'e' || text.charAt(index) == 'E')) {
                index++;
                if (index < text.length() && (text.charAt(index) == '+' || text.charAt(index) == '-')) {
                    index++;
                }
                if (index >= text.length() || !Character.isDigit(text.charAt(index))) {
                    throw error("Invalid number");
                }
                while (index < text.length() && Character.isDigit(text.charAt(index))) {
                    index++;
                }
            }

            String number = text.substring(start, index);
            try {
                return Double.valueOf(number);
            } catch (NumberFormatException e) {
                throw error("Invalid number");
            }
        }

        private void expectLiteral(String literal) {
            if (!text.startsWith(literal, index)) {
                throw error("Invalid value");
            }
            index += literal.length();
        }

        private boolean consume(char expected) {
            if (index < text.length() && text.charAt(index) == expected) {
                index++;
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (index < text.length()) {
                char c = text.charAt(index);
                if (c == ' ' || c == '\n' || c == '\r' || c == '\t') {
                    index++;
                } else {
                    break;
                }
            }
        }

        private IllegalArgumentException error(String message) {
            return new IllegalArgumentException(message + " at position " + index);
        }
    }

    public static void main(String[] args) {
        System.out.println(BLUE + "🔄 Aktualisiere Nodes-Übersicht..." + RESET);
        Object nodes = getNodeStatus();
        updateDashboard(nodes);
    }
}
