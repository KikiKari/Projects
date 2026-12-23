// abstraction-provenance: {"artifact_sha256": "9483d198933dccc3d9e198ab02b4e33c1c04d4e73a8aa6846fe52af6a52c5dec", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "java"}
// sync_status.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.attribute.FileTime;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Stream;

/**
 * Sync Status - Zeigt Status aller Skills
 */
public class SyncStatus {
    private static final Path CLAWHUB_DIR =
            Paths.get("/home/openclaw/.openclaw/workspace/skills");
    private static final Path GIT_DIR =
            Paths.get("/home/openclaw/.openclaw/workspace/git/skills");
    private static final Path STATE_FILE =
            Paths.get("/home/openclaw/.openclaw/workspace/db/sync_state.json");

    private static final DateTimeFormatter DATE_FORMAT =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    /**
     * Prüft Status eines Skills.
     */
    public static Map<String, Object> checkSkillStatus(String skillName) {
        Path clawhubPath = CLAWHUB_DIR.resolve(skillName);
        Path gitPath = GIT_DIR.resolve(skillName);

        boolean inClawhub = Files.exists(clawhubPath);
        boolean inGit = Files.exists(gitPath);

        Map<String, Object> status = new LinkedHashMap<>();
        status.put("name", skillName);
        status.put("in_clawhub", inClawhub);
        status.put("in_git", inGit);
        status.put("has_git_repo", inGit && Files.exists(gitPath.resolve(".git")));
        status.put("status", "unknown");

        Map<String, String> lastModified = new LinkedHashMap<>();
        status.put("last_modified", lastModified);

        if (inClawhub && !inGit) {
            status.put("status", "only_clawhub");
        } else if (inGit && !inClawhub) {
            status.put("status", "only_git");
        } else if (inClawhub && inGit) {
            try {
                long clawhubMtime = latestFileMtime(clawhubPath, false);
                long gitMtime = latestFileMtime(gitPath, true);

                lastModified.put("clawhub", formatTimestamp(clawhubMtime));
                lastModified.put("git", formatTimestamp(gitMtime));

                if (Math.abs(clawhubMtime - gitMtime) < 60_000L) {
                    status.put("status", "synced");
                } else if (clawhubMtime > gitMtime) {
                    status.put("status", "clawhub_newer");
                } else {
                    status.put("status", "git_newer");
                }
            } catch (Exception e) {
                status.put("status", "error");
            }
        }

        return status;
    }

    private static long latestFileMtime(Path root, boolean excludeGitPaths) throws IOException {
        long latest = Long.MIN_VALUE;
        try (Stream<Path> paths = Files.walk(root)) {
            for (Path path : (Iterable<Path>) paths::iterator) {
                if (path.equals(root) || !Files.isRegularFile(path)) {
                    continue;
                }
                if (excludeGitPaths && path.toString().contains(".git")) {
                    continue;
                }

                FileTime modified = Files.getLastModifiedTime(path);
                latest = Math.max(latest, modified.toMillis());
            }
        }

        if (latest == Long.MIN_VALUE) {
            throw new IllegalStateException("No files found");
        }
        return latest;
    }

    private static String formatTimestamp(long timestampMillis) {
        return LocalDateTime.ofInstant(
                Instant.ofEpochMilli(timestampMillis),
                ZoneId.systemDefault()
        ).format(DATE_FORMAT);
    }

