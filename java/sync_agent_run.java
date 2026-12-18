// abstraction-provenance: {"artifact_sha256": "81fd98c29cc703eaed277a1a39af542e6486e74d9ec41d0c2fbae164b3bd8e29", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "java"}
// sync_agent_run.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import java.util.concurrent.TimeUnit;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * ClawHub ↔ Git Sync Agent - Produktionslauf
 */
public class SyncAgentRun {

    static final Path CLAWHUB_DIR = Paths.get("/home/openclaw/.openclaw/workspace/skills");
    static final Path GIT_DIR = Paths.get("/home/openclaw/.openclaw/workspace/git/skills");
    static final Path STATE_FILE = Paths.get("/home/openclaw/.openclaw/workspace/db/sync_state.json");

    // Ersatz fuer die importierten Funktionen aus sync_clawhub_git

    static void log(String msg) {
        System.out.println(msg);
    }

    static void log(String msg, String level) {
        System.out.println("[" + level + "] " + msg);
    }

    static boolean validateSkill(Path skillPath) {
        if (!Files.isDirectory(skillPath)) {
            return false;
        }
        try (Stream<Path> stream = Files.list(skillPath)) {
            return stream.anyMatch(Files::isRegularFile);
        } catch (IOException e) {
            return false;
        }
    }

    static boolean syncToGit(String skill, boolean dryRun) {
        return copyDir(CLAWHUB_DIR.resolve(skill), GIT_DIR.resolve(skill), dryRun);
    }

    static boolean syncToClawhub(String skill, boolean dryRun) {
        return copyDir(GIT_DIR.resolve(skill), CLAWHUB_DIR.resolve(skill), dryRun);
    }

