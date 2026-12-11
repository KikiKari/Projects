// abstraction-provenance: {"artifact_sha256": "c73f73b2914b5215872b25f57f438c8f8135e6965ce367676c3eafb2a3d35b1b", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "java"}
// sync_git_to_clawhub.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.stream.Stream;

/**
 * Sync die 4 Git-Repos zu ClawHub
 */
public class SyncGitToClawhub {

    private static final String GIT_PATH = "/home/openclaw/.openclaw/workspace/git";
    private static final String CLAWHUB_PATH = "/home/openclaw/.openclaw/workspace/clawhub";

    public static void main(String[] args) {
        // Die 4 Git-Repos die zu ClawHub müssen
        List<String> gitRepos = List.of(
                "abstractions-utils",
                "sub-agents-utils",
                "multi-nodes-utils",
                "Abstraktionen"
        );

        // Check if in git/
        for (String repo : gitRepos) {
            Path repoPath = Paths.get(GIT_PATH, repo);
            if (Files.exists(repoPath)) {
                log("Syncing " + repo + " from Git to ClawHub...");
                // Rename für sync function
                if (repo.equals("Abstraktionen")) {
                    continue; // Skip - ist kein Skill
                }
                syncToClawhub(repo, false);
                log("✅ " + repo + " synced to ClawHub");
            }
        }
    }

    static void log(String message) {
        String timestamp = LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME);
        System.out.println("[" + timestamp + "] " + message);
    }

    static void syncToClawhub(String repo, boolean dryRun) {
        Path source = Paths.get(GIT_PATH, repo);
        Path target = Paths.get(CLAWHUB_PATH, repo);
        if (dryRun) {
            log("[dry-run] Would sync " + source + " -> " + target);
            return;
        }
        try {
            copyDirectory(source, target);
        } catch (IOException e) {
            throw new RuntimeException("Sync failed for " + repo, e);
        }
    }

    private static void copyDirectory(Path source, Path target) throws IOException {
        try (Stream<Path> paths = Files.walk(source)) {
            paths.forEach(path -> {
                try {
                    Path relative = source.relativize(path);
                    Path dest = target.resolve(relative);
                    if (Files.isDirectory(path)) {
                        Files.createDirectories(dest);
                    } else {
                        Files.createDirectories(dest.getParent());
                        Files.copy(path, dest, StandardCopyOption.REPLACE_EXISTING);
                    }
                } catch (IOException e) {
                    throw new RuntimeException(e);
                }
            });
        }
    }
}
