#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "c824f41154d5f607f7c2eb2cfc04c410de352397588f94c932cd518272685326", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "python"}
# index.css — portiert nach python
# Quelle: css, Projects@abstractions:css/index.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

"""Erzeugt die Datei index.css (Stylesheet der Eggdrop-Referenzseite).

Das Dokument wird nicht als fertige Zeichenkette eingebettet, sondern aus
Bausteinen (Kommentar, Regel, Deklaration, Media-Block) zusammengesetzt und
anschliessend serialisiert. Der Zieldateiname wird als Parameter uebergeben.
"""

from __future__ import annotations

import argparse
import sys
from collections.abc import Sequence
from dataclasses import dataclass, field
from pathlib import Path

INDENT = "  "


@dataclass(frozen=True)
class Declaration:
    """Eine einzelne CSS-Deklaration (Eigenschaft: Wert)."""

    prop: str
    value: str

    def render(self, level: int) -> str:
        return f"{INDENT * level}{self.prop}: {self.value};"


def decls(*flat: str) -> list[Declaration]:
    """Baut Deklarationen aus einer flachen Folge von Eigenschaft/Wert-Paaren."""
    if len(flat) % 2 != 0:
        raise ValueError("Deklarationen brauchen Paare aus Eigenschaft und Wert")
    return [Declaration(flat[i], flat[i + 1]) for i in range(0, len(flat), 2)]


@dataclass(frozen=True)
class Comment:
    """Ein oder mehrere aufeinanderfolgende CSS-Kommentare."""

    lines: tuple[str, ...]

    def render(self, level: int) -> str:
        pad = INDENT * level
        return "\n".join(f"{pad}/* {line} */" for line in self.lines)


def comment(*lines: str) -> Comment:
    return Comment(tuple(lines))


@dataclass(frozen=True)
class Rule:
    """Ein Regelblock aus einem oder mehreren Selektoren."""

    selectors: tuple[str, ...]
    declarations: tuple[Declaration, ...]
    multiline_selectors: bool = False

    def render(self, level: int) -> str:
        pad = INDENT * level
        if self.multiline_selectors:
            head = ",\n".join(f"{pad}{sel}" for sel in self.selectors) + " {"
        else:
            head = f"{pad}{', '.join(self.selectors)} {{"
        body = [d.render(level + 1) for d in self.declarations]
        return "\n".join([head, *body, f"{pad}}}"])


def rule(
    selectors: Sequence[str],
    *flat: str,
    multiline: bool = False,
) -> Rule:
    return Rule(tuple(selectors), tuple(decls(*flat)), multiline)


@dataclass(frozen=True)
class MediaBlock:
    """Ein @media-Block mit verschachtelten Regeln."""

    condition: str
    rules: tuple[Rule, ...]

    def render(self, level: int) -> str:
        pad = INDENT * level
        inner = "\n\n".join(r.render(level + 1) for r in self.rules)
        return f"{pad}@media {self.condition} {{\n{inner}\n{pad}}}"


Block = Comment | Rule | MediaBlock


@dataclass
class Stylesheet:
    """Geordnete Sammlung von Bloecken, die als CSS serialisiert wird."""

    blocks: list[Block] = field(default_factory=list)

    def add(self, *blocks: Block) -> Stylesheet:
        self.blocks.extend(blocks)
        return self

    def render(self) -> str:
        return "\n\n".join(block.render(0) for block in self.blocks) + "\n"


