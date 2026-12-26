#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "73e98d48971b0baa388afd099e81dbc43e7437da10c2d9773d108a867ecf8c92", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "ruby"}
# OnboardingandProjects_canvablock.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

# Portierung von OnboardingandProjects_canvablock.css nach Ruby
# Erzeugt die CSS-Datei durch strukturierte Generierung

def generate_css
  <<~CSS
    /* abstraction-provenance: {"artifact_sha256": "780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d", "source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "css"} */
    /* OnboardingandProjects_canvablock.html — portiert nach css */
    /* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */
    /* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */

    :root {
      /* ===== Color tokens ===== */
      --bg: #FAF8F4;
      --surface: #FFFFFF;
      --surface-2: #F1EEE7;
      --ink: #1B1A17;
      --ink-2: #3C3A34;
      --muted: #6E6A61;
      --line: #E5E1D8;
      --line-strong: #D4CFC3;
      --accent: #A8542F;
      --accent-press: #8E4526;
      --accent-tint: #F1E5DD;
      --on-accent: #FFFFFF;
      --accent-2: #2E7D7B;
      --accent-2-press: #225E5B;
      --accent-3: #C77D2E;
      --footer-bg: #191815;
      --footer-fg: #EFEAE0;
      --footer-muted: #9A958A;
      /* ===== Type tokens ===== */
      --font-display: 'Newsreader', Georgia, 'Times New Roman', serif;
      --font-sans: 'Hanken Grotesk', system-ui, -apple-system, sans-serif;
      --font-mono: 'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace;
      /* ===== Radius tokens ===== */
      --radius-sm: 6px;
      --radius-md: 10px;
      --radius-lg: 18px;
      --radius-pill: 999px;
      /* ===== Shadow tokens ===== */
      --shadow-sm: 0 1px 2px rgba(27, 26, 23, .06);
      --shadow-md: 0 10px 30px -16px rgba(27, 26, 23, .22);
      --shadow-lg: 0 34px 70px -34px rgba(27, 26, 23, .32);
    }

    * {
      box-sizing: border-box;
    }

    html,
    body {
      margin: 0;
      padding: 0;
    }

    body {
      background: var(--bg);
    }

    a {
      color: inherit;
    }

    @keyframes verbIn {
      from {
        opacity: 0;
        transform: translateY(.55em);
      }
      to {
        opacity: 1;
        transform: none;
      }
    }

    @keyframes orbFloat {
      0%,
      100% {
        transform: translateY(0);
      }
      50% {
        transform: translateY(-9px);
      }
    }

    @keyframes orbShimmer {
      from {
        transform: rotate(0deg);
      }
      to {
        transform: rotate(360deg);
      }
    }

    @keyframes stripeMove {
      from {
        background-position: 0 0;
      }
      to {
        background-position: 12px 0;
      }
    }

    @keyframes softGlow {
      0%,
      100% {
        opacity: .55;
      }
      50% {
        opacity: .9;
      }
    }

    @keyframes auroraFlicker {
      0% {
        opacity: .32;
      }
      12% {
        opacity: .72;
      }
      24% {
        opacity: .4;
      }
      38% {
        opacity: .85;
      }
      52% {
        opacity: .46;
      }
      66% {
        opacity: .78;
      }
      80% {
        opacity: .5;
      }
      100% {
        opacity: .34;
      }
    }

    @keyframes auroraDrift {
      0%,
      100% {
        transform: translateY(0) rotate(0deg) scale(1);
      }
      50% {
        transform: translateY(-6%) rotate(9deg) scale(1.09);
      }
    }

    @keyframes auroraHue {
      from {
        filter: blur(7px) hue-rotate(-22deg);
      }
      to {
        filter: blur(10px) hue-rotate(46deg);
      }
    }

    @keyframes heroKenburns {
      0% {
        transform: scale(1.06) translate(0, 0);
      }
      50% {
        transform: scale(1.14) translate(-2.5%, -2%);
      }
      100% {
        transform: scale(1.06) translate(0, 0);
      }
    }

    @keyframes cloudDrift1 {
      0%,
      100% {
        transform: translate(0, 0);
      }
      50% {
        transform: translate(10%, -6%);
      }
    }

    @keyframes cloudDrift2 {
      0%,
      100% {
        transform: translate(0, 0);
      }
      50% {
        transform: translate(-9%, 5%);
      }
    }

    @keyframes cloudDrift3 {
      0%,
      100% {
        transform: translate(0, 0);
      }
      50% {
        transform: translate(6%, 8%);
      }
    }

    @keyframes auroraSpin {
      from {
        transform: rotate(0deg);
      }
      to {
        transform: rotate(360deg);
      }
    }

    @keyframes cloudOrbit {
      from {
        transform: rotate(0deg);
      }
      to {
        transform: rotate(360deg);
      }
    }

    ::selection {
      background: var(--accent-tint);
      color: var(--ink);
    }
  CSS
end

# Hauptprogramm
if ARGV.length < 1
  warn "Usage: #{$0} <output_file.css>"
  exit 1
end

output_file = ARGV[0]
File.write(output_file, generate_css)
puts "CSS-Datei erfolgreich nach #{output_file} geschrieben."
