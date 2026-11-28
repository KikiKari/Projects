// abstraction-provenance: {"artifact_sha256": "fa4f3b17b5b3a414c21206b9f66014c2947c359d230af253f7e94b30208f952e", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "java"}
// sync_agent.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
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
    
    // Reserved skill names would need to be defined here
    private static final Set<String> RESERVED_SKILL_NAMES = new HashSet<>(Arrays.asList(
        // Add reserved names here as needed
    ));

    public static void main(String[] args) {
        new SyncAgent().run();
    }

    public void run() {
        log("=== ClawHub ↔ Git Sync Agent gestartet ===");
        
        // Load previous state
        Map<String, Object> state = loadState();
        Set<String> allSkills = getAllSkills();
        log("Gefundene Skills: " + allSkills.size());
        
        // Dry-Run Phase: only report changes, no actual modifications
        log("--- Dry-Run Phase Start ---");
        for (String skill : new TreeSet<>(allSkills)) {
            // Perform dry-run sync in both directions to capture potential changes
            syncToGit(skill, true);
            syncToClawhub(skill, true);
        }
        log("--- Dry-Run Phase End ---");
        
        Map<String, List<String>> results = new HashMap<>();
        results.put("synced_to_git", new ArrayList<>());
        results.put("synced_to_clawhub", new ArrayList<>());
        results.put("updated_git", new ArrayList<>());
        results.put("updated_clawhub", new ArrayList<>());
        results.put("no_change", new ArrayList<>());
        results.put("errors", new ArrayList<>());
        
        // Actual Sync Phase
        for (String skill : new TreeSet<>(allSkills)) {
            try {
                String result = syncSkillBidirectional(skill);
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
        
        // State speichern
        List<Map<String, Object>> syncHistory = (List<Map<String, Object>>) state.computeIfAbsent("sync_history", k -> new ArrayList<>());
        Map<String, Object> entry = new HashMap<>();
        entry.put("timestamp", LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME));
        entry.put("results", results);
        syncHistory.add(entry);
        
        // Nur letzte 100 Einträge behalten
        if (syncHistory.size() > 100) {
            syncHistory.subList(0, syncHistory.size() - 100).clear();
        }
        
        saveState(state);
        log("=== Sync Agent beendet ===\n");
    }

    /**
     * Lädt den Sync-State
     */
    @SuppressWarnings("unchecked")
    private Map<String, Object> loadState() {
        if (Files.exists(STATE_FILE)) {
            try {
                String content = Files.readString(STATE_FILE);
                return new ObjectMapper().readValue(content, Map.class);
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
        Map<String, Object> state = new HashMap<>();
        state.put("sync_history", new ArrayList<>());
        state.put("pending", new ArrayList<>());
        return state;
    }

    /**
     * Speichert den Sync-State
     */
    private void saveState(Map<String, Object> state) {
        try {
            // Ensure the parent directory exists
            if (!Files.exists(STATE_FILE.getParent())) {
                Files.createDirectories(STATE_FILE.getParent());
            }
            
            String json = new ObjectMapper().writerWithDefaultPrettyPrinter()
                    .writeValueAsString(state);
            Files.writeString(STATE_FILE, json);
        } catch (IOException e) {
            e.printStackTrace();
        }
    }

    /**
     * Findet alle Skills in beiden Verzeichnissen
     */
    private Set<String> getAllSkills() {
        Set<String> clawhubSkills = listValidSkills(CLAWHUB_DIR);
        Set<String> gitSkills = listValidSkills(GIT_DIR);
        
        Set<String> allSkills = new HashSet<>(clawhubSkills);
        allSkills.addAll(gitSkills);
        return allSkills;
    }

    private Set<String> listValidSkills(Path dir) {
        Set<String> skills = new HashSet<>();
        try (Stream<Path> paths = Files.list(dir)) {
            paths.filter(Files::isDirectory)
                 .filter(path -> !path.getFileName().toString().startsWith("."))
                 .filter(path -> !RESERVED_SKILL_NAMES.contains(path.getFileName().toString()))
                 .filter(path -> Files.exists(path.resolve("SKILL.md")))
                 .forEach(path -> skills.add(path.getFileName().toString()));
        } catch (IOException e) {
            e.printStackTrace();
        }
        return skills;
    }

    /**
     * Initialisiert Git-Repo wenn nötig
     */
    private void initGitRepo(Path skillPath, String skillName) {
        Path gitDir = skillPath.resolve(".git");
        if (!Files.exists(gitDir)) {
            try {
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
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
    }

    /**
     * Bidirektionale Synchronisation eines Skills
     */
    private String syncSkillBidirectional(String skillName) {
        Path clawhubPath = CLAWHUB_DIR.resolve(skillName);
        Path gitPath = GIT_DIR.resolve(skillName);
        
        // Fall 1: Nur in ClawHub → zu Git
        if (Files.exists(clawhubPath) && !Files.exists(gitPath)) {
            log("NEW in ClawHub: " + skillName + " → syncing to Git");
            if (syncToGit(skillName, false)) {
                initGitRepo(gitPath, skillName);
                return "synced_to_git";
            }
        }
        
        // Fall 2: Nur in Git → zu ClawHub
        else if (Files.exists(gitPath) && !Files.exists(clawhubPath)) {
            log("NEW in Git: " + skillName + " → syncing to ClawHub");
            if (syncToClawhub(skillName, false)) {
                return "synced_to_clawhub";
            }
        }
        
        // Fall 3: In beiden vorhanden
        else if (Files.exists(clawhubPath) && Files.exists(gitPath)) {
            if (!validateSkill(clawhubPath)) {
                log("Validation failed for ClawHub skill: " + skillName, "ERROR");
                return "error";
            }
            if (!validateSkill(gitPath)) {
                log("Validation failed for Git skill: " + skillName, "ERROR");
                return "error";
            }

            List<String> clawhubChanges = previewChanges(clawhubPath, gitPath);
            List<String> gitChanges = previewChanges(gitPath, clawhubPath);

            if (clawhubChanges.isEmpty() && gitChanges.isEmpty()) {
                log("Content is identical for: " + skillName);
                return "no_change";
            }

            if (!clawhubChanges.isEmpty() && gitChanges.isEmpty()) {
                log("Content difference detected for: " + skillName);
                log("UPDATE: " + skillName + " ClawHub content is newer or different → syncing to Git");
                if (syncToGit(skillName, false)) {
                    try {
                        ProcessBuilder pb = new ProcessBuilder("git", "add", ".");
                        pb.directory(gitPath.toFile());
                        pb.start().waitFor();
                        
                        pb = new ProcessBuilder("git", "commit", "-m", 
                                "Sync from ClawHub content diff: " + 
                                LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm")));
                        pb.directory(gitPath.toFile());
                        pb.start().waitFor();
                    } catch (Exception e) {
                        e.printStackTrace();
                    }
                    return "updated_git";
                }
                log("Failed to sync " + skillName + " to Git after content diff", "ERROR");
                return "error";
            }

            if (gitChanges.isEmpty() && !clawhubChanges.isEmpty()) {
                log("Content difference detected for: " + skillName);
                log("UPDATE: " + skillName + " Git content is newer or different → syncing to ClawHub");
                if (syncToClawhub(skillName, false)) {
                    return "updated_clawhub";
                }
                log("Failed to sync " + skillName + " to ClawHub after content diff", "ERROR");
                return "error";
            }

            log("Content difference detected for: " + skillName);
            if (newestMtime(clawhubPath) >= newestMtime(gitPath)) {
                log("UPDATE: " + skillName + " ClawHub content is newer or different → syncing to Git");
                if (syncToGit(skillName, false)) {
                    try {
                        ProcessBuilder pb = new ProcessBuilder("git", "add", ".");
                        pb.directory(gitPath.toFile());
                        pb.start().waitFor();
                        
                        pb = new ProcessBuilder("git", "commit", "-m", 
                                "Sync from ClawHub content diff: " + 
                                LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm")));
                        pb.directory(gitPath.toFile());
                        pb.start().waitFor();
                    } catch (Exception e) {
                        e.printStackTrace();
                    }
                    return "updated_git";
                }
            } else {
                log("UPDATE: " + skillName + " Git content is newer or different → syncing to ClawHub");
                if (syncToClawhub(skillName, false)) {
                    return "updated_clawhub";
                }
            }

            log("Failed to resolve content diff for " + skillName, "ERROR");
            return "error";
        }
        
        return "no_change";
    }

    // --- Hinzufügen dieser Hilfsfunktion ---
    /**
     * Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner.
     */
    private Map<String, String> getHashes(Path skillDir) {
        Map<String, String> hashes = new HashMap<>();
        for (Map.Entry<Path, Path> entry : iterSyncFiles(skillDir).entrySet()) {
            try {
                hashes.put(entry.getValue().toString(), getFileHash(entry.getKey()));
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
        return hashes;
    }

    private Map<Path, Path> iterSyncFiles(Path dir) {
        Map<Path, Path> files = new HashMap<>();
        try {
            Files.walk(dir)
                 .filter(Files::isRegularFile)
                 .filter(path -> !path.getFileName().toString().equals(".git"))
                 .forEach(path -> {
                     Path relativePath = dir.relativize(path);
                     files.put(path, relativePath);
                 });
        } catch (IOException e) {
            e.printStackTrace();
        }
        return files;
    }

    /**
     * Berechnet Sync-Änderungen in einer Richtung, ohne zu schreiben.
     */
    private List<String> previewChanges(Path sourceDir, Path targetDir) {
        List<String> changes = new ArrayList<>();
        Map<Path, Path> sourceFiles = iterSyncFiles(sourceDir);
        
        for (Map.Entry<Path, Path> entry : sourceFiles.entrySet()) {
            Path srcFile = entry.getKey();
            Path relPath = entry.getValue();
            Path tgtFile = targetDir.resolve(relPath);
            
            try {
                if (!Files.exists(tgtFile)) {
                    changes.add("ADD " + relPath);
                } else if (!getFileHash(srcFile).equals(getFileHash(tgtFile))) {
                    changes.add("UPDATE " + relPath);
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
        return changes;
    }

    /**
     * Ermittelt die neueste mtime über alle relevanten Dateien.
     */
    private long newestMtime(Path skillDir) {
        List<Long> mtimes = new ArrayList<>();
        Map<Path, Path> files = iterSyncFiles(skillDir);
        
        for (Path file : files.keySet()) {
            try {
                mtimes.add(Files.getLastModifiedTime(file).toMillis());
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
        
        return mtimes.isEmpty() ? 0L : Collections.max(mtimes);
    }

    // Placeholder methods - these would need to be implemented based on your actual logic
    private boolean syncToGit(String skillName, boolean dryRun) {
        // Implementation goes here
        return true;
    }
    
    private boolean syncToClawhub(String skillName, boolean dryRun) {
        // Implementation goes here
        return true;
    }
    
    private boolean validateSkill(Path path) {
        // Implementation goes here
        return true;
    }
    
    private String getFileHash(Path filePath) throws IOException, NoSuchAlgorithmException {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        byte[] data = Files.readAllBytes(filePath);
        byte[] hash = md.digest(data);
        StringBuilder sb = new StringBuilder();
        for (byte b : hash) {
            sb.append(String.format("%02x", b));
        }
        return sb.toString();
    }
    
    private void log(String message) {
        System.out.println(LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")) + " " + message);
    }
    
    private void log(String message, String level) {
        System.out.println(LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")) + " [" + level + "] " + message);
    }
    
    // Simple JSON mapper for basic functionality
    static class ObjectMapper {
        public <T> T readValue(String content, Class<T> clazz) throws IOException {
            // This is a simplified implementation
            // In real application you'd use a proper JSON library like Jackson or Gson
            throw new UnsupportedOperationException("JSON parsing not fully implemented");
        }
        
        public String writerWithDefaultPrettyPrinter() throws IOException {
            // This is a simplified implementation
            throw new UnsupportedOperationException("JSON writing not fully implemented");
        }
        
        public String writeValueAsString(Object value) throws IOException {
            // This is a simplified implementation
            return value.toString();
        }
    }
}
