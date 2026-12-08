#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "47d14f23b06991b6a94c7662b9022669fe46ae32f902728bef17b28ec3162cc4", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "python"}
# viewer_5570a0.css — portiert nach python
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

"""Erzeugt das Stylesheet viewer_5570a0.css aus einer strukturierten Beschreibung.

Das Dokument wird als Baum aus Kommentaren, Regeln und At-Rules aufgebaut und
anschliessend serialisiert. Der Zielpfad wird ueber einen Parameter uebergeben.
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass, field
from pathlib import Path
from typing import Union

INDENT = "  "


@dataclass
class Comment:
    """CSS-Kommentar der Form /* ... */."""

    text: str

    def render(self, level: int = 0) -> str:
        return f"{INDENT * level}/* {self.text} */"


@dataclass
class Declaration:
    """Einzelne Eigenschaft innerhalb einer Regel."""

    prop: str
    value: str

    def render(self, level: int = 0) -> str:
        return f"{INDENT * level}{self.prop}: {self.value};"


@dataclass
class Rule:
    """Regel bestehend aus Selektor und Deklarationsblock."""

    selector: str
    declarations: list[Declaration] = field(default_factory=list)

    def render(self, level: int = 0) -> str:
        pad = INDENT * level
        body = "\n".join(d.render(level + 1) for d in self.declarations)
        return f"{pad}{self.selector}{{\n{body}\n{pad}}}"


@dataclass
class AtRule:
    """At-Rule mit verschachteltem Block, z. B. @media oder @keyframes."""

    prelude: str
    children: list["Node"] = field(default_factory=list)

    def render(self, level: int = 0) -> str:
        pad = INDENT * level
        body = "\n".join(c.render(level + 1) for c in self.children)
        return f"{pad}{self.prelude}{{\n{body}\n{pad}}}"


Node = Union[Comment, Rule, AtRule]


@dataclass
class Stylesheet:
    """Gesamtes Stylesheet als geordnete Knotenliste."""

    nodes: list[Node] = field(default_factory=list)

    def render(self) -> str:
        return "\n".join(node.render() for node in self.nodes) + "\n"

    def write(self, path: Path) -> None:
        path.write_text(self.render(), encoding="utf-8")


def d(prop: str, value: str) -> Declaration:
    return Declaration(prop, value)


def rule(selector: str, *declarations: Declaration) -> Rule:
    return Rule(selector, list(declarations))


def build_stylesheet() -> Stylesheet:
    """Baut das vollstaendige Stylesheet aus seinen Bestandteilen auf."""

    nodes: list[Node] = [
        Comment(
            'abstraction-provenance: {"artifact_sha256": '
            '"c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320", '
            '"source_sha256": '
            '"5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14", '
            '"target_language": "css"}'
        ),
        Comment("viewer.html \u2014 portiert nach css"),
        Comment("Quelle: html, Projects@Telegram-Monitor:public/viewer.html"),
        Comment("Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py"),
        rule(
            ":root",
            d("--bg", "#0f1115"),
            d("--card", "#171a21"),
            d("--line", "#262b36"),
            d("--text", "#f2f4f8"),
            d("--muted", "#9aa3b2"),
            d("--tt", "#fe2c55"),
            d("--ok", "#22c55e"),
            d("--warn", "#f59e0b"),
            d("color-scheme", "dark"),
        ),
        AtRule(
            "@media (prefers-color-scheme: light)",
            [
                rule(
                    ":root",
                    d("--bg", "#f6f7f9"),
                    d("--card", "#fff"),
                    d("--line", "#e3e6ea"),
                    d("--text", "#16191d"),
                    d("--muted", "#6b7280"),
                )
            ],
        ),
        rule("*", d("box-sizing", "border-box")),
        rule(
            "body",
            d("margin", "0"),
            d("background", "var(--bg)"),
            d("color", "var(--text)"),
            d(
                "font",
                '15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
            ),
        ),
        rule(
            ".wrap",
            d("max-width", "1180px"),
            d("margin", "0 auto"),
            d("padding", "16px"),
        ),
        rule(
            "header",
            d("display", "flex"),
            d("gap", "12px"),
            d("align-items", "center"),
            d("flex-wrap", "wrap"),
            d("margin-bottom", "12px"),
        ),
        rule(
            "h1",
            d("font-size", "17px"),
            d("margin", "0"),
            d("font-weight", "650"),
        ),
        rule(
            ".badge",
            d("display", "inline-flex"),
            d("align-items", "center"),
            d("gap", "6px"),
            d("font-size", "11.5px"),
            d("font-weight", "700"),
            d("padding", "3px 10px"),
            d("border-radius", "99px"),
            d("background", "#2a2f3a"),
            d("color", "var(--muted)"),
        ),
        rule(".badge.live", d("background", "var(--tt)"), d("color", "#fff")),
        rule(
            ".badge .dot",
            d("width", "6px"),
            d("height", "6px"),
            d("border-radius", "50%"),
            d("background", "currentColor"),
        ),
        rule(".badge.live .dot", d("animation", "pulse 1.6s infinite")),
        AtRule(
            "@keyframes pulse",
            [
                rule("0%,100%", d("opacity", "1")),
                rule("50%", d("opacity", ".25")),
            ],
        ),
        rule(
            "input,select,button",
            d("font", "inherit"),
            d("border-radius", "8px"),
            d("border", "1px solid var(--line)"),
            d("background", "var(--card)"),
            d("color", "var(--text)"),
            d("padding", "9px 12px"),
        ),
        rule("input", d("min-width", "220px")),
        rule("button", d("cursor", "pointer"), d("font-weight", "600")),
        rule(
            "button.primary",
            d("background", "var(--tt)"),
            d("border-color", "var(--tt)"),
            d("color", "#fff"),
        ),
        rule(
            ".row",
            d("display", "flex"),
            d("gap", "8px"),
            d("flex-wrap", "wrap"),
            d("align-items", "center"),
            d("margin-bottom", "10px"),
        ),
        rule(
            ".grid",
            d("display", "grid"),
            d("grid-template-columns", "minmax(0,2fr) minmax(280px,1fr)"),
            d("gap", "14px"),
        ),
        AtRule(
            "@media (max-width:900px)",
            [rule(".grid", d("grid-template-columns", "1fr"))],
        ),
        rule(
            ".card",
            d("background", "var(--card)"),
            d("border", "1px solid var(--line)"),
            d("border-radius", "12px"),
            d("padding", "14px"),
        ),
        rule(
            ".player",
            d("position", "relative"),
            d("width", "100%"),
            d("aspect-ratio", "9/16"),
            d("max-height", "80vh"),
            d("background", "#000"),
            d("border-radius", "12px"),
            d("overflow", "hidden"),
            d("border", "1px solid var(--line)"),
        ),
        rule(
            ".player iframe",
            d("position", "absolute"),
            d("inset", "0"),
            d("width", "100%"),
            d("height", "100%"),
            d("border", "0"),
        ),
        rule(
            ".ph",
            d("position", "absolute"),
            d("inset", "0"),
            d("display", "flex"),
            d("flex-direction", "column"),
            d("gap", "10px"),
            d("align-items", "center"),
            d("justify-content", "center"),
            d("color", "var(--muted)"),
            d("text-align", "center"),
            d("padding", "26px"),
        ),
        rule(
            "h2",
            d("font-size", "11.5px"),
            d("text-transform", "uppercase"),
            d("letter-spacing", ".05em"),
            d("color", "var(--muted)"),
            d("margin", "0 0 8px"),
            d("font-weight", "650"),
        ),
        rule(".meta", d("color", "var(--muted)"), d("font-size", "13px")),
        rule(".strong", d("color", "var(--text)"), d("font-weight", "600")),
        rule(
            ".stream",
            d("display", "flex"),
            d("gap", "10px"),
            d("padding", "6px 0"),
            d("border-bottom", "1px solid var(--line)"),
            d("font-size", "13px"),
        ),
        rule(".stream:last-child", d("border-bottom", "0")),
        rule(
            ".stream .when",
            d("color", "var(--muted)"),
            d("white-space", "nowrap"),
            d("font-variant-numeric", "tabular-nums"),
        ),
        rule(
            ".stream .t",
            d("flex", "1"),
            d("min-width", "0"),
            d("overflow", "hidden"),
            d("text-overflow", "ellipsis"),
            d("white-space", "nowrap"),
        ),
        rule(".stream.now", d("color", "var(--tt)"), d("font-weight", "650")),
        rule(
            ".hint",
            d("font-size", "12.5px"),
            d("color", "var(--muted)"),
            d("line-height", "1.45"),
            d("margin-top", "10px"),
        ),
        rule("a", d("color", "var(--tt)")),
        rule("a:hover", d("text-decoration", "underline")),
        rule(
            "code",
            d("background", "rgba(127,127,127,.15)"),
            d("padding", "1px 5px"),
            d("border-radius", "4px"),
            d("font-size", "12.5px"),
            d("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"),
        ),
    ]

    return Stylesheet(nodes)


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Erzeugt das Stylesheet viewer_5570a0.css."
    )
    parser.add_argument(
        "output",
        nargs="?",
        default="viewer_5570a0.css",
        help="Zieldatei (Standard: viewer_5570a0.css)",
    )
    parser.add_argument(
        "-o",
        "--out",
        dest="out",
        default=None,
        help="Alternativer Zieldateipfad, ueberschreibt das Positionsargument",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    target = Path(args.out if args.out is not None else args.output)
    if target.parent and not target.parent.exists():
        target.parent.mkdir(parents=True, exist_ok=True)
    build_stylesheet().write(target)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