def build_stylesheet() -> Stylesheet:
    sheet = Stylesheet()

    # Kopfkommentare: Herkunft und Erzeugungsmetadaten
    sheet.add(
        comment(
            'abstraction-provenance: {"artifact_sha256": '
            '"1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", '
            '"source_sha256": '
            '"e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", '
            '"target_language": "css"}',
            "index.html — portiert nach css",
            "Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/"
            "eggdrop/index.html",
            "auch in: OpenClaw@gateway2:skills/scripting-utils/references/"
            "eggdrop/index.html",
            "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py",
        )
    )

    # Allgemeine Stilrichtlinien
    sheet.add(comment("Allgemeine Stilrichtlinien"))
    sheet.add(
        rule(
            ("body",),
            "font-family", "Arial, sans-serif",
            "margin", "0",
            "padding", "0",
            "background-color", "#f8f8f8",
            "color", "#333",
        )
    )

    # Header-Bereich
    sheet.add(comment("Header-Bereich"))
    sheet.add(
        rule(
            (".header-wrapper",),
            "background-color", "#333",
            "color", "white",
            "padding", "10px 20px",
            "box-shadow", "0 2px 4px rgba(0,0,0,0.1)",
        )
    )
    sheet.add(
        rule(
            (".header",),
            "display", "flex",
            "justify-content", "space-between",
            "align-items", "center",
            "max-width", "1200px",
            "margin", "0 auto",
        )
    )
    sheet.add(
        rule(
            (".headertitle a",),
            "color", "white",
            "text-decoration", "none",
            "font-size", "1.5em",
            "font-weight", "bold",
        )
    )
    sheet.add(
        rule(
            (".rel a",),
            "color", "white",
            "text-decoration", "none",
            "padding", "5px 10px",
            "border", "1px solid #555",
            "border-radius", "3px",
            "transition", "background-color 0.3s",
        )
    )
    sheet.add(
        rule(
            (".rel a:hover",),
            "background-color", "#555",
        )
    )

    # Hauptinhalt
    sheet.add(comment("Hauptinhalt"))
    sheet.add(
        rule(
            (".content-wrapper",),
            "max-width", "1200px",
            "margin", "20px auto",
            "padding", "0 20px",
            "display", "flex",
            "gap", "20px",
        )
    )

    # Sidebar
    sheet.add(comment("Sidebar"))
    sheet.add(
        rule(
            (".sidebar",),
            "width", "250px",
            "background-color", "#fff",
            "padding", "15px",
            "border-radius", "5px",
            "box-shadow", "0 1px 3px rgba(0,0,0,0.1)",
            "height", "fit-content",
        )
    )
    sheet.add(
        rule(
            (".sidebar h3",),
            "margin-top", "0",
            "color", "#333",
            "border-bottom", "1px solid #eee",
            "padding-bottom", "5px",
        )
    )
    sheet.add(
        rule(
            (".sidebar ul",),
            "list-style-type", "none",
            "padding-left", "0",
        )
    )
    sheet.add(
        rule(
            (".sidebar li",),
            "margin", "5px 0",
        )
    )
    sheet.add(
        rule(
            (".sidebar a",),
            "text-decoration", "none",
            "color", "#0066cc",
        )
    )
    sheet.add(
        rule(
            (".sidebar a:hover",),
            "text-decoration", "underline",
        )
    )
    sheet.add(
        rule(
            (".sidebar .caption",),
            "font-weight", "bold",
            "margin-top", "20px",
        )
    )

    # Dokumentenbereich
    sheet.add(comment("Dokumentenbereich"))
    sheet.add(
        rule(
            (".document",),
            "flex", "1",
            "background-color", "#fff",
            "padding", "20px",
            "border-radius", "5px",
            "box-shadow", "0 1px 3px rgba(0,0,0,0.1)",
        )
    )
    sheet.add(
        rule(
            (".document h1", ".document h2", ".document h3"),
            "color", "#333",
        )
    )
    sheet.add(
        rule(
            (".document p",),
            "line-height", "1.6",
        )
    )
    sheet.add(
        rule(
            (".document ul",),
            "line-height", "1.6",
        )
    )
    sheet.add(
        rule(
            (".document a",),
            "color", "#0066cc",
            "text-decoration", "none",
        )
    )
    sheet.add(
        rule(
            (".document a:hover",),
            "text-decoration", "underline",
        )
    )
    sheet.add(
        rule(
            (".document .headerlink",),
            "visibility", "hidden",
            "font-size", "0.8em",
            "margin-left", "5px",
        )
    )
    sheet.add(
        rule(
            (
                ".document h1:hover .headerlink",
                ".document h2:hover .headerlink",
                ".document h3:hover .headerlink",
            ),
            "visibility", "visible",
            multiline=True,
        )
    )

    # Suchbereich in der Sidebar
    sheet.add(comment("Suchbereich in der Sidebar"))
    sheet.add(
        rule(
            (".sidebar .search",),
            "margin-top", "20px",
        )
    )
    sheet.add(
        rule(
            ('.sidebar .search input[type="text"]',),
            "width", "100%",
            "padding", "8px",
            "margin-top", "5px",
            "box-sizing", "border-box",
            "border", "1px solid #ccc",
            "border-radius", "3px",
        )
    )
    sheet.add(
        rule(
            ('.sidebar .search input[type="submit"]',),
            "width", "100%",
            "padding", "8px",
            "margin-top", "10px",
            "background-color", "#0066cc",
            "color", "white",
            "border", "none",
            "border-radius", "3px",
            "cursor", "pointer",
        )
    )
    sheet.add(
        rule(
            ('.sidebar .search input[type="submit"]:hover',),
            "background-color", "#0052a3",
        )
    )

    # Footer-Bereich
    sheet.add(comment("Footer-Bereich"))
    sheet.add(
        rule(
            (".footer-wrapper",),
            "background-color", "#333",
            "color", "white",
            "padding", "20px 0",
            "margin-top", "40px",
        )
    )
    sheet.add(
        rule(
            (".footer",),
            "max-width", "1200px",
            "margin", "0 auto",
            "padding", "0 20px",
            "display", "flex",
            "justify-content", "space-between",
            "align-items", "center",
        )
    )
    sheet.add(
        rule(
            (".footer a",),
            "color", "white",
            "text-decoration", "none",
        )
    )
    sheet.add(
        rule(
            (".footer a:hover",),
            "text-decoration", "underline",
        )
    )

    # Responsive Design
    sheet.add(comment("Responsive Design"))
    sheet.add(
        MediaBlock(
            "(max-width: 768px)",
            (
                rule(
                    (".content-wrapper",),
                    "flex-direction", "column",
                ),
                rule(
                    (".sidebar",),
                    "width", "100%",
                ),
                rule(
                    (".header",),
                    "flex-direction", "column",
                    "text-align", "center",
                ),
                rule(
                    (".rel",),
                    "margin-top", "10px",
                ),
            ),
        )
    )

    return sheet


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Erzeugt das Stylesheet index.css.",
    )
    parser.add_argument(
        "output",
        nargs="?",
        default="index.css",
        help="Zieldatei (Standard: index.css)",
    )
    parser.add_argument(
        "--stdout",
        action="store_true",
        help="Das erzeugte CSS zusaetzlich auf der Standardausgabe ausgeben",
    )
    args = parser.parse_args(argv)

    css = build_stylesheet().render()

    target = Path(args.output)
    if str(target.parent) not in ("", "."):
        target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(css, encoding="utf-8")

    if args.stdout:
        sys.stdout.write(css)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
