// abstraction-provenance: {"artifact_sha256": "73a7daee20f70f5e1a73062be9dad35933b8ebc0d21def2ad70d29d09e6f8c47", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "java"}
// OnboardingandProjects_canvablock.css — portiert nach java
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.PrintWriter;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

public class OnboardingAndProjectsCanvasBlockCssGenerator {

    public static void main(String[] args) throws IOException {
        if (args.length != 1) {
            System.err.println("Usage: java OnboardingAndProjectsCanvasBlockCssGenerator <output-file>");
            System.exit(1);
        }
        Path outputPath = Path.of(args[0]);
        Files.createDirectories(outputPath.getParent());
        try (PrintWriter out = new PrintWriter(Files.newBufferedWriter(outputPath))) {
            new CssDocument().write(out);
        }
    }

    static final class CssDocument {
        private final StringBuilder sb = new StringBuilder();

        void write(PrintWriter out) {
            prologue();
            rootVariables();
            universalBoxSizing();
            htmlBodyReset();
            bodyBackground();
            anchorInherit();
            keyframes();
            selection();
            out.print(sb.toString());
        }

        private void prologue() {
            sb.append("/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */\n");
            sb.append("/* OnboardingandProjects_canvablock.html — portiert nach css */\n");
            sb.append("/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */\n");
            sb.append("/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */\n\n");
        }

        private void rootVariables() {
            sb.append(":root {\n");
            sb.append("  /* ===== Color tokens ===== */\n");
            var colors = Map.<String, String>ofEntries(
                Map.entry("--bg", "#FAF8F4"),
                Map.entry("--surface", "#FFFFFF"),
                Map.entry("--surface-2", "#F1EEE7"),
                Map.entry("--ink", "#1B1A17"),
                Map.entry("--ink-2", "#3C3A34"),
                Map.entry("--muted", "#6E6A61"),
                Map.entry("--line", "#E5E1D8"),
                Map.entry("--line-strong", "#D4CFC3"),
                Map.entry("--accent", "#A8542F"),
                Map.entry("--accent-press", "#8E4526"),
                Map.entry("--accent-tint", "#F1E5DD"),
                Map.entry("--on-accent", "#FFFFFF"),
                Map.entry("--accent-2", "#2E7D7B"),
                Map.entry("--accent-2-press", "#225E5B"),
                Map.entry("--accent-3", "#C77D2E"),
                Map.entry("--footer-bg", "#191815"),
                Map.entry("--footer-fg", "#EFEAE0"),
                Map.entry("--footer-muted", "#9A958A")
            );
            colors.forEach((k, v) -> sb.append("  ").append(k).append(": ").append(v).append(";\n"));

            sb.append("  /* ===== Type tokens ===== */\n");
            var types = Map.<String, String>ofEntries(
                Map.entry("--font-display", "'Newsreader', Georgia, 'Times New Roman', serif"),
                Map.entry("--font-sans", "'Hanken Grotesk', system-ui, -apple-system, sans-serif"),
                Map.entry("--font-mono", "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace")
            );
            types.forEach((k, v) -> sb.append("  ").append(k).append(": ").append(v).append(";\n"));

            sb.append("  /* ===== Radius tokens ===== */\n");
            var radii = Map.<String, String>ofEntries(
                Map.entry("--radius-sm", "6px"),
                Map.entry("--radius-md", "10px"),
                Map.entry("--radius-lg", "18px"),
                Map.entry("--radius-pill", "999px")
            );
            radii.forEach((k, v) -> sb.append("  ").append(k).append(": ").append(v).append(";\n"));

            sb.append("  /* ===== Shadow tokens ===== */\n");
            var shadows = Map.<String, String>ofEntries(
                Map.entry("--shadow-sm", "0 1px 2px rgba(27, 26, 23, .06)"),
                Map.entry("--shadow-md", "0 10px 30px -16px rgba(27, 26, 23, .22)"),
                Map.entry("--shadow-lg", "0 34px 70px -34px rgba(27, 26, 23, .32)")
            );
            shadows.forEach((k, v) -> sb.append("  ").append(k).append(": ").append(v).append(";\n"));
            sb.append("}\n\n");
        }

        private void universalBoxSizing() {
            sb.append("* {\n");
            sb.append("  box-sizing: border-box;\n");
            sb.append("}\n\n");
        }

        private void htmlBodyReset() {
            sb.append("html,\n");
            sb.append("body {\n");
            sb.append("  margin: 0;\n");
            sb.append("  padding: 0;\n");
            sb.append("}\n\n");
        }

