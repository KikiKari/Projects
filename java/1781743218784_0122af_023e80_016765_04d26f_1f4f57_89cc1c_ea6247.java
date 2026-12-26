// abstraction-provenance: {"artifact_sha256": "61332253f60884d6dba4c5c5fb9425d3da1a4212f49c91f58d1aa5ee791a57a7", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach java
// Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;

public class Main {

    public static void main(String[] args) {
        final String begin_marker = "/*HTML_CONTENT_BEGIN\n";
        final String end_marker = "HTML_CONTENT_END*/";

        if (args.length != 1) {
            System.err.println("Aufruf: " + Main.class.getSimpleName() + " <Ausgabedatei>");
            System.exit(1);
        }

        String sourcePath = Main.class.getName().replace('.', '/') + ".java";
        File sourceFile = new File(sourcePath);
        if (!sourceFile.exists()) {
            // Fallback: versuche die aktuelle Datei zu finden
            sourcePath = System.getProperty("user.dir") + File.separator + "Main.java";
            sourceFile = new File(sourcePath);
        }

        if (!sourceFile.exists()) {
            System.err.println("Fehler beim Lesen der Quelldatei " + sourcePath);
            System.exit(1);
        }

        byte[] fileBytes;
        try {
            fileBytes = Files.readAllBytes(Paths.get(sourcePath));
        } catch (IOException e) {
            System.err.println("Fehler beim Lesen der Quelldatei " + sourcePath);
            System.exit(1);
            return;
        }

        String contents = new String(fileBytes, StandardCharsets.UTF_8);

        int beginIndex = contents.indexOf(begin_marker);
        if (beginIndex == -1) {
            System.err.println("Fehler beim Lesen der Quelldatei " + sourcePath);
            System.exit(1);
        }
        beginIndex += begin_marker.length();

        int endIndex = contents.indexOf(end_marker, beginIndex);
        if (endIndex == -1) {
            System.err.println("Fehler beim Lesen der Quelldatei " + sourcePath);
            System.exit(1);
        }

        String htmlContent = contents.substring(beginIndex, endIndex);

        try (FileOutputStream output = new FileOutputStream(args[0])) {
            output.write(htmlContent.getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei " + args[0] + ": " + e.getMessage());
            System.exit(1);
        }
    }
}
