// abstraction-provenance: {"artifact_sha256": "8e6b380b1bb991ee3f3d7d7545060870f9e08058263d365e9d2c0c8318ce45d6", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "java"}
// sync_git_to_clawhub.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.*;
import java.nio.file.attribute.BasicFileAttributes;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

public class SyncGitToClawhub {
    public static void main(String[] args) {
        List<String> gitRepos = List.of(
            "sub-agents-utils",
            "multi-nodes-utils"
        );

        String gitPath = "/home/openclaw/.openclaw/workspace/git";
        for (String repo : gitRepos) {
            Path repoPath = Paths.get(gitPath, repo);
            if (Files.exists(repoPath)) {
                SyncClawhubGit.log("Syncing " + repo + " from Git to ClawHub...");
                SyncClawhubGit.syncToClawhub(repo, false);
                SyncClawhubGit.log("✅ " + repo + " synced to ClawHub");
            }
        }
    }
}

class SyncClawhubGit {
    private static final String CLAWHUB_PATH = "/home/openclaw/.openclaw/clawhub";
    private static final DateTimeFormatter FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    static void log(String message) {
        System.out.println("[" + LocalDateTime.now().format(FORMATTER) + "] " + message);
    }

    static void syncToClawhub(String repo, boolean dryRun) {
        Path source = Paths.get("/home/openclaw/.openclaw/workspace/git", repo);
        Path target = Paths.get(CLAWHUB_PATH, repo);

        if (dryRun) {
            log("[dry-run] Would sync " + source + " to " + target);
            return;
        }

        try {
            ProcessBuilder pb = new ProcessBuilder("git", "-C", source.toString(), "pull");
            pb.inheritIO();
            Process process = pb.start();
            int exitCode = process.waitFor();
            if (exitCode != 0) {
                log("Warning: git pull failed for " + repo + " with exit code " + exitCode);
            }

            if (Files.exists(target)) {
                deleteDirectory(target);
            }
            Files.createDirectories(target);
            copyDirectory(source, target);
            log("Copied " + source + " to " + target);
        } catch (IOException | InterruptedException e) {
            log("Error syncing " + repo + ": " + e.getMessage());
            Thread.currentThread().interrupt();
        }
    }

    private static void copyDirectory(Path source, Path target) throws IOException {
        Files.walkFileTree(source, new SimpleFileVisitor<Path>() {
            @Override
            public FileVisitResult preVisitDirectory(Path dir, BasicFileAttributes attrs) throws IOException {
                if (dir.getFileName() != null && dir.getFileName().toString().equals(".git")) {
                    return FileVisitResult.SKIP_SUBTREE;
                }
                Path targetDir = target.resolve(source.relativize(dir));
                Files.createDirectories(targetDir);
                return FileVisitResult.CONTINUE;
            }

            @Override
            public FileVisitResult visitFile(Path file, BasicFileAttributes attrs) throws IOException {
                Path targetFile = target.resolve(source.relativize(file));
                Files.copy(file, targetFile, StandardCopyOption.REPLACE_EXISTING);
                return FileVisitResult.CONTINUE;
            }
        });
    }

    private static void deleteDirectory(Path path) throws IOException {
        Files.walkFileTree(path, new SimpleFileVisitor<Path>() {
            @Override
            public FileVisitResult visitFile(Path file, BasicFileAttributes attrs) throws IOException {
                Files.delete(file);
                return FileVisitResult.CONTINUE;
            }

            @Override
            public FileVisitResult postVisitDirectory(Path dir, IOException exc) throws IOException {
                Files.delete(dir);
                return FileVisitResult.CONTINUE;
            }
        });
    }
}
