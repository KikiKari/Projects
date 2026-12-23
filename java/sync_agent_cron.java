// abstraction-provenance: {"artifact_sha256": "a91410cafb475f79295d54a38f8d0d25316de5c0310a4ad1bfeba8ffd13cf839", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "java"}
// sync_agent_cron.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardOpenOption;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Stream;

public class SyncAgentCron {
    private static final Path CLAWHUB_DIR =
            Paths.get("/home/openclaw/.openclaw/workspace/skills");
    private static final Path GIT_DIR =
            Paths.get("/home/openclaw/.openclaw/workspace/git/skills");
    private static final Path LOG_FILE =
            Paths.get("/home/openclaw/.openclaw/workspace/logs/sync-agent.log");
    private static final Path STATE_FILE =
            Paths.get("/home/openclaw/.openclaw/workspace/db/sync_state.json");
    private static final String PYTHON_MODULE_DIR =
            "/home/openclaw/.openclaw/workspace/scripts";

    private static final DateTimeFormatter LOG_TIME =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss", Locale.ROOT);
    private static final DateTimeFormatter ISO_SECONDS =
            DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss", Locale.ROOT);

    private static final String PYTHON_BRIDGE =
            "import sys, pathlib, base64\n" +
            "sys.path.append(" + pythonString(PYTHON_MODULE_DIR) + ")\n" +
            "import sync_clawhub_git\n" +
            "def bridge_log(message, level='INFO'):\n" +
            "    print('__LOG__' + str(message) + '\\t' + str(level))\n" +
            "sync_clawhub_git.log = bridge_log\n" +
            "action = sys.argv[1]\n" +
            "value = base64.b64decode(sys.argv[2]).decode('utf-8')\n" +
            "if action == 'validate':\n" +
            "    result = sync_clawhub_git.validate_skill(pathlib.Path(value))\n" +
            "elif action == 'sync_to_git':\n" +
            "    result = sync_clawhub_git.sync_to_git(value, dry_run=False)\n" +
            "elif action == 'sync_to_clawhub':\n" +
            "    result = sync_clawhub_git.sync_to_clawhub(value, dry_run=False)\n" +
            "else:\n" +
            "    raise ValueError('Unknown action: ' + action)\n" +
            "print('__RESULT__' + ('1' if result else '0'))\n";

    private static final class Changes {
        final List<String> newInClawhub = new ArrayList<>();
        final List<String> newInGit = new ArrayList<>();
        final List<SkillDiff> clawhubNewer = new ArrayList<>();
        final List<SkillDiff> gitNewer = new ArrayList<>();
        final List<String> synced = new ArrayList<>();
    }

    private static final class SkillDiff {
        final String skill;
        final double seconds;

        SkillDiff(String skill, double seconds) {
            this.skill = skill;
            this.seconds = seconds;
        }
    }

    private static final class Results {
        final List<String> syncedToGit = new ArrayList<>();
        final List<String> syncedToClawhub = new ArrayList<>();
        final List<String> upToDate = new ArrayList<>();
        final List<String> errors = new ArrayList<>();
    }

