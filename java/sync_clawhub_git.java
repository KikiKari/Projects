// abstraction-provenance: {"artifact_sha256": "75ce1e650866d71918d5b567a6fa025ae51642a47ee34ea827bc66854cc71e5f", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "java"}
// sync_clawhub_git.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.FileAlreadyExistsException;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.nio.file.StandardOpenOption;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * Bidirektionale ClawHub <-> Git Synchronisation
 */
public class SyncClawhubGit {

    // Konfiguration
    static final Path CLAWHUB_DIR = Paths.get("/home/openclaw/.openclaw/workspace/skills");
    static final Path GIT_DIR = Paths.get("/home/openclaw/.openclaw/workspace/git/skills");
    static final Path BACKUP_DIR = Paths.get("/home/openclaw/.openclaw/workspace/backups/sync");
    static final Path LOG_FILE = Paths.get("/home/openclaw/.openclaw/workspace/logs/sync-agent.log");

    static final DateTimeFormatter LOG_TIMESTAMP = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    static final DateTimeFormatter BACKUP_TIMESTAMP = DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss");

    // Erstelle Verzeichnisse
    static {
        try {
            Files.createDirectories(GIT_DIR);
            Files.createDirectories(BACKUP_DIR);
            Files.createDirectories(LOG_FILE.getParent());
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    // Logging
    static void log(String message, String level) {
        String timestamp = LocalDateTime.now().format(LOG_TIMESTAMP);
        String entry = "[" + timestamp + "] [" + level + "] " + message;
        System.out.println(entry);
        try {
            Files.write(LOG_FILE,
                    (entry + "\n").getBytes(StandardCharsets.UTF_8),
                    StandardOpenOption.CREATE, StandardOpenOption.APPEND);
        } catch (IOException e) {
            e.printStackTrace();
        }
    }

    static void log(String message) {
        log(message, "INFO");
    }

    // Validierung
    static boolean validateSkill(Path skillDir) {
        // Prueft Skill-Struktur - SKILL.md required, scripts/ optional
        if (!Files.exists(skillDir.resolve("SKILL.md"))) {
            log("Validation failed: " + skillDir.getFileName() + " missing SKILL.md", "ERROR");
            return false;
        }
        return true;
    }

    // Backup
    static boolean createBackup(Path source, String skillName) {
        // Erstellt Backup eines Skills
        String timestamp = LocalDateTime.now().format(BACKUP_TIMESTAMP);
        Path backupPath = BACKUP_DIR.resolve(skillName + "_" + timestamp);

        // Backup verzeichnis loeschen falls es existiert
        if (Files.exists(backupPath, LinkOption.NOFOLLOW_LINKS)) {
            try {
                deleteRecursively(backupPath);
                log("Removed existing backup: " + backupPath);
            } catch (IOException e) {
                log("Failed to remove existing backup " + backupPath + ": " + e, "ERROR");
                return false;
            }
        }

        try {
            copyTree(source, backupPath, false, false);
            log("Backup created: " + backupPath);
            return true;
        } catch (IOException e) {
            log("Backup failed: " + e, "ERROR");
            return false;
        }
    }

    // Hash-Vergleich
    static String getFileHash(Path filePath) throws IOException {
        // SHA256-Hash einer Datei
        try {
            MessageDigest hasher = MessageDigest.getInstance("SHA-256");
            try (InputStream in = Files.newInputStream(filePath)) {
                byte[] chunk = new byte[4096];
                int read;
                while ((read = in.read(chunk)) != -1) {
                    hasher.update(chunk, 0, read);
                }
            }
            StringBuilder sb = new StringBuilder();
            for (byte b : hasher.digest()) {
                sb.append(String.format("%02x", b & 0xff));
            }
            return sb.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new IOException(e);
        }
    }

    // Erkennt Aenderungen zwischen Quelle und Ziel
    static List<String> detectChanges(Path source, Path target) throws IOException {
        List<String> changes = new ArrayList<>();
        List<Path> entries;
        try (Stream<Path> stream = Files.walk(source)) {
            entries = stream.collect(Collectors.toList());
        }
        for (Path entry : entries) {
            if (!Files.isRegularFile(entry)) {
                continue;
            }
            Path relPath = source.relativize(entry);
            Path srcFile = source.resolve(relPath);
            Path tgtFile = target.resolve(relPath);

            String relDir = relPath.getParent() == null ? "." : relPath.getParent().toString();
            relDir = relDir.replace('\\', '/');
            String fileName = relPath.getFileName().toString();

            // Vergleich
            if (!Files.exists(tgtFile)) {
                changes.add("ADD " + relDir + "/" + fileName);
            } else if (!getFileHash(srcFile).equals(getFileHash(tgtFile))) {
                changes.add("UPDATE " + relDir + "/" + fileName);
            }
        }
        return changes;
    }

    // Sync Richtung ClawHub -> Git
    static boolean syncToGit(String skillName, boolean dryRun) {
        // Synchronisiert ClawHub Skill zu Git
        Path source = CLAWHUB_DIR.resolve(skillName);
        Path target = GIT_DIR.resolve(skillName);

        if (!validateSkill(source)) {
            return false;
        }

        // Backup vor Aenderungen (nur wenn target existiert)
        if (!dryRun && Files.exists(target)) {
            createBackup(target, skillName);
        }

        // Aenderungen erkennen
        List<String> changes;
        try {
            changes = detectChanges(source, target);
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }

        // Dry-Run Report
        if (dryRun) {
            log("DRY-RUN: " + skillName + " - " + changes.size() + " changes");
            for (String change : changes) {
                log("  " + change);
            }
            return true;
        }

        // Echte Synchronisation
        log("SYNC: " + skillName + " - Applying " + changes.size() + " changes");
        try {
            copyTree(source, target, true, true);
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
        log("SYNC: " + skillName + " - Complete");
        return true;
    }

    // Sync Richtung Git -> ClawHub
    static boolean syncToClawhub(String skillName, boolean dryRun) {
        // Synchronisiert Git Skill zu ClawHub
        Path source = GIT_DIR.resolve(skillName);
        Path target = CLAWHUB_DIR.resolve(skillName);

        if (!validateSkill(source)) {
            return false;
        }

        // Backup vor Aenderungen (nur wenn target existiert)
        if (!dryRun && Files.exists(target)) {
            createBackup(target, skillName);
        }

        // Aenderungen erkennen (gleiche Logik wie oben)
        List<String> changes;
        try {
            changes = detectChanges(source, target);
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }

        // Dry-Run Report
        if (dryRun) {
            log("DRY-RUN: " + skillName + " - " + changes.size() + " changes");
            for (String change : changes) {
                log("  " + change);
            }
            return true;
        }

        // Echte Synchronisation
        log("SYNC: " + skillName + " - Applying " + changes.size() + " changes");
        try {
            copyTree(source, target, true, true);
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
        log("SYNC: " + skillName + " - Complete");
        return true;
    }

    // Kopiert einen Verzeichnisbaum (Ersatz fuer shutil.copytree)
    static void copyTree(Path source, Path target, boolean dirsExistOk, boolean ignoreGit) throws IOException {
        if (!dirsExistOk && Files.exists(target, LinkOption.NOFOLLOW_LINKS)) {
            throw new FileAlreadyExistsException(target.toString());
        }
        Files.createDirectories(target);

        List<Path> entries;
        try (Stream<Path> stream = Files.walk(source)) {
            entries = stream.collect(Collectors.toList());
        }
        for (Path entry : entries) {
            Path rel = source.relativize(entry);
            if (rel.toString().isEmpty()) {
                continue;
            }
            if (ignoreGit && containsGitSegment(rel)) {
                continue;
            }
            Path dest = target.resolve(rel);
            if (Files.isDirectory(entry, LinkOption.NOFOLLOW_LINKS)) {
                Files.createDirectories(dest);
            } else {
                Path parent = dest.getParent();
                if (parent != null) {
                    Files.createDirectories(parent);
                }
                Files.copy(entry, dest,
                        StandardCopyOption.REPLACE_EXISTING,
                        StandardCopyOption.COPY_ATTRIBUTES);
            }
        }
    }

    static boolean containsGitSegment(Path rel) {
        for (Path part : rel) {
            if (part.toString().equals(".git")) {
                return true;
            }
        }
        return false;
    }

    // Loescht einen Verzeichnisbaum (Ersatz fuer shutil.rmtree)
    static void deleteRecursively(Path path) throws IOException {
        if (!Files.exists(path, LinkOption.NOFOLLOW_LINKS)) {
            return;
        }
        List<Path> entries;
        try (Stream<Path> stream = Files.walk(path)) {
            entries = stream.sorted(Comparator.reverseOrder()).collect(Collectors.toList());
        }
        for (Path entry : entries) {
            Files.delete(entry);
        }
    }

    static void printHelp() {
        System.out.println("usage: SyncClawhubGit [-h] --skill SKILL --direction {to-git,to-clawhub}");
        System.out.println("                      [--dry-run] [--force]");
        System.out.println();
        System.out.println("Bidirektionaler Sync ClawHub <-> Git");
        System.out.println();
        System.out.println("options:");
        System.out.println("  -h, --help            show this help message and exit");
        System.out.println("  --skill SKILL         Skill name");
        System.out.println("  --direction {to-git,to-clawhub}");
        System.out.println("  --dry-run             Nur Aenderungen anzeigen");
        System.out.println("  --force               Ohne Backup");
    }

    static void usageError(String message) {
        System.err.println("usage: SyncClawhubGit [-h] --skill SKILL --direction {to-git,to-clawhub}");
        System.err.println("                      [--dry-run] [--force]");
        System.err.println("SyncClawhubGit: error: " + message);
        System.exit(2);
    }

    // Hauptfunktion
    public static void main(String[] args) {
        String skill = null;
        String direction = null;
        boolean dryRun = false;
        boolean force = false;

        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            String value = null;
            int eq = arg.indexOf('=');
            if (arg.startsWith("--") && eq > 0) {
                value = arg.substring(eq + 1);
                arg = arg.substring(0, eq);
            }

            switch (arg) {
                case "--skill":
                    if (value == null) {
                        if (i + 1 >= args.length) {
                            usageError("argument --skill: expected one argument");
                        }
                        value = args[++i];
                    }
                    skill = value;
                    break;
                case "--direction":
                    if (value == null) {
                        if (i + 1 >= args.length) {
                            usageError("argument --direction: expected one argument");
                        }
                        value = args[++i];
                    }
                    direction = value;
                    break;
                case "--dry-run":
                    dryRun = true;
                    break;
                case "--force":
                    force = true;
                    break;
                case "-h":
                case "--help":
                    printHelp();
                    return;
                default:
                    usageError("unrecognized arguments: " + args[i]);
                    break;
            }
        }

        if (skill == null) {
            usageError("the following arguments are required: --skill");
        }
        if (direction == null) {
            usageError("the following arguments are required: --direction");
        }
        if (!direction.equals("to-git") && !direction.equals("to-clawhub")) {
            usageError("argument --direction: invalid choice: '" + direction
                    + "' (choose from 'to-git', 'to-clawhub')");
        }

        log("Starting sync: " + skill + " (" + direction + ")");

        boolean success;
        if (direction.equals("to-git")) {
            success = syncToGit(skill, dryRun);
        } else {
            success = syncToClawhub(skill, dryRun);
        }

        if (!success) {
            log("Sync failed", "ERROR");
            System.exit(1);
        }

        log("Sync completed");
    }
}
