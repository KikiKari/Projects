// abstraction-provenance: {"artifact_sha256": "e3b4c6fb8e16b74f3ca2eb6b2f10edf14e9ed90818e189cebc16663a3af1d5d7", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "java"}
// test_sync_real.py — portiert nach java
// Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
// auch in: OpenClaw@gateway2:scripts/test_sync_real.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

import java.io.File;
import java.io.IOException;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

// Test echte Synchronisation
public class TestSyncReal {
    public static void main(String[] args) {
        System.out.println("=== TEST: db-maintainer sync (REAL) ===");
        String skill = "db-maintainer";
        boolean result = SyncClawhubGit.syncToGit(skill, false);
        System.out.println("Result: " + (result ? "SUCCESS" : "FAILED"));

        String target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer";
        Path targetPath = Paths.get(target);
        if (Files.exists(targetPath)) {
            System.out.println("\n✅ Git-Repo erstellt: " + target);
            try {
                walk(targetPath, targetPath);
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
    }

    private static void walk(Path root, Path target) throws IOException {
        String relative = root.toString().replace(target.toString(), "");
        int level = (int) relative.chars().filter(c -> c == File.separatorChar).count();
        String indent = " ".repeat(2 * level);
        System.out.println(indent + root.getFileName() + "/");
        String subindent = " ".repeat(2 * (level + 1));
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(root)) {
            for (Path entry : stream) {
                if (Files.isRegularFile(entry)) {
                    System.out.println(subindent + entry.getFileName());
                }
            }
        }
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(root)) {
            for (Path entry : stream) {
                if (Files.isDirectory(entry)) {
                    walk(entry, target);
                }
            }
        }
    }
}