    /**
     * Hauptfunktion.
     */
    public static void main(String[] args) throws Exception {
        System.out.println("=".repeat(80));
        System.out.println("ClawHub ↔ Git Sync Status");
        System.out.println("=".repeat(80));
        System.out.println("Zeitpunkt: " + LocalDateTime.now().format(DATE_FORMAT));
        System.out.println();

        Set<String> allSkills = new TreeSet<>();
        addSkillsFromDirectory(CLAWHUB_DIR, allSkills);
        addSkillsFromDirectory(GIT_DIR, allSkills);

        Map<String, List<Map<String, Object>>> categories = new LinkedHashMap<>();
        categories.put("synced", new ArrayList<>());
        categories.put("clawhub_newer", new ArrayList<>());
        categories.put("git_newer", new ArrayList<>());
        categories.put("only_clawhub", new ArrayList<>());
        categories.put("only_git", new ArrayList<>());
        categories.put("error", new ArrayList<>());

        for (String skill : allSkills) {
            Map<String, Object> status = checkSkillStatus(skill);
            @SuppressWarnings("unchecked")
            List<Map<String, Object>> category =
                    categories.get((String) status.get("status"));
            category.add(status);
        }

        System.out.printf("📊 Gesamt: %d Skills%n%n", allSkills.size());

        printSimpleCategory(categories, "synced", "✅ Synchronisiert");
        printTimestampCategory(
                categories, "clawhub_newer", "🔄 ClawHub neuer", "clawhub", "ClawHub");
        printTimestampCategory(
                categories, "git_newer", "🔄 Git neuer", "git", "Git");
        printSimpleCategory(categories, "only_clawhub", "📦 Nur in ClawHub");
        printSimpleCategory(categories, "only_git", "📁 Nur in Git");
        printSimpleCategory(categories, "error", "❌ Fehler");

        if (Files.exists(STATE_FILE)) {
            Object parsed = new JsonParser(Files.readString(STATE_FILE)).parse();
            Map<?, ?> state = (Map<?, ?>) parsed;
            Object lastSyncValue = state.get("last_sync");
            Map<?, ?> lastSync = lastSyncValue == null
                    ? new LinkedHashMap<>()
                    : (Map<?, ?>) lastSyncValue;
            List<?> lastRuns = new ArrayList<>(lastSync.keySet());
            if (!lastRuns.isEmpty()) {
                System.out.println("📅 Letzter automatischer Sync: "
                        + lastRuns.get(lastRuns.size() - 1));
            }
        }

        System.out.println("=".repeat(80));
    }

    private static void addSkillsFromDirectory(Path directory, Set<String> skills)
            throws IOException {
        if (!Files.exists(directory)) {
            return;
        }

        try (Stream<Path> entries = Files.list(directory)) {
            entries.filter(Files::isDirectory)
                    .map(path -> path.getFileName().toString())
                    .filter(name -> !name.startsWith("."))
                    .forEach(skills::add);
        }
    }

    private static void printSimpleCategory(
            Map<String, List<Map<String, Object>>> categories,
            String key,
            String heading) {
        List<Map<String, Object>> entries = categories.get(key);
        if (!entries.isEmpty()) {
            System.out.printf("%s (%d)%n", heading, entries.size());
            for (Map<String, Object> entry : entries) {
                System.out.printf("   - %s%n", entry.get("name"));
            }
            System.out.println();
        }
    }

    private static void printTimestampCategory(
            Map<String, List<Map<String, Object>>> categories,
            String key,
            String heading,
            String timestampKey,
            String label) {
        List<Map<String, Object>> entries = categories.get(key);
        if (!entries.isEmpty()) {
            System.out.printf("%s (%d)%n", heading, entries.size());
            for (Map<String, Object> entry : entries) {
                @SuppressWarnings("unchecked")
                Map<String, String> lastModified =
                        (Map<String, String>) entry.get("last_modified");
                System.out.printf("   - %s (%s: %s)%n",
                        entry.get("name"), label, lastModified.get(timestampKey));
            }
            System.out.println();
        }
    }

    private static final class JsonParser {
        private final String input;
        private int position;

        JsonParser(String input) {
            this.input = input;
        }

        Object parse() {
            skipWhitespace();
            Object value = parseValue();
            skipWhitespace();
            if (position != input.length()) {
                throw new IllegalArgumentException("Unexpected content in JSON");
            }
            return value;
        }