    public static void main(String[] args) throws Exception {
        writeToLog("=".repeat(70));
        writeToLog("CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF");
        writeToLog("Zeitstempel: " + isoNow());
        writeToLog("=".repeat(70));

        Set<String> clawhubSkills = listSkills(CLAWHUB_DIR);
        Set<String> gitSkills = listSkills(GIT_DIR);

        writeToLog("\n[DRY-RUN] Analysiere Änderungen...");

        Changes changes = new Changes();
        for (String skill : clawhubSkills) {
            if (!gitSkills.contains(skill)) {
                changes.newInClawhub.add(skill);
            }
        }
        for (String skill : gitSkills) {
            if (!clawhubSkills.contains(skill)) {
                changes.newInGit.add(skill);
            }
        }

        for (String skill : clawhubSkills) {
            if (!gitSkills.contains(skill)) {
                continue;
            }

            double diff = fileMtime(CLAWHUB_DIR.resolve(skill))
                    - fileMtime(GIT_DIR.resolve(skill));

            if (Math.abs(diff) > 60) {
                if (diff > 0) {
                    changes.clawhubNewer.add(new SkillDiff(skill, diff));
                } else {
                    changes.gitNewer.add(new SkillDiff(skill, Math.abs(diff)));
                }
            } else {
                changes.synced.add(skill);
            }
        }

        int totalChanges = changes.newInClawhub.size()
                + changes.newInGit.size()
                + changes.clawhubNewer.size()
                + changes.gitNewer.size();

        writeToLog("Neu in ClawHub: " + changes.newInClawhub.size());
        writeToLog("Neu in Git: " + changes.newInGit.size());
        writeToLog("ClawHub neuer: " + changes.clawhubNewer.size());
        writeToLog("Git neuer: " + changes.gitNewer.size());
        writeToLog("Synchron: " + changes.synced.size());

        if (totalChanges == 0) {
            writeToLog("\n✅ Keine Änderungen erkannt. Sync nicht nötig.");
            writeToLog("=".repeat(70));
            return;
        }

        writeToLog("\n🔄 " + totalChanges + " Änderungen erkannt - starte Synchronisation...");

        Results results = new Results();

        for (String skill : changes.newInClawhub) {
            try {
                if (invokePython("validate", CLAWHUB_DIR.resolve(skill).toString())) {
                    writeToLog("→ Synchronisiere " + skill + " zu Git...");
                    if (invokePython("sync_to_git", skill)) {
                        Path gitPath = GIT_DIR.resolve(skill);
                        runGit(gitPath, "init", "-q");
                        runGit(gitPath, "add", ".", "-f");
                        runGit(gitPath, "commit", "-m", "Initial: " + skill, "-q");
                        results.syncedToGit.add(skill);
                        writeToLog("  ✓ " + skill + " synchronisiert");
                    }
                } else {
                    results.errors.add(skill + " (invalid)");
                }
            } catch (Exception e) {
                writeToLog("  ✗ ERROR: " + skill + " - " + e, "ERROR");
                results.errors.add(skill);
            }
        }

        for (String skill : changes.newInGit) {
            try {
                if (invokePython("validate", GIT_DIR.resolve(skill).toString())) {
                    writeToLog("→ Synchronisiere " + skill + " zu ClawHub...");
                    if (invokePython("sync_to_clawhub", skill)) {
                        results.syncedToClawhub.add(skill);
                        writeToLog("  ✓ " + skill + " synchronisiert");
                    }
                } else {
                    results.errors.add(skill + " (invalid)");
                }
            } catch (Exception e) {
                writeToLog("  ✗ ERROR: " + skill + " - " + e, "ERROR");
                results.errors.add(skill);
            }
        }

        for (SkillDiff entry : changes.clawhubNewer) {
            String skill = entry.skill;
            try {
                writeToLog("→ Update " + skill + " (ClawHub +"
                        + String.format(Locale.ROOT, "%.0f", entry.seconds) + "s neuer)...");
                if (invokePython("sync_to_git", skill)) {
                    Path gitPath = GIT_DIR.resolve(skill);
                    runGit(gitPath, "add", ".", "-f");
                    String timestamp = LocalDateTime.now().format(
                            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm", Locale.ROOT));
                    runGit(gitPath, "commit", "-m", "Sync from ClawHub: " + timestamp, "-q");
                    results.syncedToGit.add(skill);
                    writeToLog("  ✓ " + skill + " aktualisiert");
                }
            } catch (Exception e) {
                writeToLog("  ✗ ERROR: " + skill + " - " + e, "ERROR");
                results.errors.add(skill);
            }
        }

        for (SkillDiff entry : changes.gitNewer) {
            String skill = entry.skill;
            try {
                writeToLog("→ Update " + skill + " (Git +"
                        + String.format(Locale.ROOT, "%.0f", entry.seconds) + "s neuer)...");
                if (invokePython("sync_to_clawhub", skill)) {
                    results.syncedToClawhub.add(skill);
                    writeToLog("  ✓ " + skill + " aktualisiert");
                }
            } catch (Exception e) {
                writeToLog("  ✗ ERROR: " + skill + " - " + e, "ERROR");
                results.errors.add(skill);
            }
        }

        results.upToDate.addAll(changes.synced);

        writeToLog("\n" + "=".repeat(70));
        writeToLog("SYNCHRONISATION ABGESCHLOSSEN");
        writeToLog("=".repeat(70));
        writeToLog("Zu Git synchronisiert:     " + results.syncedToGit.size());
        writeToLog("Zu ClawHub synchronisiert: " + results.syncedToClawhub.size());
        writeToLog("Bereits aktuell:           " + results.upToDate.size());
        writeToLog("Fehler:                    " + results.errors.size());
        if (!results.errors.isEmpty()) {
            writeToLog("  Fehlerhafte: " + String.join(", ", results.errors));
        }
        writeToLog("=".repeat(70));

        Files.createDirectories(STATE_FILE.getParent());
        Files.writeString(STATE_FILE, buildStateJson(results, changes),
                StandardCharsets.UTF_8);
        writeToLog("State gespeichert: " + STATE_FILE);
    }

    private static Set<String> listSkills(Path directory) throws IOException {
        Set<String> skills = new TreeSet<>();
        try (Stream<Path> paths = Files.list(directory)) {
            paths.filter(Files::isDirectory)
                    .map(path -> path.getFileName().toString())
                    .filter(name -> !name.startsWith("."))
                    .forEach(skills::add);
        }
        return skills;
    }

    private static double fileMtime(Path path) {
        try (Stream<Path> paths = Files.walk(path)) {
            return paths.filter(Files::isRegularFile)
                    .filter(file -> !file.toString().contains(".git"))
                    .mapToDouble(file -> {
                        try {
                            return Files.getLastModifiedTime(file).toMillis() / 1000.0;
                        } catch (IOException e) {
                            throw new RuntimeException(e);
                        }
                    })
                    .max()
                    .orElse(0.0);
        } catch (Exception e) {
            return 0.0;
        }
    }

    private static void writeToLog(String message) throws IOException {
        writeToLog(message, "INFO");
    }

    private static void writeToLog(String message, String level) throws IOException {
        String entry = "[" + LocalDateTime.now().format(LOG_TIME) + "] [" + level + "] " + message;
        System.out.println(entry);
        Files.writeString(LOG_FILE, entry + System.lineSeparator(), StandardCharsets.UTF_8,
                StandardOpenOption.CREATE, StandardOpenOption.APPEND);
    }

    private static boolean invokePython(String action, String value) throws Exception {
        String encoded = java.util.Base64.getEncoder()
                .encodeToString(value.getBytes(StandardCharsets.UTF_8));
        Process process = new ProcessBuilder(
                "python3", "-c", PYTHON_BRIDGE, action, encoded)
                .redirectErrorStream(true)
                .start();

        String result = null;
        List<String> bridgeLogs = new ArrayList<>();
        StringBuilder output = new StringBuilder();

        try (BufferedReader reader = new BufferedReader(
                new InputStreamReader(process.getInputStream(), StandardCharsets.UTF_8))) {
            String line;
            while ((line = reader.readLine()) != null) {
                output.append(line).append(System.lineSeparator());
                if (line.startsWith("__RESULT__")) {
                    result = line.substring("__RESULT__".length());
                } else if (line.startsWith("__LOG__")) {
                    bridgeLogs.add(line.substring("__LOG__".length()));
                }
            }
        }

        int exitCode = process.waitFor();
        for (String line : bridgeLogs) {
            int separator = line.lastIndexOf('\t');
            if (separator >= 0) {
                writeToLog(line.substring(0, separator), line.substring(separator + 1));
            } else {
                writeToLog(line);
            }
        }

        if (exitCode != 0) {
            throw new IOException("Python bridge failed: " + output.toString().trim());
        }
        if (result == null) {
            throw new IOException("Python bridge returned no result: " + output.toString().trim());
        }
        return result.equals("1");
    }

    private static void runGit(Path directory, String... arguments) {
        List<String> command = new ArrayList<>();
        command.add("git");
        command.addAll(List.of(arguments));
        try {
            new ProcessBuilder(command)
                    .directory(directory.toFile())
                    .redirectError(ProcessBuilder.Redirect.DISCARD)
                    .start()
                    .waitFor();
        } catch (Exception ignored) {
            // Die Shell-Aufrufe des Originals ignorieren den Exit-Code.
        }
    }

    private static String buildStateJson(Results results, Changes changes) {
        StringBuilder json = new StringBuilder();
        json.append("{\n");
        json.append("  \"last_run\": ").append(jsonString(isoNow())).append(",\n");
        json.append("  \"results\": {\n");
        json.append("    \"synced_to_git\": ").append(jsonArray(results.syncedToGit)).append(",\n");
        json.append("    \"synced_to_clawhub\": ").append(jsonArray(results.syncedToClawhub)).append(",\n");
        json.append("    \"up_to_date\": ").append(jsonArray(results.upToDate)).append(",\n");
        json.append("    \"errors\": ").append(jsonArray(results.errors)).append("\n");
        json.append("  },\n");
        json.append("  \"changes_detected\": {\n");
        json.append("    \"new_in_clawhub\": ").append(changes.newInClawhub.size()).append(",\n");
        json.append("    \"new_in_git\": ").append(changes.newInGit.size()).append(",\n");
        json.append("    \"clawhub_newer\": ").append(changes.clawhubNewer.size()).append(",\n");
        json.append("    \"git_newer\": ").append(changes.gitNewer.size()).append(",\n");
        json.append("    \"synced\": ").append(changes.synced.size()).append("\n");
        json.append("  }\n");
        json.append("}\n");
        return json.toString();
    }

    private static String jsonArray(List<String> values) {
        StringBuilder json = new StringBuilder("[");
        for (int i = 0; i < values.size(); i++) {
            if (i > 0) {
                json.append(", ");
            }
            json.append(jsonString(values.get(i)));
        }
        return json.append("]").toString();
    }

    private static String jsonString(String value) {
        StringBuilder result = new StringBuilder("\"");
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
                case '"':
                    result.append("\\\"");
                    break;
                case '\\':
                    result.append("\\\\");
                    break;
                case '\b':
                    result.append("\\b");
                    break;
                case '\f':
                    result.append("\\f");
                    break;
                case '\n':
                    result.append("\\n");
                    break;
                case '\r':
                    result.append("\\r");
                    break;
                case '\t':
                    result.append("\\t");
                    break;
                default:
                    if (c < 0x20) {
                        result.append(String.format(Locale.ROOT, "\\u%04x", (int) c));
                    } else {
                        result.append(c);
                    }
            }
        }
        return result.append('"').toString();
    }

    private static String isoNow() {
        LocalDateTime now = LocalDateTime.now();
        String base = now.format(ISO_SECONDS);
        int micros = now.getNano() / 1000;
        if (micros == 0) {
            return base;
        }
        String fraction = String.format(Locale.ROOT, "%06d", micros);
        int end = fraction.length();
        while (end > 0 && fraction.charAt(end - 1) == '0') {
            end--;
        }
        return base + "." + fraction.substring(0, end);
    }

    private static String pythonString(String value) {
        return "'" + value.replace("\\", "\\\\").replace("'", "\\'") + "'";
    }
}
