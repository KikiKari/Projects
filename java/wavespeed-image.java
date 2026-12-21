// abstraction-provenance: {"artifact_sha256": "33395bc2b283fe1be208ecb52fa73f3e88cfdf2bdb61ec47554686a8557f58ba", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "java"}
// wavespeed-image.js — portiert nach java
// Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:wavespeed-image.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.File;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

public class WaveSpeedImage {
    private static final String API_BASE = "https://api.wavespeed.ai/v1";
    private static final int MAX_IMAGES = 7;
    private static final double PRICE_PER_IMAGE = 0.14;
    private static final String BANANA_TOKEN = System.getenv("BANANA_TOKEN");

    private static class AnalysisResult {
        final String file;
        final String analysis;

        AnalysisResult(String file, String analysis) {
            this.file = file;
            this.analysis = analysis;
        }
    }

    private static class AnalysisResponse {
        final boolean success;
        final List<AnalysisResult> results;

        AnalysisResponse(boolean success, List<AnalysisResult> results) {
            this.success = success;
            this.results = results;
        }
    }

    private static void showUsage() {
        System.out.print(
            "\nUsage: wavespeed-image <command> [options]\n" +
            "\nCommands:\n" +
            "  analyze <image...>    Analyze one or more images\n" +
            "\nOptions:\n" +
            "  --prompt <text>       Analysis prompt (required)\n" +
            "  --dry-run             Show cost without executing\n" +
            "  -h, --help            Show this help\n" +
            "\nExamples:\n" +
            "  wavespeed-image analyze photo.jpg --prompt \"What's in this image?\"\n" +
            "  wavespeed-image analyze img1.jpg img2.jpg --prompt \"Compare these\"\n\n"
        );
    }

    private static String padEnd(String value, int length) {
        if (value.length() >= length) {
            return value;
        }
        return value + " ".repeat(length - value.length());
    }

    private static void showCostWarning(int imageCount) {
        String totalCost = String.format(Locale.ROOT, "%.2f", imageCount * PRICE_PER_IMAGE);
        System.out.print(
            "\n╔════════════════════════════════════════════════════════════╗\n" +
            "║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║\n" +
            "╠════════════════════════════════════════════════════════════╣\n" +
            "║  Anzahl Bilder: " + padEnd(String.valueOf(imageCount), 44) + "║\n" +
            "║  Preis pro Bild: $" + padEnd(String.valueOf(PRICE_PER_IMAGE), 43) + "║\n" +
            "║  Gesamtkosten: ~$" + padEnd(totalCost, 44) + "║\n" +
            "╠════════════════════════════════════════════════════════════╣\n" +
            "║  Abrechnung über dein WaveSpeed Guthaben                   ║\n" +
            "║  https://wavespeed.ai/account/billing                      ║\n" +
            "╚════════════════════════════════════════════════════════════╝\n\n"
        );
    }

    private static boolean confirmExecution(String[] args) {
        return Arrays.asList(args).contains("--confirm");
    }

    private static String basename(String path) {
        int end = path.length();
        while (end > 0 && path.charAt(end - 1) == '/') {
            end--;
        }
        int slash = path.lastIndexOf('/', end - 1);
        return path.substring(slash + 1, end);
    }

    private static AnalysisResponse analyzeImages(List<String> imagePaths, String prompt) {
        System.out.println("\n🖼️  Analysiere " + imagePaths.size() + " Bilder...");
        System.out.println("📝 Prompt: \"" + prompt + "\"");
        System.out.println("\n⏳ Anfrage wird gesendet...\n");

        List<AnalysisResult> results = new ArrayList<>();
        for (String imagePath : imagePaths) {
            String file = basename(imagePath);
            results.add(new AnalysisResult(
                file,
                "[Analyse-Ergebnis für " + file + " würde hier stehen]"
            ));
        }
        return new AnalysisResponse(true, results);
    }

    private static void mainRun(String[] args) {
        if (args.length == 0 || Arrays.asList(args).contains("-h") || Arrays.asList(args).contains("--help")) {
            showUsage();
            System.exit(0);
            return;
        }

        if (BANANA_TOKEN == null || BANANA_TOKEN.isEmpty()) {
            System.err.println("❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env");
            System.exit(1);
            return;
        }

        String command = args[0];

        if ("analyze".equals(command)) {
            List<String> imagePaths = new ArrayList<>();
            String prompt = "";
            int i = 1;

            while (i < args.length) {
                if ("--prompt".equals(args[i])) {
                    i++;
                    prompt = i < args.length ? args[i] : "";
                } else if ("--dry-run".equals(args[i]) || "--confirm".equals(args[i])) {
                    // Diese Optionen werden an späterer Stelle verarbeitet.
                } else if (!args[i].startsWith("--")) {
                    imagePaths.add(args[i]);
                }
                i++;
            }

            if (imagePaths.isEmpty()) {
                System.err.println("❌ Fehler: Mindestens ein Bild-Pfad erforderlich");
                System.exit(1);
                return;
            }

            if (imagePaths.size() > MAX_IMAGES) {
                System.err.println("❌ Fehler: Maximum " + MAX_IMAGES + " Bilder erlaubt");
                System.exit(1);
                return;
            }

            if (prompt.isEmpty()) {
                System.err.println("❌ Fehler: --prompt erforderlich");
                System.exit(1);
                return;
            }

            for (String imagePath : imagePaths) {
                if (!new File(imagePath).exists()) {
                    System.err.println("❌ Fehler: Datei nicht gefunden: " + imagePath);
                    System.exit(1);
                    return;
                }
            }

            showCostWarning(imagePaths.size());

            if (Arrays.asList(args).contains("--dry-run")) {
                System.out.println("✅ Dry-run: Keine API-Anfrage gesendet\n");
                System.exit(0);
                return;
            }

            if (!confirmExecution(args)) {
                System.out.println("\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen");
                System.out.println("   Befehl: wavespeed-image analyze " +
                    String.join(" ", imagePaths) + " --prompt \"" + prompt + "\" --confirm\n");
                System.exit(0);
                return;
            }

            AnalysisResponse result = analyzeImages(imagePaths, prompt);

            if (result.success) {
                System.out.println("✅ Analyse abgeschlossen\n");
                for (AnalysisResult item : result.results) {
                    System.out.println("📄 " + item.file + ":");
                    System.out.println("   " + item.analysis + "\n");
                }
            }
        } else {
            System.err.println("❌ Unbekannter Befehl: " + command);
            showUsage();
            System.exit(1);
        }
    }

    public static void main(String[] args) {
        try {
            mainRun(args);
        } catch (Exception error) {
            String message = error.getMessage();
            System.err.println("❌ Fehler: " + (message == null ? error.toString() : message));
            System.exit(1);
        }
    }
}
