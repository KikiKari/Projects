// abstraction-provenance: {"artifact_sha256": "bd5da98b867463c863bf5e14df6e0716c3e2ebb7ba6610adcea6ff3881d626e3", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "java"}
// tree_fallback.py — portiert nach java
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.DirectoryIteratorException;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

public class TreeFallback {
    private static final Path WORKSPACE = Paths.get("/workspace");
    private static final int DEPTH = 6;
    private static final Set<String> SKIP = Set.of(
            ".git", "node_modules", "__pycache__", "venv", ".cache", ".npm", ".local"
    );
    private static final Path OUT = WORKSPACE.resolve("important").resolve("openclaw-tree.txt");

    private static List<String> walk(Path path, String prefix, int depth) {
        List<String> lines = new ArrayList<>();
        if (depth >= DEPTH) {
            return lines;
        }

        List<Path> entries = new ArrayList<>();
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(path)) {
            for (Path entry : stream) {
                entries.add(entry);
            }
        } catch (IOException | SecurityException | DirectoryIteratorException e) {
            return lines;
        }

        entries.sort((a, b) -> {
            boolean aDir = isDirectory(a);
            boolean bDir = isDirectory(b);
            if (aDir != bDir) {
                return aDir ? -1 : 1;
            }
            return a.getFileName().toString().compareTo(b.getFileName().toString());
        });

        List<Path> filtered = new ArrayList<>();
        for (Path entry : entries) {
            if (!SKIP.contains(entry.getFileName().toString())) {
                filtered.add(entry);
            }
        }

        for (int i = 0; i < filtered.size(); i++) {
            Path entry = filtered.get(i);
            boolean last = i == filtered.size() - 1;
            String connector = last ? "└── " : "├── ";
            boolean isDir = isDirectory(entry);
            String suffix = isDir ? "/" : "";
            lines.add(prefix + connector + entry.getFileName().toString() + suffix);

            if (isDir && !isSymbolicLink(entry)) {
                String extension = last ? "    " : "│   ";
                lines.addAll(walk(entry, prefix + extension, depth + 1));
            }
        }

        return lines;
    }

    private static boolean isDirectory(Path path) {
        try {
            return Files.isDirectory(path);
        } catch (SecurityException e) {
            return false;
        }
    }

    private static boolean isSymbolicLink(Path path) {
        try {
            return Files.isSymbolicLink(path);
        } catch (SecurityException e) {
            return false;
        }
    }

    private static String isoNow() {
        LocalDateTime now = LocalDateTime.now();
        String base = now.format(DateTimeFormatter.ofPattern("uuuu-MM-dd'T'HH:mm:ss", Locale.ROOT));
        int micros = now.getNano() / 1000;
        if (micros == 0) {
            return base;
        }
        return base + String.format(Locale.ROOT, ".%06d", micros);
    }

    public static void main(String[] args) {
        List<String> lines = new ArrayList<>();
        lines.add(WORKSPACE.toString());
        lines.addAll(walk(WORKSPACE, "", 0));

        String body = String.join("\n", lines) + "\n";
        String header =
                "# OpenClaw Workspace Tree\n" +
                "# Generiert: " + isoNow() + "\n" +
                "# Fallback (tree binary nicht verfuegbar), Tiefe " + DEPTH + "\n" +
                "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n";

        try {
            Files.createDirectories(OUT.getParent());
            Files.writeString(OUT, header + body, StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new RuntimeException(e);
        }

        System.out.println(
                "openclaw-tree.txt aktualisiert (Fallback): " + OUT + " (" + lines.size() + " Eintraege)"
        );
    }
}
