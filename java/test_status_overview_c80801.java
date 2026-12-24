// abstraction-provenance: {"artifact_sha256": "03675e1a5aeea2a21ab2150bcd1a9789da5a456ca81ced0a9289cd162e4602e0", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "java"}
// test_status_overview.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public final class TestStatusOverview {
    private TestStatusOverview() {
    }

    public static void main(String[] args) {
        Path testFile = findTestFile(args);
        if (testFile == null) {
            System.err.println("Could not find test_status_overview.cjs.");
            System.exit(1);
            return;
        }

        String node = System.getenv().getOrDefault("NODE_BINARY", "node");
        List<String> command = new ArrayList<>();
        command.add(node);
        command.add("--test");
        command.add(testFile.toString());

        try {
            int exitCode = new ProcessBuilder(command)
                    .inheritIO()
                    .start()
                    .waitFor();
            if (exitCode != 0) {
                System.exit(exitCode);
            }
        } catch (IOException exception) {
            System.err.println("Could not start the Node.js test runner: " + exception.getMessage());
            System.exit(1);
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            System.exit(130);
        }
    }

    private static Path findTestFile(String[] args) {
        if (args.length > 0) {
            Path specified = Path.of(args[0]).toAbsolutePath().normalize();
            return Files.isRegularFile(specified) ? specified : null;
        }

        List<Path> candidates = List.of(
                Path.of("test_status_overview.cjs"),
                Path.of("src/test_status_overview.cjs"),
                Path.of("test/test_status_overview.cjs"),
                Path.of("tests/test_status_overview.cjs")
        );

        for (Path candidate : candidates) {
            Path absolute = candidate.toAbsolutePath().normalize();
            if (Files.isRegularFile(absolute)) {
                return absolute;
            }
        }
        return null;
    }
}
