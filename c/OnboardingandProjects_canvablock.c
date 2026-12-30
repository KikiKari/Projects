// abstraction-provenance: {"artifact_sha256": "41250da183e5832c537ad8980f967a460c90d16f306afd71932542194a9d475f", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "c"}
// OnboardingandProjects_canvablock.css — portiert nach c
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void write_root_vars(FILE *f) {
    fprintf(f, ":root {\n");
    fprintf(f, "  /* ===== Color tokens ===== */\n");
    fprintf(f, "  --bg: #FAF8F4;\n");
    fprintf(f, "  --surface: #FFFFFF;\n");
    fprintf(f, "  --surface-2: #F1EEE7;\n");
    fprintf(f, "  --ink: #1B1A17;\n");
    fprintf(f, "  --ink-2: #3C3A34;\n");
    fprintf(f, "  --muted: #6E6A61;\n");
    fprintf(f, "  --line: #E5E1D8;\n");
    fprintf(f, "  --line-strong: #D4CFC3;\n");
    fprintf(f, "  --accent: #A8542F;\n");
    fprintf(f, "  --accent-press: #8E4526;\n");
    fprintf(f, "  --accent-tint: #F1E5DD;\n");
    fprintf(f, "  --on-accent: #FFFFFF;\n");
    fprintf(f, "  --accent-2: #2E7D7B;\n");
    fprintf(f, "  --accent-2-press: #225E5B;\n");
    fprintf(f, "  --accent-3: #C77D2E;\n");
    fprintf(f, "  --footer-bg: #191815;\n");
    fprintf(f, "  --footer-fg: #EFEAE0;\n");
    fprintf(f, "  --footer-muted: #9A958A;\n");
    fprintf(f, "  /* ===== Type tokens ===== */\n");
    fprintf(f, "  --font-display: 'Newsreader', Georgia, 'Times New Roman', serif;\n");
    fprintf(f, "  --font-sans: 'Hanken Grotesk', system-ui, -apple-system, sans-serif;\n");
    fprintf(f, "  --font-mono: 'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace;\n");
    fprintf(f, "  /* ===== Radius tokens ===== */\n");
    fprintf(f, "  --radius-sm: 6px;\n");
    fprintf(f, "  --radius-md: 10px;\n");
    fprintf(f, "  --radius-lg: 18px;\n");
    fprintf(f, "  --radius-pill: 999px;\n");
    fprintf(f, "  /* ===== Shadow tokens ===== */\n");
    fprintf(f, "  --shadow-sm: 0 1px 2px rgba(27, 26, 23, .06);\n");
    fprintf(f, "  --shadow-md: 0 10px 30px -16px rgba(27, 26, 23, .22);\n");
    fprintf(f, "  --shadow-lg: 0 34px 70px -34px rgba(27, 26, 23, .32);\n");
    fprintf(f, "}\n\n");
}

static void write_global_styles(FILE *f) {
    fprintf(f, "* {\n");
    fprintf(f, "  box-sizing: border-box;\n");
    fprintf(f, "}\n\n");
    fprintf(f, "html,\nbody {\n");
    fprintf(f, "  margin: 0;\n");
    fprintf(f, "  padding: 0;\n");
    fprintf(f, "}\n\n");
    fprintf(f, "body {\n");
    fprintf(f, "  background: var(--bg);\n");
    fprintf(f, "}\n\n");
    fprintf(f, "a {\n");
    fprintf(f, "  color: inherit;\n");
    fprintf(f, "}\n\n");
}

static void write_keyframe(FILE *f, const char *name, const char *frames[][2], int count) {
    fprintf(f, "@keyframes %s {\n", name);
    for (int i = 0; i < count; i++) {
        fprintf(f, "  %s {\n", frames[i][0]);
        fprintf(f, "    %s\n", frames[i][1]);
        fprintf(f, "  }\n");
    }
    fprintf(f, "}\n\n");
}

