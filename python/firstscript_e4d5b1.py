#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "d104d463df21cc587946793989cc84f924c05f35b3489de1c9ef8c3498f251bc", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "python"}
# firstscript.css — portiert nach python
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# -*- coding: utf-8 -*-
"""Erzeugt das Stylesheet firstscript.css und schreibt es in eine Datei.

Das Dokument wird als Folge von Kommentar- und Regelknoten aufgebaut und
danach serialisiert. Die CSS-Struktur entsteht also aus Daten und nicht aus
einer eingebetteten Zeichenkette.
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Sequence


@dataclass(frozen=True)
class Comment:
    """Ein CSS-Blockkommentar."""

    text: str


@dataclass(frozen=True)
class Rule:
    """Eine CSS-Regel: Selektor plus Deklarationen in Reihenfolge."""

    selector: str
    declarations: tuple[tuple[str, str], ...] = ()

    def __post_init__(self) -> None:
        if not self.selector.strip():
            raise ValueError("Selektor darf nicht leer sein")
        for prop, _value in self.declarations:
            if not prop.strip():
                raise ValueError(f"Eigenschaft in {self.selector!r} ist leer")


Node = Comment | Rule


def rule(selector: str, *declarations: tuple[str, str]) -> Rule:
    """Baut eine Regel aus Selektor und Paaren (Eigenschaft, Wert)."""
    return Rule(selector, tuple(declarations))


def render_declaration(prop: str, value: str) -> str:
    return f"  {prop}: {value};"


def render_rule(node: Rule) -> str:
    lines = [f"{node.selector} {{"]
    lines.extend(render_declaration(prop, value) for prop, value in node.declarations)
    lines.append("}")
    return "\n".join(lines)


def render_comment(node: Comment) -> str:
    return f"/* {node.text} */"


def render(nodes: Iterable[Node]) -> str:
    """Serialisiert die Knotenfolge zu CSS-Text."""
    blocks: list[str] = []
    for node in nodes:
        if isinstance(node, Comment):
            blocks.append(render_comment(node))
        elif isinstance(node, Rule):
            blocks.append(render_rule(node))
        else:
            raise TypeError(f"Unbekannter Knoten: {type(node).__name__}")
    return "\n\n".join(blocks) + "\n"


def build_document() -> Sequence[Node]:
    """Baut das Dokument firstscript.css als Knotenfolge auf."""
    return [
        Comment(
            'abstraction-provenance: {"artifact_sha256": '
            '"96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", '
            '"source_sha256": '
            '"4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", '
            '"target_language": "css"}'
        ),
        Comment("firstscript.html — portiert nach css"),
        Comment(
            "Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/"
            "eggdrop/firstscript.html"
        ),
        Comment(
            "auch in: OpenClaw@gateway2:skills/scripting-utils/references/"
            "eggdrop/firstscript.html"
        ),
        Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),
        rule(
            "body",
            ("margin", "0"),
            ("padding", "0"),
            ("font-family", "sans-serif"),
        ),
        rule(
            ".header-wrapper",
            ("role", "banner"),
        ),
        rule(
            ".header",
            ("display", "flex"),
            ("justify-content", "space-between"),
            ("align-items", "center"),
            ("padding", "10px"),
        ),
        rule(
            ".headertitle a",
            ("text-decoration", "none"),
            ("color", "inherit"),
        ),
        rule(
            ".rel",
            ("role", "navigation"),
            ("aria-label", "related navigation"),
        ),
        rule(
            ".content-wrapper",
            ("display", "flex"),
        ),
        rule(
            ".content",
            ("display", "flex"),
        ),
        rule(
            ".sidebar",
            ("width", "250px"),
            ("padding", "20px"),
        ),
        rule(
            ".sidebar h3",
            ("margin-top", "1.5em"),
        ),
        rule(
            ".sidebar ul",
            ("list-style-type", "none"),
            ("padding-left", "0"),
        ),
        rule(
            ".sidebar li",
            ("margin-bottom", "5px"),
        ),
        rule(
            ".sidebar .toctree-l1 a",
            ("text-decoration", "none"),
        ),
        rule(
            ".sidebar .toctree-l1.current a",
            ("font-weight", "bold"),
        ),
        rule(
            ".sidebar .caption",
            ("role", "heading"),
            ("font-weight", "bold"),
            ("margin-top", "20px"),
        ),
        rule(
            ".search",
            ("margin-top", "10px"),
        ),
        rule(
            '.search input[type="text"]',
            ("width", "100%"),
            ("box-sizing", "border-box"),
        ),
        rule(
            ".document",
            ("flex-grow", "1"),
            ("padding", "20px"),
        ),
        rule(
            ".documentwrapper",
            ("display", "flex"),
        ),
        rule(
            ".bodywrapper",
            ("flex-grow", "1"),
        ),
        rule(
            ".body",
            ("role", "main"),
        ),
        rule(
            ".section",
            ("margin-bottom", "30px"),
        ),
        rule(
            ".section h1",
            ("border-bottom", "1px solid #ccc"),
            ("padding-bottom", "10px"),
        ),
        rule(
            ".highlight-default",
            ("background-color", "#f5f5f5"),
            ("padding", "10px"),
            ("overflow-x", "auto"),
        ),
        rule(
            ".highlight pre",
            ("margin", "0"),
            ("white-space", "pre"),
        ),
        rule(
            ".footer-wrapper",
            ("clear", "both"),
        ),
        rule(
            ".footer",
            ("display", "flex"),
            ("justify-content", "space-between"),
            ("align-items", "center"),
            ("padding", "10px"),
            ("border-top", "1px solid #ccc"),
        ),
        rule(
            ".footer .left",
            ("flex", "1"),
        ),
        rule(
            ".footer .right",
            ("flex", "1"),
            ("text-align", "right"),
        ),
        rule(
            ".clearer",
            ("clear", "both"),
        ),
    ]


def parse_args(argv: Sequence[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Erzeugt das Stylesheet firstscript.css."
    )
    parser.add_argument(
        "ziel",
        nargs="?",
        type=Path,
        default=Path("firstscript.css"),
        help="Zieldatei (Standard: firstscript.css)",
    )
    return parser.parse_args(argv)


def main(argv: Sequence[str] | None = None) -> int:
    args = parse_args(argv)
    css = render(build_document())
    args.ziel.write_text(css, encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
