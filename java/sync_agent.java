// abstraction-provenance: {"artifact_sha256": "ed606897da4653ed12260517367ccc94d723977896236993b2969f76a3c11bfd", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "java"}
// sync_agent.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * Permanenter ClawHub ↔ Git Sync Agent
 * Multi-Node fähig, stündliche Ausführung
 */
public class SyncAgent {

    private static final Path CLAWHUB_DIR = Paths.get("/home/openclaw/.openclaw/workspace/skills");
    private static final Path GIT_DIR = Paths.get("/home/openclaw/.openclaw/workspace/git/skills");
    private static final Path STATE_FILE = Paths.get("/home/openclaw/.openclaw/workspace/db/sync_state.json");
    private static final Path BACKUP_ROOT = Paths.get("/home/openclaw/.openclaw/workspace/backups/sync_agent");

    public static void main(String[] args) {
        boolean dryRun = Arrays.asList(args).contains("--dry-run");
        log("=== ClawHub ↔ Git Sync Agent gestartet ===");

        Map<String, Object> state = loadState();
        Set<String> allSkills = getAllSkills();
        log("Gefundene Skills: " + allSkills.size());

        Map<String, List<String>> results = new HashMap<>();
        results.put("synced_to_git", new ArrayList<>());
        results.put("synced_to_clawhub", new ArrayList<>());
        results.put("updated_git", new ArrayList<>());
        results.put("updated_clawhub", new ArrayList<>());
        results.put("no_change", new ArrayList<>());
        results.put("errors", new ArrayList<>());

        for (String skill : new TreeSet<>(allSkills)) {
            try {
                String result = syncSkillBidirectional(skill, dryRun);
                results.get(result).add(skill);
            } catch (Exception e) {
                log("ERROR syncing " + skill + ": " + e.getMessage(), "ERROR");
                results.get("errors").add(skill);
            }
        }

        // Zusammenfassung
        log("\n=== SYNC ZUSAMMENFASSUNG ===");
        log("Neu in Git: " + results.get("synced_to_git").size() + " - " + results.get("synced_to_git"));
        log("Neu in ClawHub: " + results.get("synced_to_clawhub").size() + " - " + results.get("synced_to_clawhub"));
        log("Git aktualisiert: " + results.get("updated_git").size() + " - " + results.get("updated_git"));
        log("ClawHub aktualisiert: " + results.get("updated_clawhub").size() + " - " + results.get("updated_clawhub"));
        log("Keine Änderung: " + results.get("no_change").size());
        log("Fehler: " + results.get("errors").size() + " - " + results.get("errors"));

        // Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
        if (!dryRun) {
            if (!state.containsKey("sync_history")) {
                state.put("sync_history", new ArrayList<>());
            }
            @SuppressWarnings("unchecked")
            List<Map<String, Object>> history = (List<Map<String, Object>>) state.get("sync_history");
            Map<String, Object> entry = new HashMap<>();
            entry.put("timestamp", LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME));
            entry.put("results", results);
            history.add(entry);
            // Nur letzte 100 Einträge behalten
            while (history.size() > 100) {
                history.remove(0);
            }
            saveState(state);
        }

