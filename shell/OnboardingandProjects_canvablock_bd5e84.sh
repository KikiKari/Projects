#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "aa94021052c34d769de541efc61a28113bf5828830d02fc651881e2f4b0a8828", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "shell"}
# OnboardingandProjects_canvablock.css — portiert nach shell
# Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
# Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Generate OnboardingandProjects_canvablock.css
# Usage: ./generate_css.sh <output_file>

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <output_file>" >&2
    exit 1
fi

output_file="$1"

# Color tokens
declare -A colors=(
    [bg]="#FAF8F4"
    [surface]="#FFFFFF"
    [surface-2]="#F1EEE7"
    [ink]="#1B1A17"
    [ink-2]="#3C3A34"
    [muted]="#6E6A61"
    [line]="#E5E1D8"
    [line-strong]="#D4CFC3"
    [accent]="#A8542F"
    [accent-press]="#8E4526"
    [accent-tint]="#F1E5DD"
    [on-accent]="#FFFFFF"
    [accent-2]="#2E7D7B"
    [accent-2-press]="#225E5B"
    [accent-3]="#C77D2E"
    [footer-bg]="#191815"
    [footer-fg]="#EFEAE0"
    [footer-muted]="#9A958A"
)

# Font tokens
declare -A fonts=(
    [display]="'Newsreader', Georgia, 'Times New Roman', serif"
    [sans]="'Hanken Grotesk', system-ui, -apple-system, sans-serif"
    [mono]="'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace"
)

# Radius tokens
declare -A radius=(
    [sm]="6px"
    [md]="10px"
    [lg]="18px"
    [pill]="999px"
)

# Shadow tokens
declare -A shadows=(
    [sm]="0 1px 2px rgba(27, 26, 23, .06)"
    [md]="0 10px 30px -16px rgba(27, 26, 23, .22)"
    [lg]="0 34px 70px -34px rgba(27, 26, 23, .32)"
)

# Keyframes definitions
declare -A keyframes=(
    [verbIn]="from { opacity: 0; transform: translateY(.55em); } to { opacity: 1; transform: none; }"
    [orbFloat]="0%, 100% { transform: translateY(0); } 50% { transform: translateY(-9px); }"
    [orbShimmer]="from { transform: rotate(0deg); } to { transform: rotate(360deg); }"
    [stripeMove]="from { background-position: 0 0; } to { background-position: 12px 0; }"
    [softGlow]="0%, 100% { opacity: .55; } 50% { opacity: .9; }"
    [auroraFlicker]="0% { opacity: .32; } 12% { opacity: .72; } 24% { opacity: .4; } 38% { opacity: .85; } 52% { opacity: .46; } 66% { opacity: .78; } 80% { opacity: .5; } 100% { opacity: .34; }"
    [auroraDrift]="0%, 100% { transform: translateY(0) rotate(0deg) scale(1); } 50% { transform: translateY(-6%) rotate(9deg) scale(1.09); }"
    [auroraHue]="from { filter: blur(7px) hue-rotate(-22deg); } to { filter: blur(10px) hue-rotate(46deg); }"
    [heroKenburns]="0% { transform: scale(1.06) translate(0, 0); } 50% { transform: scale(1.14) translate(-2.5%, -2%); } 100% { transform: scale(1.06) translate(0, 0); }"
    [cloudDrift1]="0%, 100% { transform: translate(0, 0); } 50% { transform: translate(10%, -6%); }"
    [cloudDrift2]="0%, 100% { transform: translate(0, 0); } 50% { transform: translate(-9%, 5%); }"
    [cloudDrift3]="0%, 100% { transform: translate(0, 0); } 50% { transform: translate(6%, 8%); }"
    [auroraSpin]="from { transform: rotate(0deg); } to { transform: rotate(360deg); }"
    [cloudOrbit]="from { transform: rotate(0deg); } to { transform: rotate(360deg); }"
)

# Write CSS to output file
{
    echo "/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */"
    echo "/* OnboardingandProjects_canvablock.html — portiert nach css */"
    echo "/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */"
    echo "/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */"
    echo ""
    echo ":root {"
    echo "  /* ===== Color tokens ===== */"
    for key in bg surface surface-2 ink ink-2 muted line line-strong accent accent-press accent-tint on-accent accent-2 accent-2-press accent-3 footer-bg footer-fg footer-muted; do
        echo "  --${key}: ${colors[$key]};"
    done
    echo "  /* ===== Type tokens ===== */"
    for key in display sans mono; do
        echo "  --font-${key}: ${fonts[$key]};"
    done
    echo "  /* ===== Radius tokens ===== */"
    for key in sm md lg pill; do
        echo "  --radius-${key}: ${radius[$key]};"
    done
    echo "  /* ===== Shadow tokens ===== */"
    for key in sm md lg; do
        echo "  --shadow-${key}: ${shadows[$key]};"
    done
    echo "}"
    echo ""
    echo "* {"
    echo "  box-sizing: border-box;"
    echo "}"
    echo ""
    echo "html,"
    echo "body {"
    echo "  margin: 0;"
    echo "  padding: 0;"
    echo "}"
    echo ""
    echo "body {"
    echo "  background: var(--bg);"
    echo "}"
    echo ""
    echo "a {"
    echo "  color: inherit;"
    echo "}"
    echo ""
    for name in "${!keyframes[@]}"; do
        echo "@keyframes ${name} {"
        echo "  ${keyframes[$name]}"
        echo "}"
        echo ""
    done
    echo "::selection {"
    echo "  background: var(--accent-tint);"
    echo "  color: var(--ink);"
    echo "}"
} > "$output_file"
