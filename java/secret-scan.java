// abstraction-provenance: {"artifact_sha256": "8d77593e32ea7fedc926a39006564bdfa33445aea0b69cf7ea3e3772622155ff", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "java"}
// secret-scan.mjs — portiert nach java
// Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.*;
import java.nio.file.attribute.BasicFileAttributes;
import java.util.*;
import java.util.regex.Pattern;

public class SecretScan {
    private static final Set<String> SKIPPED = new HashSet<>(Arrays.asList(
        "node_modules",
        ".next",
        ".git",
        ".pytest_cache",
        "__pycache__",
        "media-production/raw",
        "media-production/private"
    ));

    private static final List<Pattern> PATTERNS = Arrays.asList(
        Pattern.compile("sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}"),
        Pattern.compile("(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}"),
        Pattern.compile("ELEVENLABS_API_KEY\\s*=\\s*[\"']?[A-Za-z0-9]{20,}"),
        Pattern.compile("WAVESPEED_API_KEY\\s*=\\s*[\"']?[A-Za-z0-9]{20,}")
    );

    private static final Set<String> findings = new HashSet<>();

    public static void main(String[] args) throws IOException {
        Path root = Paths.get("").toAbsolutePath();

        Files.walkFileTree(root, new SimpleFileVisitor<Path>() {
            @Override
            public FileVisitResult preVisitDirectory(Path dir, BasicFileAttributes attrs) throws IOException {
                String relPath = root.relativize(dir).toString();
                
                if (shouldSkip(relPath, dir.getFileName().toString())) {
                    return FileVisitResult.SKIP_SUBTREE;
                }
                
                return FileVisitResult.CONTINUE;
            }

            @Override
            public FileVisitResult visitFile(Path file, BasicFileAttributes attrs) throws IOException {
                String fileName = file.getFileName().toString();
                String relPath = root.relativize(file).toString();
                
                if (fileName.equals(".env") || 
                    (fileName.startsWith(".env.") && !fileName.equals(".env.example"))) {
                    return FileVisitResult.CONTINUE;
                }

                if (attrs.size() < 2_000_000) {
                    try {
                        String content = Files.readString(file);
                        for (Pattern pattern : PATTERNS) {
                            if (pattern.matcher(content).find()) {
                                findings.add(relPath);
                                break;
                            }
                        }
                    } catch (Exception e) {
                        // Ignore files that cannot be read
                    }
                }
                
                return FileVisitResult.CONTINUE;
            }
        });

        if (!findings.isEmpty()) {
            System.err.println("Secret-Scan fehlgeschlagen: " + String.join(", ", findings));
            System.exit(1);
        }
        
        System.out.println("Secret-Scan bestanden.");
    }

    private static boolean shouldSkip(String relPath, String dirName) {
        if (SKIPPED.contains(dirName)) {
            return true;
        }
        
        for (String skippedItem : SKIPPED) {
            if (relPath.equals(skippedItem) || 
                relPath.startsWith(skippedItem + System.getProperty("file.separator")) ||
                relPath.contains(skippedItem)) {
                return true;
            }
        }
        
        return false;
    }
}