        private Object parseValue() {
            skipWhitespace();
            if (position >= input.length()) {
                throw new IllegalArgumentException("Unexpected end of JSON");
            }

            char current = input.charAt(position);
            if (current == '{') {
                return parseObject();
            }
            if (current == '[') {
                return parseArray();
            }
            if (current == '"') {
                return parseString();
            }
            if (current == 't') {
                consumeLiteral("true");
                return Boolean.TRUE;
            }
            if (current == 'f') {
                consumeLiteral("false");
                return Boolean.FALSE;
            }
            if (current == 'n') {
                consumeLiteral("null");
                return null;
            }
            if (current == '-' || Character.isDigit(current)) {
                return parseNumber();
            }
            throw new IllegalArgumentException("Invalid JSON value at position " + position);
        }

        private Map<String, Object> parseObject() {
            position++;
            skipWhitespace();
            Map<String, Object> object = new LinkedHashMap<>();

            if (consumeIf('}')) {
                return object;
            }

            while (true) {
                skipWhitespace();
                if (position >= input.length() || input.charAt(position) != '"') {
                    throw new IllegalArgumentException("Expected JSON object key");
                }
                String key = parseString();
                skipWhitespace();
                expect(':');
                object.put(key, parseValue());
                skipWhitespace();

                if (consumeIf('}')) {
                    return object;
                }
                expect(',');
            }
        }

        private List<Object> parseArray() {
            position++;
            skipWhitespace();
            List<Object> array = new ArrayList<>();

            if (consumeIf(']')) {
                return array;
            }

            while (true) {
                array.add(parseValue());
                skipWhitespace();
                if (consumeIf(']')) {
                    return array;
                }
                expect(',');
            }
        }

        private String parseString() {
            expect('"');
            StringBuilder result = new StringBuilder();

            while (position < input.length()) {
                char current = input.charAt(position++);
                if (current == '"') {
                    return result.toString();
                }
                if (current != '\\') {
                    result.append(current);
                    continue;
                }
                if (position >= input.length()) {
                    throw new IllegalArgumentException("Incomplete JSON escape");
                }

                char escape = input.charAt(position++);
                switch (escape) {
                    case '"':
                        result.append('"');
                        break;
                    case '\\':
                        result.append('\\');
                        break;
                    case '/':
                        result.append('/');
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
                        if (position + 4 > input.length()) {
                            throw new IllegalArgumentException("Incomplete Unicode escape");
                        }
                        int codePoint = Integer.parseInt(input.substring(position, position + 4), 16);
                        result.append((char) codePoint);
                        position += 4;
                        break;
                    default:
                        throw new IllegalArgumentException("Invalid JSON escape");
                }
            }

            throw new IllegalArgumentException("Unterminated JSON string");
        }

        private Number parseNumber() {
            int start = position;
            if (input.charAt(position) == '-') {
                position++;
            }
            while (position < input.length() && Character.isDigit(input.charAt(position))) {
                position++;
            }

            boolean fractional = false;
            if (position < input.length() && input.charAt(position) == '.') {
                fractional = true;
                position++;
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }

            if (position < input.length()
                    && (input.charAt(position) == 'e' || input.charAt(position) == 'E')) {
                fractional = true;
                position++;
                if (position < input.length()
                        && (input.charAt(position) == '+' || input.charAt(position) == '-')) {
                    position++;
                }
                while (position < input.length() && Character.isDigit(input.charAt(position))) {
                    position++;
                }
            }

            String number = input.substring(start, position);
            return fractional ? Double.valueOf(number) : Long.valueOf(number);
        }

        private void consumeLiteral(String literal) {
            if (!input.startsWith(literal, position)) {
                throw new IllegalArgumentException("Invalid JSON literal");
            }
            position += literal.length();
        }

        private void expect(char expected) {
            skipWhitespace();
            if (position >= input.length() || input.charAt(position) != expected) {
                throw new IllegalArgumentException("Expected '" + expected + "'");
            }
            position++;
        }

        private boolean consumeIf(char expected) {
            skipWhitespace();
            if (position < input.length() && input.charAt(position) == expected) {
                position++;
                return true;
            }
            return false;
        }

        private void skipWhitespace() {
            while (position < input.length()
                    && Character.isWhitespace(input.charAt(position))) {
                position++;
            }
        }
    }
}