static void write_keyframes(FILE *f) {
    const char *verbIn[][2] = {
        {"from", "opacity: 0;\n    transform: translateY(.55em);"},
        {"to", "opacity: 1;\n    transform: none;"}
    };
    write_keyframe(f, "verbIn", verbIn, 2);

    const char *orbFloat[][2] = {
        {"0%, 100%", "transform: translateY(0);"},
        {"50%", "transform: translateY(-9px);"}
    };
    write_keyframe(f, "orbFloat", orbFloat, 2);

    const char *orbShimmer[][2] = {
        {"from", "transform: rotate(0deg);"},
        {"to", "transform: rotate(360deg);"}
    };
    write_keyframe(f, "orbShimmer", orbShimmer, 2);

    const char *stripeMove[][2] = {
        {"from", "background-position: 0 0;"},
        {"to", "background-position: 12px 0;"}
    };
    write_keyframe(f, "stripeMove", stripeMove, 2);

    const char *softGlow[][2] = {
        {"0%, 100%", "opacity: .55;"},
        {"50%", "opacity: .9;"}
    };
    write_keyframe(f, "softGlow", softGlow, 2);

    const char *auroraFlicker[][2] = {
        {"0%", "opacity: .32;"},
        {"12%", "opacity: .72;"},
        {"24%", "opacity: .4;"},
        {"38%", "opacity: .85;"},
        {"52%", "opacity: .46;"},
        {"66%", "opacity: .78;"},
        {"80%", "opacity: .5;"},
        {"100%", "opacity: .34;"}
    };
    write_keyframe(f, "auroraFlicker", auroraFlicker, 8);

    const char *auroraDrift[][2] = {
        {"0%, 100%", "transform: translateY(0) rotate(0deg) scale(1);"},
        {"50%", "transform: translateY(-6%) rotate(9deg) scale(1.09);"}
    };
    write_keyframe(f, "auroraDrift", auroraDrift, 2);

    const char *auroraHue[][2] = {
        {"from", "filter: blur(7px) hue-rotate(-22deg);"},
        {"to", "filter: blur(10px) hue-rotate(46deg);"}
    };
    write_keyframe(f, "auroraHue", auroraHue, 2);

    const char *heroKenburns[][2] = {
        {"0%", "transform: scale(1.06) translate(0, 0);"},
        {"50%", "transform: scale(1.14) translate(-2.5%, -2%);"},
        {"100%", "transform: scale(1.06) translate(0, 0);"}
    };
    write_keyframe(f, "heroKenburns", heroKenburns, 3);

    const char *cloudDrift1[][2] = {
        {"0%, 100%", "transform: translate(0, 0);"},
        {"50%", "transform: translate(10%, -6%);"}
    };
    write_keyframe(f, "cloudDrift1", cloudDrift1, 2);

    const char *cloudDrift2[][2] = {
        {"0%, 100%", "transform: translate(0, 0);"},
        {"50%", "transform: translate(-9%, 5%);"}
    };
    write_keyframe(f, "cloudDrift2", cloudDrift2, 2);

    const char *cloudDrift3[][2] = {
        {"0%, 100%", "transform: translate(0, 0);"},
        {"50%", "transform: translate(6%, 8%);"}
    };
    write_keyframe(f, "cloudDrift3", cloudDrift3, 2);

    const char *auroraSpin[][2] = {
        {"from", "transform: rotate(0deg);"},
        {"to", "transform: rotate(360deg);"}
    };
    write_keyframe(f, "auroraSpin", auroraSpin, 2);

    const char *cloudOrbit[][2] = {
        {"from", "transform: rotate(0deg);"},
        {"to", "transform: rotate(360deg);"}
    };
    write_keyframe(f, "cloudOrbit", cloudOrbit, 2);
}

static void write_selection(FILE *f) {
    fprintf(f, "::selection {\n");
    fprintf(f, "  background: var(--accent-tint);\n");
    fprintf(f, "  color: var(--ink);\n");
    fprintf(f, "}\n");
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output-file>\n", argv[0]);
        return 1;
    }

    FILE *f = fopen(argv[1], "w");
    if (!f) {
        perror("Failed to open output file");
        return 1;
    }

    fprintf(f, "/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */\n");
    fprintf(f, "/* OnboardingandProjects_canvablock.html — portiert nach css */\n");
    fprintf(f, "/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */\n");
    fprintf(f, "/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */\n\n");

    write_root_vars(f);
    write_global_styles(f);
    write_keyframes(f);
    write_selection(f);

    fclose(f);
    return 0;
}