    static boolean copyDir(Path src, Path dst, boolean dryRun) {
        if (dryRun) {
            return true;
        }
        try {
            if (!Files.exists(src)) {
                return false;
            }
            Files.createDirectories(dst);
            List<Path> paths;
            try (Stream<Path> stream = Files.walk(src)) {
                paths = stream.collect(Collectors.toList());
            }
            for (Path p : paths) {
                Path rel = src.relativize(p);
                Path target = dst.resolve(rel);
                if (Files.isDirectory(p)) {
                    Files.createDirectories(target);
                } else {
                    Path parent = target.getParent();
                    if (parent != null) {
                        Files.createDirectories(parent);
                    }
                    Files.copy(p, target, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.COPY_ATTRIBUTES);
                }
            }
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    static long fileMtime(Path path) {
        try (Stream<Path> stream = Files.walk(path)) {
            List<Path> files = stream
                    .filter(Files::isRegularFile)
                    .filter(p -> !p.toString().contains(".git"))
                    .collect(Collectors.toList());
            long max = 0;
            for (Path p : files) {
                long t = Files.getLastModifiedTime(p).to(TimeUnit.SECONDS);
                if (t > max) {
                    max = t;
                }
            }
            return max;
        } catch (Exception e) {
            return 0;
        }
    }

    static Set<String> listDirs(Path dir) {
        Set<String> result = new TreeSet<>();
        try (DirectoryStream<Path> ds = Files.newDirectoryStream(dir)) {
            for (Path p : ds) {
                String name = p.getFileName().toString();
                if (Files.isDirectory(p) && !name.startsWith(".")) {
                    result.add(name);
                }
            }
        } catch (IOException e) {
            // ignorieren
        }
        return result;
    }

    static void runGit(Path dir, String... args) {
        try {
            List<String> cmd = new ArrayList<>();
            cmd.add("git");
            cmd.addAll(Arrays.asList(args));
            ProcessBuilder pb = new ProcessBuilder(cmd);
            pb.directory(dir.toFile());
            pb.redirectErrorStream(true);
            pb.redirectOutput(ProcessBuilder.Redirect.DISCARD);
            Process p = pb.start();
            p.waitFor();
        } catch (Exception e) {
            // ignorieren
        }
    }

    static String escapeJson(String s) {
        StringBuilder sb = new StringBuilder();
        for (char c : s.toCharArray()) {
            switch (c) {
                case '"':
                    sb.append("\\\"");
                    break;
                case '\\':
                    sb.append("\\\\");
                    break;
                case '\n':
                    sb.append("\\n");
                    break;
                case '\r':
                    sb.append("\\r");
                    break;
                case '\t':
                    sb.append("\\t");
                    break;
                default:
                    sb.append(c);
            }
        }
        return sb.toString();
    }

    public static void main(String[] args) {
        log("=".repeat(70));
        log("CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF");
        log("Zeitstempel: " + LocalDateTime.now().toString());
        log("=".repeat(70));

        Set<String> clawhubSkills = listDirs(CLAWHUB_DIR);
        Set<String> gitSkills = listDirs(GIT_DIR);

        Map<String, List<String>> results = new LinkedHashMap<>();
        results.put("synced_to_git", new ArrayList<>());
        results.put("synced_to_clawhub", new ArrayList<>());
        results.put("up_to_date", new ArrayList<>());
        results.put("errors", new ArrayList<>());

        // 1. NEU in ClawHub → zu Git syncen
        log("\n[PHASE 1] ClawHub → Git Synchronisation");
        log("-".repeat(40));

        List<String> newInClawhub = new ArrayList<>(clawhubSkills);
        newInClawhub.removeAll(gitSkills);
        Collections.sort(newInClawhub);

        for (String skill : newInClawhub) {
            try {
                if (validateSkill(CLAWHUB_DIR.resolve(skill))) {
                    log("→ Synchronisiere " + skill + " zu Git...");
                    if (syncToGit(skill, false)) {
                        // Git init
                        Path gitPath = GIT_DIR.resolve(skill);
                        runGit(gitPath, "init", "-q");
                        runGit(gitPath, "add", ".", "-f");
                        runGit(gitPath, "commit", "-m", "Initial: " + skill, "-q");
                        results.get("synced_to_git").add(skill);
                        log("  ✓ " + skill + " synchronisiert & Git initialisiert");
                    } else {
                        results.get("errors").add(skill + " (sync failed)");
                    }
                } else {
                    results.get("errors").add(skill + " (invalid)");
                }
            } catch (Exception e) {
                log("  ✗ ERROR: " + skill + " - " + e.getMessage(), "ERROR");
                results.get("errors").add(skill + " (exception)");
            }
        }

        // 2. In beiden - prüfe Änderungen
        log("\n[PHASE 2] Prüfe existierende Skills auf Änderungen");
        log("-".repeat(40));

        List<String> inBoth = new ArrayList<>(clawhubSkills);
        inBoth.retainAll(gitSkills);
        Collections.sort(inBoth);

        for (String skill : inBoth) {
            try {
                long cMtime = fileMtime(CLAWHUB_DIR.resolve(skill));
                long gMtime = fileMtime(GIT_DIR.resolve(skill));
                long diff = cMtime - gMtime;

                if (Math.abs(diff) > 60) {
                    if (diff > 0) {
                        log("→ " + skill + ": ClawHub neuer (+" + diff + "s) → sync zu Git");
                        if (syncToGit(skill, false)) {
                            Path gitPath = GIT_DIR.resolve(skill);
                            runGit(gitPath, "add", ".", "-f");
                            String dt = LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm"));
                            runGit(gitPath, "commit", "-m", "Sync from ClawHub: " + dt, "-q");
                            results.get("synced_to_git").add(skill);
                        } else {
                            results.get("errors").add(skill + " (update failed)");
                        }
                    } else {
                        log("→ " + skill + ": Git neuer (+" + Math.abs(diff) + "s) → sync zu ClawHub");
                        if (syncToClawhub(skill, false)) {
                            results.get("synced_to_clawhub").add(skill);
                        } else {
                            results.get("errors").add(skill + " (update failed)");
                        }
                    }
                } else {
                    results.get("up_to_date").add(skill);
                }
            } catch (Exception e) {
                log("  ✗ ERROR: " + skill + " - " + e.getMessage(), "ERROR");
                results.get("errors").add(skill + " (exception)");
            }
        }

        // ZUSAMMENFASSUNG
        log("\n" + "=".repeat(70));
        log("SYNCHRONISATION ABGESCHLOSSEN");
        log("=".repeat(70));
        log("Zu Git synchronisiert:     " + results.get("synced_to_git").size());
        if (!results.get("synced_to_git").isEmpty()) {
            log("  " + String.join(", ", results.get("synced_to_git")));
        }
        log("Zu ClawHub synchronisiert: " + results.get("synced_to_clawhub").size());
        if (!results.get("synced_to_clawhub").isEmpty()) {
            log("  " + String.join(", ", results.get("synced_to_clawhub")));
        }
        log("Bereits aktuell:           " + results.get("up_to_date").size());
        log("Fehler:                    " + results.get("errors").size());
        if (!results.get("errors").isEmpty()) {
            log("  " + String.join(", ", results.get("errors")));
        }
        log("=".repeat(70));

        // Speichere State
        try {
            Path parent = STATE_FILE.getParent();
            if (parent != null) {
                Files.createDirectories(parent);
            }
            StringBuilder sb = new StringBuilder();
            sb.append("{\n");
            sb.append("  \"last_run\": \"").append(LocalDateTime.now().toString()).append("\",\n");
            sb.append("  \"results\": {\n");
            String[] keys = {"synced_to_git", "synced_to_clawhub", "up_to_date", "errors"};
            for (int i = 0; i < keys.length; i++) {
                sb.append("    \"").append(keys[i]).append("\": [");
                List<String> list = results.get(keys[i]);
                for (int j = 0; j < list.size(); j++) {
                    if (j > 0) {
                        sb.append(", ");
                    }
                    sb.append("\"").append(escapeJson(list.get(j))).append("\"");
                }
                sb.append("]");
                if (i < keys.length - 1) {
                    sb.append(",");
                }
                sb.append("\n");
            }
            sb.append("  }\n");
            sb.append("}\n");
            Files.write(STATE_FILE, sb.toString().getBytes(StandardCharsets.UTF_8));
            log("State gespeichert: " + STATE_FILE);
        } catch (IOException e) {
            log("  ✗ ERROR: State speichern - " + e.getMessage(), "ERROR");
        }
    }
}
