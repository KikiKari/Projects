#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "a2547de67230c0b531ea43c0207e0cf0192a40efc4c8a95fde3472055ffe21f9", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "python"}
# status-overview-panel.css — portiert nach python
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

"""Erzeugt das Stylesheet status-overview-panel.css aus einer Regelstruktur."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

Rule = tuple[str, tuple[tuple[str, str], ...]]
Block = tuple[Rule, ...]


def rule(selector: str, declarations: list[tuple[str, str]]) -> Rule:
    """Erzeugt eine CSS-Regel aus Selektor und Deklarationen."""
    return selector, tuple(declarations)


def build_blocks() -> list[Block]:
    """Baut die Bloecke des Stylesheets in der Reihenfolge des Originals auf."""
    return [
        (
            rule(
                ".overview-row",
                [
                    ("display", "grid"),
                    ("grid-template-columns", "24px minmax(0,1fr) 11px 22px auto"),
                    ("gap", "7px"),
                    ("align-items", "center"),
                    ("margin", "6px 0"),
                ],
            ),
            rule(
                ".overview-row input",
                [
                    ("min-width", "0"),
                    ("width", "100%"),
                ],
            ),
            rule(
                ".overview-state",
                [
                    ("width", "11px"),
                    ("height", "11px"),
                    ("border-radius", "50%"),
                    ("background", "#888"),
                ],
            ),
            rule(
                ".overview-state.online",
                [
                    ("background", "var(--good)"),
                    (
                        "box-shadow",
                        "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)",
                    ),
                ],
            ),
            rule(
                ".overview-state.offline",
                [
                    ("background", "var(--bad)"),
                    (
                        "box-shadow",
                        "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)",
                    ),
                ],
            ),
            rule(
                ".overview-state.checking",
                [
                    ("background", "var(--warn)"),
                ],
            ),
            rule(
                ".overview-state.error",
                [
                    ("background", "#e6c200"),
                ],
            ),
            rule(
                ".overview-count",
                [
                    ("font-size", "11px"),
                    ("text-align", "center"),
                    ("font-variant-numeric", "tabular-nums"),
                ],
            ),
            rule(
                ".overview-actions",
                [
                    ("display", "grid"),
                    ("grid-template-columns", "44px repeat(2,minmax(0,1fr))"),
                    ("gap", "6px"),
                    ("align-items", "stretch"),
                ],
            ),
            rule(
                ".overview-actions button",
                [
                    ("min-width", "0"),
                    ("padding", "8px 2px"),
                    ("font-size", "11px"),
                    ("white-space", "nowrap"),
                ],
            ),
        ),
        (
            rule(
                "#overview-rows",
                [
                    ("display", "flex"),
                    ("flex-direction", "column"),
                ],
            ),
            rule(
                ".monitor-settings > label:not(.option-row)",
                [
                    ("display", "block"),
                    ("margin", "12px 0"),
                ],
            ),
            rule(
                ".monitor-settings .option-row input",
                [
                    ("appearance", "auto"),
                    ("width", "13px"),
                    ("height", "13px"),
                    ("min-width", "13px"),
                    ("background", "none"),
                ],
            ),
            rule(
                ".overview-link",
                [
                    ("padding", "8px 0"),
                    ("border-bottom", "1px solid #bbb"),
                    ("overflow-wrap", "anywhere"),
                ],
            ),
            rule(
                ".overview-link p",
                [
                    ("margin", "4px 0"),
                ],
            ),
        ),
        (
            rule(
                ".overview-row .overview-retry",
                [
                    ("width", "24px"),
                    ("min-width", "24px"),
                    ("height", "26px"),
                    ("min-height", "26px"),
                    ("padding", "0"),
                    ("background-image", "var(--icon-reset)"),
                    ("background-size", "20px"),
                    ("background-position", "center"),
                    ("background-repeat", "no-repeat"),
                ],
            ),
        ),
        (
            rule(
                ".top-setting input",
                [
                    ("appearance", "auto"),
                    ("-webkit-appearance", "checkbox"),
                    ("width", "13px"),
                    ("height", "13px"),
                    ("min-width", "13px"),
                    ("background", "none"),
                ],
            ),
        ),
        (
            rule(
                ".overview-visually-hidden",
                [
                    ("position", "absolute"),
                    ("width", "1px"),
                    ("height", "1px"),
                    ("padding", "0"),
                    ("margin", "-1px"),
                    ("overflow", "hidden"),
                    ("clip", "rect(0,0,0,0)"),
                    ("white-space", "nowrap"),
                    ("border", "0"),
                ],
            ),
            rule(
                ".overview-row[hidden]",
                [
                    ("display", "none"),
                ],
            ),
        ),
    ]


def render_rule(css_rule: Rule) -> str:
    """Serialisiert eine einzelne Regel im Format des Originals."""
    selector, declarations = css_rule
    body = " ".join(f"{prop}:{value};" for prop, value in declarations)
    return f"{selector} {{ {body} }}"


def render(blocks: list[Block]) -> str:
    """Serialisiert alle Bloecke, getrennt durch Leerzeilen."""
    rendered_blocks = [
        "\n".join(render_rule(css_rule) for css_rule in block) for block in blocks
    ]
    return "\n\n".join(rendered_blocks) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Erzeugt das Stylesheet status-overview-panel.css."
    )
    parser.add_argument(
        "output",
        nargs="?",
        default="-",
        help="Zieldatei; '-' schreibt nach stdout (Standard).",
    )
    args = parser.parse_args(argv)

    stylesheet = render(build_blocks())

    if args.output == "-":
        sys.stdout.write(stylesheet)
    else:
        Path(args.output).write_text(stylesheet, encoding="utf-8")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
