// abstraction-provenance: {"artifact_sha256": "ab7d521963a631f25b2f97e167ea63a93ee6510925a2323aa1fc36abf58190c0", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "java"}
// sync_clawhub_git.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
// auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.InputStream;
import java.net.URISyntaxException;
import java.nio.file.FileVisitResult;
import java.nio.file.FileVisitOption;
import java.nio.file.FileVisitor;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;
import java.nio.file.StandardCopyOption;
import java.nio.file.StandardOpenOption;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

public class SyncClawhubGit {
    private static final Set<String> IGNORED_NAMES = new HashSet<>(Arrays.asList(
            ".git", ".clawhub", "node_modules", "__pycache__", ".pytest_cache"));
    private static final Set<String> RESERVED_SKILL_NAMES = new HashSet<>(Arrays.asList(
            "github-clones", "skills", "backups", ".restore", "git", "Abstraktionen"));
    private static final Set<String> PRESERVED_TARGET_NAMES = IGNORED_NAMES;

    private static final Path WORKSPACE_ROOT = findWorkspaceRoot();
    private static final Path CLAWHUB_DIR = WORKSPACE_ROOT.resolve("skills");
    private static final Path GIT_DIR = WORKSPACE_ROOT.resolve("git").resolve("skills");
    private static final Path BACKUP_DIR = WORKSPACE_ROOT.resolve("backups").resolve("sync");
    private static final Path LOG_FILE = WORKSPACE_ROOT.resolve("logs").resolve("sync-agent.log");

    private static final DateTimeFormatter LOG_TIMESTAMP =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final DateTimeFormatter BACKUP_TIMESTAMP =
            DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss");

    static {
        try {
            Files.createDirectories(GIT_DIR);
            Files.createDirectories(BACKUP_DIR);
            Files.createDirectories(LOG_FILE.getParent());
        } catch (IOException e) {
            throw new ExceptionInInitializerError(e);
        }
    }

    private static Path findWorkspaceRoot() {
        Path current = Paths.get("").toAbsolutePath().normalize();
        Path candidate = current;
        while (candidate != null) {
            if (Files.isDirectory(candidate.resolve("skills"))
                    || Files.isDirectory(candidate.resolve("git").resolve("skills"))) {
                return candidate;
            }
            candidate = candidate.getParent();
        }

        try {
            Path location = Paths.get(SyncClawhubGit.class.getProtectionDomain()
                    .getCodeSource().getLocation().toURI()).toAbsolutePath().normalize();
            if (Files.isRegularFile(location)) {
                location = location.getParent();
            }
            candidate = location;
            while (candidate != null) {
                if (Files.isDirectory(candidate.resolve("skills"))
                        || Files.isDirectory(candidate.resolve("git").resolve("skills"))) {
                    return candidate;
                }
                candidate = candidate.getParent();
            }

            String name = location.getFileName() == null ? "" : location.getFileName().toString();
            if (name.equals("classes") || name.equals("bin") || name.equals("out")) {
                return location.getParent() == null ? current : location.getParent();
            }
            return location;
        } catch (Exception e) {
            return current;
        }
    }

    private static void log(String message) {
        log(message, "INFO");
    }

    private static void log(String message, String level) {
        String entry = "[" + LocalDateTime.now().format(LOG_TIMESTAMP) + "] [" + level + "] " + message;
        System.out.println(entry);
        try {
            Files.writeString(LOG_FILE, entry + "\n", StandardOpenOption.CREATE, StandardOpenOption.APPEND);
        } catch (IOException e) {
            throw new RuntimeException(e);
        }
    }

    private static boolean validateSkill(Path skillDir) {
        String name = skillDir.getFileName() == null ? skillDir.toString() : skillDir.getFileName().toString();
        if (RESERVED_SKILL_NAMES.contains(name)) {
            log("Validation failed: " + name + " is reserved and must not be synced as a skill", "ERROR");
            return false;
        }
        if (!Files.exists(skillDir.resolve("SKILL.md"))) {
            log("Validation failed: " + name + " missing SKILL.md", "ERROR");
            return false;
        }
        return true;
    }

    private static boolean isIgnoredPath(Path path) {
        for (Path part : path) {
            if (IGNORED_NAMES.contains(part.toString())) {
                return true;
            }
        }
        return path.toString().endsWith(".pyc");
    }