        private void bodyBackground() {
            sb.append("body {\n");
            sb.append("  background: var(--bg);\n");
            sb.append("}\n\n");
        }

        private void anchorInherit() {
            sb.append("a {\n");
            sb.append("  color: inherit;\n");
            sb.append("}\n\n");
        }

        private void keyframes() {
            var frames = new LinkedHashMap<String, KeyframeRule>();
            frames.put("verbIn", new KeyframeRule(
                Map.of("0%", "opacity: 0; transform: translateY(.55em);"),
                Map.of("100%", "opacity: 1; transform: none;")
            ));
            frames.put("orbFloat", new KeyframeRule(
                Map.of("0%, 100%", "transform: translateY(0);"),
                Map.of("50%", "transform: translateY(-9px);")
            ));
            frames.put("orbShimmer", new KeyframeRule(
                Map.of("0%", "transform: rotate(0deg);"),
                Map.of("100%", "transform: rotate(360deg);")
            ));
            frames.put("stripeMove", new KeyframeRule(
                Map.of("0%", "background-position: 0 0;"),
                Map.of("100%", "background-position: 12px 0;")
            ));
            frames.put("softGlow", new KeyframeRule(
                Map.of("0%, 100%", "opacity: .55;"),
                Map.of("50%", "opacity: .9;")
            ));
            frames.put("auroraFlicker", new KeyframeRule(
                Map.of(
                    "0%", "opacity: .32;",
                    "12%", "opacity: .72;",
                    "24%", "opacity: .4;",
                    "38%", "opacity: .85;",
                    "52%", "opacity: .46;",
                    "66%", "opacity: .78;",
                    "80%", "opacity: .5;",
                    "100%", "opacity: .34;"
                )
            ));
            frames.put("auroraDrift", new KeyframeRule(
                Map.of("0%, 100%", "transform: translateY(0) rotate(0deg) scale(1);"),
                Map.of("50%", "transform: translateY(-6%) rotate(9deg) scale(1.09);")
            ));
            frames.put("auroraHue", new KeyframeRule(
                Map.of("0%", "filter: blur(7px) hue-rotate(-22deg);"),
                Map.of("100%", "filter: blur(10px) hue-rotate(46deg);")
            ));
            frames.put("heroKenburns", new KeyframeRule(
                Map.of("0%", "transform: scale(1.06) translate(0, 0);"),
                Map.of("50%", "transform: scale(1.14) translate(-2.5%, -2%);"),
                Map.of("100%", "transform: scale(1.06) translate(0, 0);")
            ));
            frames.put("cloudDrift1", new KeyframeRule(
                Map.of("0%, 100%", "transform: translate(0, 0);"),
                Map.of("50%", "transform: translate(10%, -6%);")
            ));
            frames.put("cloudDrift2", new KeyframeRule(
                Map.of("0%, 100%", "transform: translate(0, 0);"),
                Map.of("50%", "transform: translate(-9%, 5%);")
            ));
            frames.put("cloudDrift3", new KeyframeRule(
                Map.of("0%, 100%", "transform: translate(0, 0);"),
                Map.of("50%", "transform: translate(6%, 8%);")
            ));
            frames.put("auroraSpin", new KeyframeRule(
                Map.of("0%", "transform: rotate(0deg);"),
                Map.of("100%", "transform: rotate(360deg);")
            ));
            frames.put("cloudOrbit", new KeyframeRule(
                Map.of("0%", "transform: rotate(0deg);"),
                Map.of("100%", "transform: rotate(360deg);")
            ));

            for (var entry : frames.entrySet()) {
                sb.append("@keyframes ").append(entry.getKey()).append(" {\n");
                for (var kv : entry.getValue().steps.entrySet()) {
                    sb.append("  ").append(kv.getKey()).append(" {\n");
                    for (var decl : kv.getValue().split(";")) {
                        String d = decl.trim();
                        if (!d.isEmpty()) {
                            sb.append("    ").append(d).append(";\n");
                        }
                    }
                    sb.append("  }\n");
                }
                sb.append("}\n\n");
            }
        }

        private void selection() {
            sb.append("::selection {\n");
            sb.append("  background: var(--accent-tint);\n");
            sb.append("  color: var(--ink);\n");
            sb.append("}\n");
        }
    }

    static final class KeyframeRule {
        final Map<String, String> steps = new LinkedHashMap<>();

        KeyframeRule(Map<String, String> from, Map<String, String> to) {
            steps.putAll(from);
            steps.putAll(to);
        }

        KeyframeRule(Map<String, String> steps) {
            this.steps.putAll(steps);
        }
    }
}
