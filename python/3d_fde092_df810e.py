#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "63b62b1d54a2cc91a0b4633c193e1c7cfcc6e4f9dfb3009373802e55b2dcc63e", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "python"}
# 3d_fde092.css — portiert nach python
# Quelle: css, Projects@abstractions:css/3d_fde092.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

"""Erzeugt das Stylesheet 3d_fde092.css.

Das Dokument wird strukturell aufgebaut (Kommentare, Regeln, Deklarationen,
At-Rules) und ueber den Parameter --out in eine Datei geschrieben.
"""

from __future__ import annotations

import argparse
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence, Union

INDENT = "  "

PROVENANCE = (
    'abstraction-provenance: {"artifact_sha256": '
    '"2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", '
    '"source_sha256": '
    '"fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", '
    '"target_language": "css"}'
)


@dataclass
class Comment:
    """Ein /* ... */ -Kommentar."""

    text: str

    def render(self, level: int = 0) -> str:
        return f"{INDENT * level}/* {self.text} */"


@dataclass
class Declaration:
    """Eine einzelne Eigenschaft: Wert; -Zeile."""

    prop: str
    value: str

    def render(self, level: int = 0) -> str:
        return f"{INDENT * level}{self.prop}: {self.value};"


@dataclass
class Rule:
    """Ein Regelblock mit Selektorliste und Deklarationen."""

    selectors: Sequence[str]
    declarations: Sequence[Declaration] = field(default_factory=list)
    children: Sequence["Node"] = field(default_factory=list)

    def render(self, level: int = 0) -> str:
        pad = INDENT * level
        lines = [f"{pad}{', '.join(self.selectors)}{{"]
        for decl in self.declarations:
            lines.append(decl.render(level + 1))
        for child in self.children:
            lines.append(child.render(level + 1))
        lines.append(f"{pad}}}")
        return "\n".join(lines)


@dataclass
class AtRule:
    """Eine At-Rule wie @media, optional mit eigenem Block."""

    name: str
    prelude: str = ""
    declarations: Sequence[Declaration] = field(default_factory=list)
    children: Sequence["Node"] = field(default_factory=list)

    def render(self, level: int = 0) -> str:
        pad = INDENT * level
        head = f"{pad}@{self.name}"
        if self.prelude:
            head += f" {self.prelude}"
        head += "{"
        lines = [head]
        for decl in self.declarations:
            lines.append(decl.render(level + 1))
        for child in self.children:
            lines.append(child.render(level + 1))
        lines.append(f"{pad}}}")
        return "\n".join(lines)


Node = Union[Comment, Rule, AtRule]


@dataclass
class Stylesheet:
    """Die Gesamtheit aller Knoten des Stylesheets."""

    nodes: Sequence[Node] = field(default_factory=list)

    def render(self) -> str:
        return "\n".join(node.render(0) for node in self.nodes) + "\n"