    private static boolean isGeneratedDuplicatePath(Path root, Path relativePath) {
        int count = relativePath.getNameCount();
        if (count == 0) {
            return false;
        }
        if (relativePath.getName(0).toString().equals(root.getFileName().toString())) {
            return true;
        }
        for (int i = 1; i < count; i++) {
            if (relativePath.getName(i).toString().equals(relativePath.getName(i - 1).toString())) {
                return true;
            }
        }
        return false;
    }

    private static final class SyncFile {
        private final Path file;
        private final Path relativePath;

        private SyncFile(Path file, Path relativePath) {
            this.file = file;
            this.relativePath = relativePath;
        }
    }

    private static List<SyncFile> iterSyncFiles(Path root) throws IOException {
        List<SyncFile> result = new ArrayList<>();
        if (!Files.exists(root)) {
            return result;
        }

        Files.walkFileTree(root, new SimpleFileVisitor<Path>() {
            @Override
            public FileVisitResult preVisitDirectory(Path directory, BasicFileAttributes attrs) throws IOException {
                if (!directory.equals(root)) {
                    Path relative = root.relativize(directory);
                    String name = directory.getFileName().toString();
                    if (IGNORED_NAMES.contains(name)
                            || name.startsWith("__pycache__")
                            || isIgnoredPath(relative)
                            || isGeneratedDuplicatePath(root, relative)) {
                        return FileVisitResult.SKIP_SUBTREE;
                    }
                }
                return FileVisitResult.CONTINUE;
            }

            @Override
            public FileVisitResult visitFile(Path file, BasicFileAttributes attrs) throws IOException {
                Path relative = root.relativize(file);
                String name = file.getFileName().toString();
                if (Files.isDirectory(file)
                        || IGNORED_NAMES.contains(name)
                        || name.endsWith(".pyc")
                        || isIgnoredPath(relative)
                        || isGeneratedDuplicatePath(root, relative)) {
                    return FileVisitResult.CONTINUE;
                }
                if (name.equals("SKILL.md") && !relative.equals(Paths.get("SKILL.md"))) {
                    return FileVisitResult.CONTINUE;
                }
                if (Files.isRegularFile(file)) {
                    result.add(new SyncFile(file, relative));
                }
                return FileVisitResult.CONTINUE;
            }
        });
        return result;
    }

    private static void resetSyncTarget(Path target) throws IOException {
        Files.createDirectories(target);
        try (java.util.stream.Stream<Path> children = Files.list(target)) {
            for (Path child : (Iterable<Path>) children::iterator) {
                if (PRESERVED_TARGET_NAMES.contains(child.getFileName().toString())) {
                    continue;
                }
                deleteRecursively(child);
            }
        }
    }

    private static void deleteRecursively(Path path) throws IOException {
        if (Files.isDirectory(path) && !Files.isSymbolicLink(path)) {
            try (java.util.stream.Stream<Path> children = Files.list(path)) {
                for (Path child : (Iterable<Path>) children::iterator) {
                    deleteRecursively(child);
                }
            }
        }
        Files.deleteIfExists(path);
    }

    private static void copySyncFiles(Path source, Path target) throws IOException {
        resetSyncTarget(target);
        for (SyncFile syncFile : iterSyncFiles(source)) {
            Path destination = target.resolve(syncFile.relativePath);
            Files.createDirectories(destination.getParent());
            Files.copy(syncFile.file, destination,
                    StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.COPY_ATTRIBUTES);
        }
    }

    private static boolean shouldIgnoreBackupEntry(Path entry) {
        String name = entry.getFileName().toString();
        return IGNORED_NAMES.contains(name) || name.endsWith(".pyc");
    }

    private static void copyBackupTree(Path source, Path destination) throws IOException {
        if (shouldIgnoreBackupEntry(source)) {
            return;
        }
        if (Files.isDirectory(source)) {
            Files.createDirectories(destination);
            try (java.util.stream.Stream<Path> children = Files.list(source)) {
                for (Path child : (Iterable<Path>) children::iterator) {
                    copyBackupTree(child, destination.resolve(child.getFileName()));
                }
            }
        } else {
            Path parent = destination.getParent();
            if (parent != null) {
                Files.createDirectories(parent);
            }
            Files.copy(source, destination,
                    StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.COPY_ATTRIBUTES);
        }
    }

