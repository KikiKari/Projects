// abstraction-provenance: {"artifact_sha256": "1acb4562aee32863579164815434f701775beb2352b3a410a9682c1e5e8a9904", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "java"}
// sync_bulk.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;

/**
 * Bulk Sync - Synchronisiert alle Skills
 */

public class SyncBulk {
    private static final Path CLAWHUB_DIR = Paths.get("/home/openclaw/.openclaw/workspace/skills");
    private static final Path GIT_DIR = Paths.get("/home/openclaw/.openclaw/workspace/git/skills");
    
    // Angenommen, diese Klassen/Methoden existieren bereits
    // In der Praxis müssten sie implementiert werden
    private static final SyncClawhubGit syncHelper = new SyncClawhubGit();
    
    public static void syncAllSkills(boolean dryRun) {
        /** Synchronisiert alle Skills */
        Set<String> allSkills = new HashSet<>();
        
        try {
            if (Files.exists(CLAWHUB_DIR)) {
                try (Stream<Path> stream = Files.list(CLAWHUB_DIR)) {
                    allSkills.addAll(stream
                        .filter(Files::isDirectory)
                        .filter(path -> !path.getFileName().toString().startsWith("."))
                        .map(path -> path.getFileName().toString())
                        .collect(Collectors.toList()));
                }
            }
            
            if (Files.exists(GIT_DIR)) {
                try (Stream<Path> stream = Files.list(GIT_DIR)) {
                    allSkills.addAll(stream
                        .filter(Files::isDirectory)
                        .filter(path -> !path.getFileName().toString().startsWith("."))
                        .map(path -> path.getFileName().toString())
                        .collect(Collectors.toList()));
                }
            }
        } catch (IOException e) {
            System.err.println("Fehler beim Lesen der Verzeichnisse: " + e.getMessage());
            return;
        }
        
        syncHelper.log("Bulk Sync: " + allSkills.size() + " Skills gefunden");
        
        Map<String, List<String>> results = new HashMap<>();
        results.put("synced", new ArrayList<>());
        results.put("skipped", new ArrayList<>());
        results.put("failed", new ArrayList<>());
        
        for (String skill : new TreeSet<>(allSkills)) {
            Path clawhubPath = CLAWHUB_DIR.resolve(skill);
            Path gitPath = GIT_DIR.resolve(skill);
            
            try {
                boolean clawhubExists = Files.exists(clawhubPath);
                boolean gitExists = Files.exists(gitPath);
                
                // Nur in ClawHub → zu Git
                if (clawhubExists && !gitExists) {
                    if (syncHelper.validateSkill(clawhubPath)) {
                        syncHelper.log("Syncing " + skill + " to Git...");
                        if (syncHelper.syncToGit(skill, dryRun)) {
                            results.get("synced").add(skill + " → Git");
                        } else {
                            results.get("failed").add(skill);
                        }
                    } else {
                        results.get("skipped").add(skill + " (validation failed)");
                    }
                }
                // Nur in Git → zu ClawHub
                else if (gitExists && !clawhubExists) {
                    if (syncHelper.validateSkill(gitPath)) {
                        syncHelper.log("Syncing " + skill + " to ClawHub...");
                        if (syncHelper.syncToClawhub(skill, dryRun)) {
                            results.get("synced").add(skill + " → ClawHub");
                        } else {
                            results.get("failed").add(skill);
                        }
                    } else {
                        results.get("skipped").add(skill + " (validation failed)");
                    }
                }
                // In beiden - prüfe ob Update nötig
                else if (clawhubExists && gitExists) {
                    long clawhubMtime = getMaxModifiedTime(clawhubPath, true);
                    long gitMtime = getMaxModifiedTime(gitPath, false);
                    
                    if (Math.abs(clawhubMtime - gitMtime) > 60) {
                        if (clawhubMtime > gitMtime) {
                            syncHelper.log("Updating " + skill + " in Git...");
                            if (syncHelper.syncToGit(skill, dryRun)) {
                                results.get("synced").add(skill + " → Git (update)");
                            } else {
                                results.get("failed").add(skill);
                            }
                        } else {
                            syncHelper.log("Updating " + skill + " in ClawHub...");
                            if (syncHelper.syncToClawhub(skill, dryRun)) {
                                results.get("synced").add(skill + " → ClawHub (update)");
                            } else {
                                results.get("failed").add(skill);
                            }
                        }
                    } else {
                        results.get("skipped").add(skill + " (already synced)");
                    }
                }
            } catch (Exception e) {
                syncHelper.log("Error processing " + skill + ": " + e.getMessage(), "ERROR");
                results.get("failed").add(skill);
            }
        }
        
        // Zusammenfassung
        System.out.println("\n" + "=".repeat(60));
        System.out.println("Bulk Sync " + (dryRun ? "DRY-RUN" : "EXECUTED") + " - Zusammenfassung");
        System.out.println("=".repeat(60));
        System.out.println("✅ Synchronisiert: " + results.get("synced").size());
        for (String item : results.get("synced")) {
            System.out.println("   - " + item);
        }
        System.out.println("\n⏭️  Übersprungen: " + results.get("skipped").size());
        if (results.get("skipped").size() <= 10) {
            for (String item : results.get("skipped")) {
                System.out.println("   - " + item);
            }
        } else {
            System.out.println("   - " + results.get("skipped").size() + " Skills (bereits synchron oder Validierung fehlgeschlagen)");
        }
        System.out.println("\n❌ Fehlgeschlagen: " + results.get("failed").size());
        for (String item : results.get("failed")) {
            System.out.println("   - " + item);
        }
        System.out.println("=".repeat(60));
    }
    
    private static long getMaxModifiedTime(Path directory, boolean includeGit) throws IOException {
        try (Stream<Path> stream = Files.walk(directory)) {
            return stream
                .filter(Files::isFile)
                .filter(path -> includeGit || !path.toString().contains(".git"))
                .mapToLong(path -> {
                    try {
                        return Files.getLastModifiedTime(path).toMillis() / 1000;
                    } catch (IOException e) {
                        return 0;
                    }
                })
                .max()
                .orElse(0);
        }
    }
    
    public static void main(String[] args) {
        /** Hauptfunktion */
        boolean dryRun = Arrays.asList(args).contains("--dry-run");
        boolean execute = Arrays.asList(args).contains("--execute");
        
        if (!dryRun && !execute) {
            System.out.println("Bitte --dry-run oder --execute angeben");
            System.exit(1);
        }
        
        syncAllSkills(dryRun);
    }
}

// Hilfsklasse zur Simulation der externen Funktionen
class SyncClawhubGit {
    public void log(String message) {
        log(message, "INFO");
    }
    
    public void log(String message, String level) {
        System.out.println("[" + level + "] " + message);
    }
    
    public boolean validateSkill(Path path) {
        // Implementierung hier
        return true;
    }
    
    public boolean syncToGit(String skill, boolean dryRun) {
        // Implementierung hier
        return true;
    }
    
    public boolean syncToClawhub(String skill, boolean dryRun) {
        // Implementierung hier
        return true;
    }
}