def build_stylesheet() -> Stylesheet:
    """Baut das Dokument 3d_fde092.css aus seinen Bestandteilen auf."""

    return Stylesheet(
        [
            Comment(PROVENANCE),
            Comment("3d.html — portiert nach css"),
            Comment("Quelle: html, Projects@secret-vault-public:public/3d.html"),
            Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),
            Rule(
                [":root"],
                [
                    Declaration("--bg", "#fbfaf7"),
                    Declaration("--panel", "#fff"),
                    Declaration("--line", "#e6e3dc"),
                    Declaration("--text", "#16191d"),
                    Declaration("--muted", "#5f6773"),
                    Declaration("--ac", "#5b5bd6"),
                    Declaration("--buehne", "#0e1420"),
                    Declaration("--buehne-line", "#1d2739"),
                    Declaration("color-scheme", "light"),
                ],
            ),
            AtRule(
                "media",
                "(prefers-color-scheme: dark)",
                children=[
                    Rule(
                        [":root"],
                        [
                            Declaration("--bg", "#0f1115"),
                            Declaration("--panel", "#171a21"),
                            Declaration("--line", "#262b36"),
                            Declaration("--text", "#f2f4f8"),
                            Declaration("--muted", "#9aa3b2"),
                            Declaration("color-scheme", "dark"),
                        ],
                    ),
                ],
            ),
            Rule(["*"], [Declaration("box-sizing", "border-box")]),
            Rule(
                ["body"],
                [
                    Declaration("margin", "0"),
                    Declaration("background", "var(--bg)"),
                    Declaration("color", "var(--text)"),
                    Declaration(
                        "font",
                        '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",'
                        "Roboto,sans-serif",
                    ),
                ],
            ),
            Rule(
                [".wrap"],
                [
                    Declaration("max-width", "1240px"),
                    Declaration("margin", "0 auto"),
                    Declaration("padding", "34px 22px 60px"),
                ],
            ),
            Rule(
                [".technik"],
                [
                    Declaration("font-size", "12px"),
                    Declaration("font-weight", "700"),
                    Declaration("letter-spacing", ".1em"),
                    Declaration("text-transform", "uppercase"),
                    Declaration("color", "var(--ac)"),
                    Declaration("margin", "0 0 10px"),
                ],
            ),
            Rule(
                ["h1"],
                [
                    Declaration("font-size", "clamp(30px,5vw,52px)"),
                    Declaration("line-height", "1.05"),
                    Declaration("margin", "0 0 14px"),
                    Declaration("letter-spacing", "-.03em"),
                ],
            ),
            Rule(
                [".lede"],
                [
                    Declaration("font-size", "16.5px"),
                    Declaration("color", "var(--muted)"),
                    Declaration("max-width", "62ch"),
                    Declaration("margin", "0 0 26px"),
                ],
            ),
            Rule(
                [".raster"],
                [
                    Declaration("display", "grid"),
                    Declaration(
                        "grid-template-columns", "minmax(0,1fr) 288px"
                    ),
                    Declaration("gap", "18px"),
                    Declaration("align-items", "start"),
                ],
            ),
            AtRule(
                "media",
                "(max-width:880px)",
                children=[
                    Rule(
                        [".raster"],
                        [Declaration("grid-template-columns", "1fr")],
                    ),
                ],
            ),
            Rule(
                [".buehne"],
                [
                    Declaration("position", "relative"),
                    Declaration("background", "var(--buehne)"),
                    Declaration("border-radius", "14px"),
                    Declaration("overflow", "hidden"),
                    Declaration("min-height", "520px"),
                    Declaration("aspect-ratio", "16/11"),
                ],
            ),
            Rule(
                [".buehne canvas"],
                [
                    Declaration("display", "block"),
                    Declaration("width", "100%"),
                    Declaration("height", "100%"),
                ],
            ),
            Rule(
                [".knoepfe"],
                [
                    Declaration("position", "absolute"),
                    Declaration("top", "14px"),
                    Declaration("right", "14px"),
                    Declaration("display", "flex"),
                    Declaration("gap", "8px"),
                    Declaration("z-index", "2"),
                ],
            ),
            Rule(
                ["button"],
                [
                    Declaration("font", "inherit"),
                    Declaration("font-size", "14px"),
                    Declaration("font-weight", "650"),
                    Declaration("padding", "9px 14px"),
                    Declaration("border-radius", "9px"),
                    Declaration("border", "1px solid var(--line)"),
                    Declaration("background", "var(--panel)"),
                    Declaration("color", "var(--text)"),
                    Declaration("cursor", "pointer"),
                ],
            ),
            Rule(
                ["button:hover"],
                [Declaration("border-color", "var(--ac)")],
            ),
            Rule(
                ['button[aria-pressed="true"]'],
                [
                    Declaration("background", "var(--ac)"),
                    Declaration("border-color", "var(--ac)"),
                    Declaration("color", "#fff"),
                ],
            ),
            Rule(
                [".karte"],
                [
                    Declaration("background", "var(--panel)"),
                    Declaration("border", "1px solid var(--line)"),
                    Declaration("border-radius", "14px"),
                    Declaration("padding", "20px"),
                ],
            ),
            Rule(
                [".karte h2"],
                [
                    Declaration("font-size", "11px"),
                    Declaration("font-weight", "700"),
                    Declaration("letter-spacing", ".09em"),
                    Declaration("text-transform", "uppercase"),
                    Declaration("color", "var(--muted)"),
                    Declaration("margin", "0 0 12px"),
                ],
            ),
            Rule(
                [".karte h3"],
                [
                    Declaration("font-size", "23px"),
                    Declaration("margin", "0 0 4px"),
                    Declaration("letter-spacing", "-.02em"),
                ],
            ),
            Rule(
                [".karte .sub"],
                [
                    Declaration("color", "var(--muted)"),
                    Declaration("margin", "0 0 18px"),
                    Declaration("font-size", "14.5px"),
                ],
            ),
            Rule(
                [".feld"],
                [
                    Declaration("border-top", "1px solid var(--line)"),
                    Declaration("padding", "12px 0 0"),
                    Declaration("margin", "0 0 12px"),
                ],
            ),
            Rule(
                [".feld dt"],
                [
                    Declaration("font-size", "11px"),
                    Declaration("font-weight", "700"),
                    Declaration("letter-spacing", ".08em"),
                    Declaration("text-transform", "uppercase"),
                    Declaration("color", "var(--muted)"),
                    Declaration("margin", "0 0 3px"),
                ],
            ),
            Rule(
                [".feld dd"],
                [
                    Declaration("margin", "0"),
                    Declaration("font-weight", "650"),
                ],
            ),
            Rule(
                [".blaettern"],
                [
                    Declaration("display", "flex"),
                    Declaration("gap", "8px"),
                    Declaration("margin-top", "16px"),
                ],
            ),
            Rule(
                [".blaettern button"],
                [
                    Declaration("flex", "1"),
                    Declaration("text-align", "center"),
                    Declaration("line-height", "1.25"),
                    Declaration("padding", "11px 8px"),
                ],
            ),
            Rule(
                [".legende"],
                [
                    Declaration("display", "flex"),
                    Declaration("gap", "22px"),
                    Declaration("flex-wrap", "wrap"),
                    Declaration("margin", "16px 0 0"),
                    Declaration("font-size", "13.5px"),
                    Declaration("color", "var(--muted)"),
                ],
            ),
            Rule(
                [".legende span"],
                [
                    Declaration("display", "inline-flex"),
                    Declaration("align-items", "center"),
                    Declaration("gap", "9px"),
                ],
            ),
            Rule(
                [".strich"],
                [
                    Declaration("width", "30px"),
                    Declaration("height", "0"),
                    Declaration("border-top-width", "3px"),
                    Declaration("border-top-style", "solid"),
                    Declaration("display", "inline-block"),
                ],
            ),
            Rule(
                [".fuss"],
                [
                    Declaration("margin", "14px 0 0"),
                    Declaration("font-size", "13px"),
                    Declaration("color", "var(--muted)"),
                    Declaration("max-width", "80ch"),
                ],
            ),
            Rule(
                [".fehler"],
                [
                    Declaration("padding", "40px"),
                    Declaration("text-align", "center"),
                    Declaration("color", "var(--muted)"),
                ],
            ),
            Rule(["a"], [Declaration("color", "var(--ac)")]),
        ]
    )


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Erzeugt das Stylesheet 3d_fde092.css."
    )
    parser.add_argument(
        "-o",
        "--out",
        default="3d_fde092.css",
        help="Zieldatei (Standard: 3d_fde092.css)",
    )
    parser.add_argument(
        "--stdout",
        action="store_true",
        help="Ausgabe zusaetzlich auf die Standardausgabe schreiben",
    )
    args = parser.parse_args(argv)

    css = build_stylesheet().render()

    target = Path(args.out)
    if target.parent and str(target.parent) not in ("", "."):
        target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(css, encoding="utf-8")

    if args.stdout:
        sys.stdout.write(css)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