    private static boolean createBackup(Path source, String skillName) {
        String timestamp = LocalDateTime.now().format(BACKUP_TIMESTAMP);
        Path backupPath = BACKUP_DIR.resolve(skillName + "_" + timestamp);

        if (Files.exists(backupPath)) {
            try {
                deleteRecursively(backupPath);
                log("Removed existing backup: " + backupPath);
            } catch (Exception e) {
                log("Failed to remove existing backup " + backupPath + ": " + e, "ERROR");
                return false;
            }
        }

        try {
            copyBackupTree(source, backupPath);
            log("Backup created: " + backupPath);
            return true;
        } catch (Exception e) {
            log("Backup failed: " + e, "ERROR");
            return false;
        }
    }

    private static String getFileHash(Path filePath) {
        if (!Files.isRegularFile(filePath)) {
            return "";
        }
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            try (InputStream input = Files.newInputStream(filePath)) {
                byte[] buffer = new byte[4096];
                int read;
                while ((read = input.read(buffer)) != -1) {
                    digest.update(buffer, 0, read);
                }
            }
            StringBuilder result = new StringBuilder();
            for (byte value : digest.digest()) {
                result.append(String.format("%02x", value & 0xff));
            }
            return result.toString();
        } catch (IOException | NoSuchAlgorithmException e) {
            log("Failed to hash " + filePath + ": " + e, "ERROR");
            return "";
        }
    }

    private static boolean sync(String skillName, boolean dryRun, boolean toGit) {
        Path source = (toGit ? CLAWHUB_DIR : GIT_DIR).resolve(skillName);
        Path target = (toGit ? GIT_DIR : CLAWHUB_DIR).resolve(skillName);

        if (!validateSkill(source)) {
            return false;
        }

        if (!dryRun && Files.exists(target)) {
            createBackup(target, skillName);
        }

        List<String> changes = new ArrayList<>();
        try {
            for (SyncFile syncFile : iterSyncFiles(source)) {
                Path targetFile = target.resolve(syncFile.relativePath);
                if (!Files.exists(targetFile)) {
                    changes.add("ADD " + syncFile.relativePath);
                } else if (!getFileHash(syncFile.file).equals(getFileHash(targetFile))) {
                    changes.add("UPDATE " + syncFile.relativePath);
                }
            }

            if (dryRun) {
                log("DRY-RUN: " + skillName + " - " + changes.size() + " changes");
                for (String change : changes) {
                    log("  " + change);
                }
                return true;
            }

            log("SYNC: " + skillName + " - Applying " + changes.size() + " changes");
            copySyncFiles(source, target);
            log("SYNC: " + skillName + " - Complete");
            return true;
        } catch (IOException e) {
            throw new RuntimeException(e);
        }
    }

    private static boolean syncToGit(String skillName, boolean dryRun) {
        return sync(skillName, dryRun, true);
    }

    private static boolean syncToClawhub(String skillName, boolean dryRun) {
        return sync(skillName, dryRun, false);
    }

    private static void usageError(String message) {
        System.err.println("usage: SyncClawhubGit --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]");
        System.err.println("SyncClawhubGit: error: " + message);
        System.exit(2);
    }

    private static void main(String[] args) {
        String skill = null;
        String direction = null;
        boolean dryRun = false;

        for (int i = 0; i < args.length; i++) {
            String argument = args[i];
            if (argument.equals("--skill")) {
                if (i + 1 >= args.length || args[i + 1].startsWith("--")) {
                    usageError("argument --skill: expected one argument");
                    return;
                }
                skill = args[++i];
            } else if (argument.equals("--direction")) {
                if (i + 1 >= args.length || args[i + 1].startsWith("--")) {
                    usageError("argument --direction: expected one argument");
                    return;
                }
                direction = args[++i];
                if (!direction.equals("to-git") && !direction.equals("to-clawhub")) {
                    usageError("argument --direction: invalid choice: '" + direction + "'");
                    return;
                }
            } else if (argument.equals("--dry-run")) {
                dryRun = true;
            } else if (argument.equals("--force")) {
                // Accepted for compatibility; the original option does not alter behavior.
            } else {
                usageError("unrecognized arguments: " + argument);
                return;
            }
        }

        if (skill == null) {
            usageError("the following arguments are required: --skill");
            return;
        }
        if (direction == null) {
            usageError("the following arguments are required: --direction");
            return;
        }

        log("Starting sync: " + skill + " (" + direction + ")");
        boolean success = direction.equals("to-git")
                ? syncToGit(skill, dryRun)
                : syncToClawhub(skill, dryRun);

        if (!success) {
            log("Sync failed", "ERROR");
            System.exit(1);
        }

        log("Sync completed");
    }

    public static void main(String[] args) {
        main(args);
    }
}
