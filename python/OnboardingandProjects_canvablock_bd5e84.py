#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "887ae1ecbaf0ef4ad97a2d2e694dfd27f3339e22118facd779aaf33af0415331", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "python"}
# OnboardingandProjects_canvablock.css — portiert nach python
# Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

"""Erzeugt die CSS-Datei OnboardingandProjects_canvablock.css.

Die Struktur (Tokens, Basisregeln, Keyframes) wird als Daten modelliert und
daraus das Stylesheet gerendert. Der Zielpfad wird als Parameter uebergeben.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Iterable, Sequence

HEADER = "\n".join(
    (
        '/* abstraction-provenance: {"artifact_sha256": "780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d", '
        '"source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "css"} */',
        "/* OnboardingandProjects_canvablock.html — portiert nach css */",
        "/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */",
        "/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */",
    )
)

# (Gruppenname, ((Tokenname, Wert), ...))
TOKEN_GROUPS: Sequence[tuple[str, Sequence[tuple[str, str]]]] = (
    (
        "Color tokens",
        (
            ("bg", "#FAF8F4"),
            ("surface", "#FFFFFF"),
            ("surface-2", "#F1EEE7"),
            ("ink", "#1B1A17"),
            ("ink-2", "#3C3A34"),
            ("muted", "#6E6A61"),
            ("line", "#E5E1D8"),
            ("line-strong", "#D4CFC3"),
            ("accent", "#A8542F"),
            ("accent-press", "#8E4526"),
            ("accent-tint", "#F1E5DD"),
            ("on-accent", "#FFFFFF"),
            ("accent-2", "#2E7D7B"),
            ("accent-2-press", "#225E5B"),
            ("accent-3", "#C77D2E"),
            ("footer-bg", "#191815"),
            ("footer-fg", "#EFEAE0"),
            ("footer-muted", "#9A958A"),
        ),
    ),
    (
        "Type tokens",
        (
            ("font-display", "'Newsreader', Georgia, 'Times New Roman', serif"),
            ("font-sans", "'Hanken Grotesk', system-ui, -apple-system, sans-serif"),
            ("font-mono", "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace"),
        ),
    ),
    (
        "Radius tokens",
        (
            ("radius-sm", "6px"),
            ("radius-md", "10px"),
            ("radius-lg", "18px"),
            ("radius-pill", "999px"),
        ),
    ),
    (
        "Shadow tokens",
        (
            ("shadow-sm", "0 1px 2px rgba(27, 26, 23, .06)"),
            ("shadow-md", "0 10px 30px -16px rgba(27, 26, 23, .22)"),
            ("shadow-lg", "0 34px 70px -34px rgba(27, 26, 23, .32)"),
        ),
    ),
)

# (Selektor, ((Eigenschaft, Wert), ...))
BASE_RULES: Sequence[tuple[str, Sequence[tuple[str, str]]]] = (
    ("*", (("box-sizing", "border-box"),)),
    ("html,\nbody", (("margin", "0"), ("padding", "0"))),
    ("body", (("background", "var(--bg)"),)),
    ("a", (("color", "inherit"),)),
)

# (Name, ((Selektoren, ((Eigenschaft, Wert), ...)), ...))
KEYFRAMES: Sequence[tuple[str, Sequence[tuple[Sequence[str], Sequence[tuple[str, str]]]]]] = (
    (
        "verbIn",
        (
            (
                ("from",),
                (("opacity", "0"), ("transform", "translateY(.55em)")),
            ),
            (
                ("to",),
                (("opacity", "1"), ("transform", "none")),
            ),
        ),
    ),
    (
        "orbFloat",
        (
            (
                ("0%", "100%"),
                (("transform", "translateY(0)"),),
            ),
            (
                ("50%",),
                (("transform", "translateY(-9px)"),),
            ),
        ),
    ),
    (
        "orbShimmer",
        (
            (("from",), (("transform", "rotate(0deg)"),)),
            (("to",), (("transform", "rotate(360deg)"),)),
        ),
    ),
    (
        "stripeMove",
        (
            (("from",), (("background-position", "0 0"),)),
            (("to",), (("background-position", "12px 0"),)),
        ),
    ),
    (
        "softGlow",
        (
            (("0%", "100%"), (("opacity", ".55"),)),
            (("50%",), (("opacity", ".9"),)),
        ),
    ),
    (
        "auroraFlicker",
        (
            (("0%",), (("opacity", ".32"),)),
            (("12%",), (("opacity", ".72"),)),
            (("24%",), (("opacity", ".4"),)),
            (("38%",), (("opacity", ".85"),)),
            (("52%",), (("opacity", ".46"),)),
            (("66%",), (("opacity", ".78"),)),
            (("80%",), (("opacity", ".5"),)),
            (("100%",), (("opacity", ".34"),)),
        ),
    ),
    (
        "auroraDrift",
        (
            (
                ("0%", "100%"),
                (("transform", "translateY(0) rotate(0deg) scale(1)"),),
            ),
            (
                ("50%",),
                (("transform", "translateY(-6%) rotate(9deg) scale(1.09)"),),
            ),
        ),
    ),
    (
        "auroraHue",
        (
            (("from",), (("filter", "blur(7px) hue-rotate(-22deg)"),)),
            (("to",), (("filter", "blur(10px) hue-rotate(46deg)"),)),
        ),
    ),
    (
        "heroKenburns",
        (
            (("0%",), (("transform", "scale(1.06) translate(0, 0)"),)),
            (("50%",), (("transform", "scale(1.14) translate(-2.5%, -2%)"),)),
            (("100%",), (("transform", "scale(1.06) translate(0, 0)"),)),
        ),
    ),
    (
        "cloudDrift1",
        (
            (("0%", "100%"), (("transform", "translate(0, 0)"),)),
            (("50%",), (("transform", "translate(10%, -6%)"),)),
        ),
    ),
    (
        "cloudDrift2",
        (
            (("0%", "100%"), (("transform", "translate(0, 0)"),)),
            (("50%",), (("transform", "translate(-9%, 5%)"),)),
        ),
    ),
    (
        "cloudDrift3",
        (
            (("0%", "100%"), (("transform", "translate(0, 0)"),)),
            (("50%",), (("transform", "translate(6%, 8%)"),)),
        ),
    ),
    (
        "auroraSpin",
        (
            (("from",), (("transform", "rotate(0deg)"),)),
            (("to",), (("transform", "rotate(360deg)"),)),
        ),
    ),
    (
        "cloudOrbit",
        (
            (("from",), (("transform", "rotate(0deg)"),)),
            (("to",), (("transform", "rotate(360deg)"),)),
        ),
    ),
)

SELECTION_RULE: tuple[str, Sequence[tuple[str, str]]] = (
    "::selection",
    (("background", "var(--accent-tint)"), ("color", "var(--ink)")),
)


def render_declarations(
    declarations: Iterable[tuple[str, str]], indent: str
) -> list[str]:
    """Rendert Deklarationen als Zeilen mit der angegebenen Einrueckung."""
    return [f"{indent}{prop}: {value};" for prop, value in declarations]


def render_root(
    groups: Sequence[tuple[str, Sequence[tuple[str, str]]]]
) -> str:
    """Rendert den :root-Block mit allen Token-Gruppen."""
    lines = [":root {"]
    for group_name, tokens in groups:
        lines.append(f"  /* ===== {group_name} ===== */")
        for name, value in tokens:
            lines.append(f"  --{name}: {value};")
    lines.append("}")
    return "\n".join(lines)


def render_rule(selector: str, declarations: Sequence[tuple[str, str]]) -> str:
    """Rendert eine gewoehnliche Regel."""
    lines = [f"{selector} {{"]
    lines.extend(render_declarations(declarations, "  "))
    lines.append("}")
    return "\n".join(lines)


def render_keyframes(
    name: str,
    steps: Sequence[tuple[Sequence[str], Sequence[tuple[str, str]]]],
) -> str:
    """Rendert einen @keyframes-Block."""
    lines = [f"@keyframes {name} {{"]
    for selectors, declarations in steps:
        lines.append("  " + ",\n  ".join(selectors) + " {")
        lines.extend(render_declarations(declarations, "    "))
        lines.append("  }")
    lines.append("}")
    return "\n".join(lines)


def build_css() -> str:
    """Baut das vollstaendige Stylesheet als Zeichenkette."""
    blocks: list[str] = [HEADER, render_root(TOKEN_GROUPS)]
    blocks.extend(render_rule(selector, decls) for selector, decls in BASE_RULES)
    blocks.extend(render_keyframes(name, steps) for name, steps in KEYFRAMES)
    blocks.append(render_rule(*SELECTION_RULE))
    return "\n\n".join(blocks) + "\n"


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Erzeugt die CSS-Datei OnboardingandProjects_canvablock.css."
    )
    parser.add_argument(
        "ziel",
        nargs="?",
        default="OnboardingandProjects_canvablock.css",
        help="Pfad der zu schreibenden CSS-Datei (Standard: OnboardingandProjects_canvablock.css)",
    )
    args = parser.parse_args(argv)

    pfad = Path(args.ziel)
    if pfad.parent != Path("") and not pfad.parent.exists():
        pfad.parent.mkdir(parents=True, exist_ok=True)
    pfad.write_text(build_css(), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
