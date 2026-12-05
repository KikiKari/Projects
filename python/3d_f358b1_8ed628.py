#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "795ef210ee6513e591e2db7922c4b3835f0ffdac927fb884a07a9c0a262c4921", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "python"}
# 3d_f358b1.css — portiert nach python
# Quelle: css, Projects@abstractions:css/3d_f358b1.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

"""Erzeugt das Stylesheet 3d_f358b1.css aus einer strukturellen Beschreibung.

Aufruf: python3 3d_f358b1.py [ZIELDATEI]
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence, Union


@dataclass(frozen=True)
class Declaration:
    """Eine einzelne CSS-Deklaration (Eigenschaft: Wert)."""

    prop: str
    value: str

    def render(self, indent: str = "") -> str:
        return f"{indent}{self.prop}:{self.value};"


@dataclass(frozen=True)
class Comment:
    """Ein CSS-Kommentar."""

    text: str

    def render(self, indent: str = "") -> str:
        return f"{indent}/* {self.text} */"


@dataclass
class Rule:
    """Ein Regelsatz mit einem oder mehreren Selektoren."""

    selectors: tuple[str, ...]
    declarations: list[Declaration] = field(default_factory=list)

    def render(self, indent: str = "") -> str:
        trenner = ",\n" + indent
        kopf = trenner.join(self.selectors)
        zeilen = [f"{indent}{kopf}{{"]
        zeilen.extend(dek.render(indent + "  ") for dek in self.declarations)
        zeilen.append(f"{indent}}}")
        return "\n".join(zeilen)


@dataclass
class Media:
    """Eine @media-Regel, die beliebige Kindknoten umschliesst."""

    query: str
    children: list["Node"] = field(default_factory=list)

    def render(self, indent: str = "") -> str:
        zeilen = [f"{indent}@media {self.query}{{"]
        zeilen.extend(kind.render(indent + "  ") for kind in self.children)
        zeilen.append(f"{indent}}}")
        return "\n".join(zeilen)


Node = Union[Comment, Rule, Media]


def d(prop: str, value: str) -> Declaration:
    """Kurzschreibweise fuer eine Deklaration."""
    return Declaration(prop, value)


def r(selectors: Union[str, Sequence[str]], *declarations: Declaration) -> Rule:
    """Kurzschreibweise fuer einen Regelsatz."""
    if isinstance(selectors, str):
        selectors = (selectors,)
    return Rule(tuple(selectors), list(declarations))


def stylesheet() -> list[Node]:
    """Baut das Dokument als Baum aus Kommentaren, Regeln und @media-Bloecken."""
    return [
        Comment(
            'abstraction-provenance: {"artifact_sha256": '
            '"b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", '
            '"source_sha256": '
            '"f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", '
            '"target_language": "css"}'
        ),
        Comment("3d.html — portiert nach css"),
        Comment("Quelle: html, Projects@Telegram-Monitor:public/3d.html"),
        Comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),
        r(
            ":root",
            d("--bg", "#fbfaf7"),
            d("--panel", "#fff"),
            d("--line", "#e6e3dc"),
            d("--text", "#16191d"),
            d("--muted", "#5f6773"),
            d("--ac", "#2481cc"),
            d("--buehne", "#0e1420"),
            d("--buehne-line", "#1d2739"),
            d("color-scheme", "light"),
        ),
        Media(
            "(prefers-color-scheme: dark)",
            [
                r(
                    ":root",
                    d("--bg", "#0f1115"),
                    d("--panel", "#171a21"),
                    d("--line", "#262b36"),
                    d("--text", "#f2f4f8"),
                    d("--muted", "#9aa3b2"),
                    d("color-scheme", "dark"),
                )
            ],
        ),
        r("*", d("box-sizing", "border-box")),
        r(
            "body",
            d("margin", "0"),
            d("background", "var(--bg)"),
            d("color", "var(--text)"),
            d(
                "font",
                '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
            ),
        ),
        r(
            ".wrap",
            d("max-width", "1240px"),
            d("margin", "0 auto"),
            d("padding", "34px 22px 60px"),
        ),
        r(
            ".technik",
            d("font-size", "12px"),
            d("font-weight", "700"),
            d("letter-spacing", ".1em"),
            d("text-transform", "uppercase"),
            d("color", "var(--ac)"),
            d("margin", "0 0 10px"),
        ),
        r(
            "h1",
            d("font-size", "clamp(30px,5vw,52px)"),
            d("line-height", "1.05"),
            d("margin", "0 0 14px"),
            d("letter-spacing", "-.03em"),
        ),
        r(
            ".lede",
            d("font-size", "16.5px"),
            d("color", "var(--muted)"),
            d("max-width", "62ch"),
            d("margin", "0 0 26px"),
        ),
        r(
            ".raster",
            d("display", "grid"),
            d("grid-template-columns", "minmax(0,1fr) 288px"),
            d("gap", "18px"),
            d("align-items", "start"),
        ),
        Media(
            "(max-width:880px)",
            [
                r(".raster", d("grid-template-columns", "1fr")),
            ],
        ),
        r(
            ".buehne",
            d("position", "relative"),
            d("background", "var(--buehne)"),
            d("border-radius", "14px"),
            d("overflow", "hidden"),
            d("min-height", "520px"),
            d("aspect-ratio", "16/11"),
        ),
        r(
            ".buehne canvas",
            d("display", "block"),
            d("width", "100%"),
            d("height", "100%"),
        ),
        r(
            ".knoepfe",
            d("position", "absolute"),
            d("top", "14px"),
            d("right", "14px"),
            d("display", "flex"),
            d("gap", "8px"),
            d("z-index", "2"),
        ),
        r(
            "button",
            d("font", "inherit"),
            d("font-size", "14px"),
            d("font-weight", "650"),
            d("padding", "9px 14px"),
            d("border-radius", "9px"),
            d("border", "1px solid var(--line)"),
            d("background", "var(--panel)"),
            d("color", "var(--text)"),
            d("cursor", "pointer"),
        ),
        r("button:hover", d("border-color", "var(--ac)")),
        r(
            'button[aria-pressed="true"]',
            d("background", "var(--ac)"),
            d("border-color", "var(--ac)"),
            d("color", "#fff"),
        ),
        r(
            ".karte",
            d("background", "var(--panel)"),
            d("border", "1px solid var(--line)"),
            d("border-radius", "14px"),
            d("padding", "20px"),
        ),
        r(
            ".karte h2",
            d("font-size", "11px"),
            d("font-weight", "700"),
            d("letter-spacing", ".09em"),
            d("text-transform", "uppercase"),
            d("color", "var(--muted)"),
            d("margin", "0 0 12px"),
        ),
        r(
            ".karte h3",
            d("font-size", "23px"),
            d("margin", "0 0 4px"),
            d("letter-spacing", "-.02em"),
        ),
        r(
            ".karte .sub",
            d("color", "var(--muted)"),
            d("margin", "0 0 18px"),
            d("font-size", "14.5px"),
        ),
        r(
            ".feld",
            d("border-top", "1px solid var(--line)"),
            d("padding", "12px 0 0"),
            d("margin", "0 0 12px"),
        ),
        r(
            ".feld dt",
            d("font-size", "11px"),
            d("font-weight", "700"),
            d("letter-spacing", ".08em"),
            d("text-transform", "uppercase"),
            d("color", "var(--muted)"),
            d("margin", "0 0 3px"),
        ),
        r(
            ".feld dd",
            d("margin", "0"),
            d("font-weight", "650"),
        ),
        r(
            ".blaettern",
            d("display", "flex"),
            d("gap", "8px"),
            d("margin-top", "16px"),
        ),
        r(
            ".blaettern button",
            d("flex", "1"),
            d("text-align", "center"),
            d("line-height", "1.25"),
            d("padding", "11px 8px"),
        ),
        r(
            ".legende",
            d("display", "flex"),
            d("gap", "22px"),
            d("flex-wrap", "wrap"),
            d("margin", "16px 0 0"),
            d("font-size", "13.5px"),
            d("color", "var(--muted)"),
        ),
        r(
            ".legende span",
            d("display", "inline-flex"),
            d("align-items", "center"),
            d("gap", "9px"),
        ),
        r(
            ".strich",
            d("width", "30px"),
            d("height", "0"),
            d("border-top-width", "3px"),
            d("border-top-style", "solid"),
            d("display", "inline-block"),
        ),
        r(
            ".fuss",
            d("margin", "14px 0 0"),
            d("font-size", "13px"),
            d("color", "var(--muted)"),
            d("max-width", "80ch"),
        ),
        r(
            ".fehler",
            d("padding", "40px"),
            d("text-align", "center"),
            d("color", "var(--muted)"),
        ),
        r("a", d("color", "var(--ac)")),
    ]


def render_document(nodes: Sequence[Node]) -> str:
    """Serialisiert den Knotenbaum zu CSS-Text."""
    return "\n\n".join(knoten.render() for knoten in nodes) + "\n"


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Erzeugt das Stylesheet 3d_f358b1.css."
    )
    parser.add_argument(
        "ziel",
        nargs="?",
        default="3d_f358b1.css",
        help="Pfad der zu schreibenden CSS-Datei (Standard: 3d_f358b1.css)",
    )
    args = parser.parse_args(argv)

    css = render_document(stylesheet())
    Path(args.ziel).write_text(css, encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