        log("=== Sync Agent beendet ===\n");
    }

    /** Lädt den Sync-State */
    private static Map<String, Object> loadState() {
        if (Files.exists(STATE_FILE)) {
            try {
                String content = Files.readString(STATE_FILE);
                return parseJson(content);
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
        Map<String, Object> state = new HashMap<>();
        state.put("sync_history", new ArrayList<>());
        state.put("pending", new ArrayList<>());
        return state;
    }

    /** Speichert den Sync-State */
    private static void saveState(Map<String, Object> state) {
        try {
            Files.createDirectories(STATE_FILE.getParent());
            String json = toJson(state);
            Files.writeString(STATE_FILE, json);
        } catch (IOException e) {
            e.printStackTrace();
        }
    }

    /** Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen. */
    private static Set<String> getAllSkills() {
        Set<String> clawhubSkills = listValidSkills(CLAWHUB_DIR);
        Set<String> gitSkills = listValidSkills(GIT_DIR);
        Set<String> allSkills = new HashSet<>(clawhubSkills);
        allSkills.addAll(gitSkills);
        return allSkills;
    }

    private static Set<String> listValidSkills(Path dir) {
        Set<String> skills = new HashSet<>();
        if (Files.exists(dir)) {
            try (Stream<Path> stream = Files.list(dir)) {
                skills = stream.filter(Files::isDirectory)
                        .filter(d -> !d.getFileName().toString().startsWith(".") && 
                                     !d.getFileName().toString().startsWith("_"))
                        .filter(d -> Files.exists(d.resolve("SKILL.md")))
                        .map(Path::getFileName)
                        .map(Path::toString)
                        .collect(Collectors.toSet());
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
        return skills;
    }

    /** Initialisiert Git-Repo wenn nötig */
    private static void initGitRepo(Path skillPath, String skillName) throws IOException, InterruptedException {
        Path gitDir = skillPath.resolve(".git");
        if (!Files.exists(gitDir)) {
            ProcessBuilder pb = new ProcessBuilder("git", "init");
            pb.directory(skillPath.toFile());
            pb.start().waitFor();

            pb = new ProcessBuilder("git", "add", ".");
            pb.directory(skillPath.toFile());
            pb.start().waitFor();

            pb = new ProcessBuilder("git", "commit", "-m", "Initial commit: " + skillName + " skill");
            pb.directory(skillPath.toFile());
            pb.start().waitFor();

            log("Git initialized for " + skillName);
        }
    }

    /** Creates a timestamped tar.gz backup of a skill directory. */
    private static void backupSkillDir(Path skillPath, String skillName) throws IOException {
        if (!Files.exists(skillPath)) {
            return;
        }
        String timestamp = LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"));
        Path backupDir = BACKUP_ROOT.resolve(timestamp);
        Files.createDirectories(backupDir);
        String archiveName = skillName + "_" + timestamp + ".tar.gz";
        Path archivePath = backupDir.resolve(archiveName);

        ProcessBuilder pb = new ProcessBuilder("tar", "-czf", archivePath.toString(), "-C", skillPath.toString(), ".");
        pb.start();
        log("Backup created for " + skillName + " at " + archivePath);
    }

    /** Bidirektionale Synchronisation eines Skills */
    private static String syncSkillBidirectional(String skillName, boolean dryRun) throws IOException, InterruptedException {
        Path clawhubPath = CLAWHUB_DIR.resolve(skillName);
        Path gitPath = GIT_DIR.resolve(skillName);

        // Fall 1: Nur in ClawHub → zu Git
        if (Files.exists(clawhubPath) && !Files.exists(gitPath)) {
            log("NEW in ClawHub: " + skillName + " → syncing to Git");
            if (!dryRun) {
                backupSkillDir(clawhubPath, skillName + "_clawhub");
            }
            if (syncToGit(skillName, dryRun)) {
                if (!dryRun) {
                    initGitRepo(gitPath, skillName);
                }
                return "synced_to_git";
            }
        }
        // Fall 2: Nur in Git → zu ClawHub
        else if (Files.exists(gitPath) && !Files.exists(clawhubPath)) {
            log("NEW in Git: " + skillName + " → syncing to ClawHub");
            if (!dryRun) {
                backupSkillDir(gitPath, skillName + "_git");
            }
            if (syncToClawhub(skillName, dryRun)) {
                return "synced_to_clawhub";
            }
        }
        // Fall 3: In beiden vorhanden → Vergleiche Timestamps
        else if (Files.exists(clawhubPath) && Files.exists(gitPath)) {
            // --- MODIFIZIERTE LOGIK: Robusterer Datei-Hash-Vergleich ---

            // Stelle sicher, dass beide als gültige Skills validiert werden
            if (!validateSkill(clawhubPath)) {
                log("Validation failed for ClawHub skill: " + skillName, "ERROR");
                return "error";
            }
            if (!validateSkill(gitPath)) {
                log("Validation failed for Git skill: " + skillName, "ERROR");
                return "error";
            }

            // Berechne Hashes für clawhub und git
            Map<String, String> clawhubHashes = getHashes(clawhubPath);
            Map<String, String> gitHashes = getHashes(gitPath);

            if (!clawhubHashes.equals(gitHashes)) {
                log("Content difference detected for: " + skillName);

                // Einfache (aber oft ausreichende) Logik: Wenn clawhub neuer ist, lade hoch.
                // Eine detailliertere Strategie (z.B. welche Version von Git übernehmen)
                // könnte hier implementiert werden, falls nötig.
                // Für jetzt: Wenn sie sich unterscheiden, priorisieren wir ClawHub > Git
                // und aktualisieren Git.

                long clawhubTime = Files.getLastModifiedTime(clawhubPath).toMillis();
                long gitTime = Files.getLastModifiedTime(gitPath).toMillis();
                String direction = clawhubTime >= gitTime ? "to-git" : "to-clawhub";
                log("UPDATE: " + skillName + " → syncing " + direction);
                if (!dryRun) {
                    backupSkillDir(clawhubPath, skillName + "_clawhub");
                    backupSkillDir(gitPath, skillName + "_git");
                }
                boolean success = direction.equals("to-git") ? 
                    syncToGit(skillName, dryRun) : syncToClawhub(skillName, dryRun);
                if (success) {
                    if (!dryRun && direction.equals("to-git")) {
                        ProcessBuilder pb = new ProcessBuilder("git", "add", ".");
                        pb.directory(gitPath.toFile());
                        pb.start().waitFor();

                        String commitMsg = "Sync from ClawHub content diff: " + 
                            LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm"));
                        pb = new ProcessBuilder("git", "commit", "-m", commitMsg);
                        pb.directory(gitPath.toFile());
                        pb.start().waitFor();
                    }
                    return direction.equals("to-git") ? "updated_git" : "updated_clawhub";
                } else {
                    log("Failed to sync " + skillName + " to Git after content diff", "ERROR");
                    return "error";
                }
            } else {
                log("Content is identical for: " + skillName);
                return "no_change";
            }
        }

        return "no_change";
    }

    /** Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner. */
    private static Map<String, String> getHashes(Path skillDir) throws IOException {
        Map<String, String> hashes = new HashMap<>();
        try (Stream<Path> walk = Files.walk(skillDir)) {
            for (Path path : walk.collect(Collectors.toList())) {
                if (Files.isRegularFile(path)) {
                    // Ignoriere .git Verzeichnisse
                    if (path.toString().contains(".git")) {
                        continue;
                    }
                    String relativePath = skillDir.relativize(path).toString();
                    hashes.put(relativePath, getFileHash(path));
                }
            }
        }
        return hashes;
    }

    private static String getFileHash(Path filePath) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] bytes = Files.readAllBytes(filePath);
            byte[] hash = digest.digest(bytes);
            StringBuilder sb = new StringBuilder();
            for (byte b : hash) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (NoSuchAlgorithmException | IOException e) {
            throw new RuntimeException(e);
        }
    }

    // Dummy method - replace with actual implementation
    private static boolean syncToGit(String skillName, boolean dryRun) {
        // Implementation goes here
        return true;
    }

    // Dummy method - replace with actual implementation
    private static boolean syncToClawhub(String skillName, boolean dryRun) {
        // Implementation goes here
        return true;
    }

    // Dummy method - replace with actual implementation
    private static boolean validateSkill(Path skillPath) {
        // Implementation goes here
        return true;
    }

    private static void log(String message) {
        System.out.println(LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) + " [INFO] " + message);
    }

    private static void log(String message, String level) {
        System.out.println(LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME) + " [" + level + "] " + message);
    }

    // Simple JSON parsing methods - consider using a proper library like Jackson or Gson
    private static Map<String, Object> parseJson(String json) {
        // Placeholder for JSON parsing logic
        return new HashMap<>();
    }

    private static String toJson(Map<String, Object> map) {
        // Placeholder for JSON serialization logic
        return map.toString();
    }
}
