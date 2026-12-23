// abstraction-provenance: {"artifact_sha256": "b8514cde1e0df000c63e2f99f7d02444660a79dcb2966339447d9fd7d60fedc4", "source_sha256": "e272eda8c02684a2c713c18be01880ff00737a5bbb051b53eae40976ef0b10c1", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_a7ee1e.tcl — portiert nach java
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_01e56d_a7ee1e.tcl
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;

public class ExtractHtmlFromTcl {
    public static void main(String[] args) {
        if (args.length < 1 || args.length > 2) {
            System.err.println("Usage: java ExtractHtmlFromTcl [<input.tcl>] <output.html>");
            System.exit(1);
        }

        Path inputPath;
        Path outputPath;

        if (args.length == 1) {
            // Only output file given - try to find input.tcl in same directory as this class
            // or current directory. For simplicity, require explicit input.
            System.err.println("Usage: java ExtractHtmlFromTcl [<input.tcl>] <output.html>");
            System.exit(1);
            return;
        } else {
            inputPath = Paths.get(args[0]);
            outputPath = Paths.get(args[1]);
        }

        List<String> htmlLines = new ArrayList<>();
        boolean inHtml = false;

        try (BufferedReader reader = Files.newBufferedReader(inputPath, StandardCharsets.UTF_8)) {
            String line;
            while ((line = reader.readLine()) != null) {
                if (line.equals("#|BEGIN_HTML")) {
                    inHtml = true;
                    continue;
                }
                if (line.equals("#|END_HTML")) {
                    break;
                }
                if (inHtml) {
                    // Strip first 2 characters (#|)
                    if (line.length() >= 2) {
                        htmlLines.add(line.substring(2));
                    } else {
                        htmlLines.add("");
                    }
                }
            }
        } catch (IOException e) {
            System.err.println("Fehler beim Lesen der Datei " + inputPath + ": " + e.getMessage());
            System.exit(1);
        }

        String htmlContent = String.join("\n", htmlLines) + "\n";

        try (BufferedWriter writer = Files.newBufferedWriter(outputPath, StandardCharsets.UTF_8)) {
            writer.write(htmlContent);
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei " + outputPath + ": " + e.getMessage());
            System.exit(1);
        }
    }
}
