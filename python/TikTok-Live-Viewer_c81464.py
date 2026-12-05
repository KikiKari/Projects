#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "eab632fed9db986158eab27f8f5bd2bac4f8844e59c8e4047dc202a9bff2b9c6", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "python"}
# TikTok-Live-Viewer.css — portiert nach python
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# -*- coding: utf-8 -*-
"""Erzeugt das Stylesheet TikTok-Live-Viewer.css.

Aufruf:
    python3 tiktok_live_viewer_css.py [AUSGABEDATEI]

Ohne Argument wird nach TikTok-Live-Viewer.css geschrieben.
"""

from __future__ import annotations

import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence

INDENT = "  "


@dataclass
class Declaration:
    """Eine einzelne CSS-Deklaration (Eigenschaft: Wert)."""

    prop: str
    value: str

    def render(self, depth: int) -> str:
        return f"{INDENT * depth}{self.prop}: {self.value};"


@dataclass
class Rule:
    """Ein Regelblock aus Selektor und Deklarationen."""

    selector: str
    declarations: list[Declaration] = field(default_factory=list)

    def render(self, depth: int) -> str:
        pad = INDENT * depth
        lines = [f"{pad}{self.selector} {{"]
        for decl in self.declarations:
            lines.append(decl.render(depth + 1))
        lines.append(f"{pad}}}")
        return "\n".join(lines)


@dataclass
class AtRule:
    """Ein At-Block (@media, @keyframes, ...) mit Kindblöcken."""

    header: str
    children: list["Rule | AtRule"] = field(default_factory=list)

    def render(self, depth: int) -> str:
        pad = INDENT * depth
        lines = [f"{pad}{self.header} {{"]
        for child in self.children:
            lines.append(child.render(depth + 1))
        lines.append(f"{pad}}}")
        return "\n".join(lines)


@dataclass
class CommentBlock:
    """Mehrere aufeinanderfolgende Kommentarzeilen."""

    lines: list[str] = field(default_factory=list)

    def render(self, depth: int) -> str:
        pad = INDENT * depth
        return "\n".join(f"{pad}/* {line} */" for line in self.lines)


@dataclass
class Stylesheet:
    """Gesamtdokument: Blöcke werden durch Leerzeilen getrennt."""

    blocks: list["CommentBlock | Rule | AtRule"] = field(default_factory=list)

    def add(self, block: "CommentBlock | Rule | AtRule") -> "CommentBlock | Rule | AtRule":
        self.blocks.append(block)
        return block

    def render(self) -> str:
        return "\n\n".join(block.render(0) for block in self.blocks)


def rule(selector: str, *decls: tuple[str, str]) -> Rule:
    """Kurzschreibweise: rule('.x', ('color', 'red'), ...)."""
    return Rule(selector, [Declaration(prop, value) for prop, value in decls])


def build_stylesheet() -> Stylesheet:
    sheet = Stylesheet()

    sheet.add(
        CommentBlock(
            [
                'abstraction-provenance: {"artifact_sha256": '
                '"70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", '
                '"source_sha256": '
                '"83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", '
                '"target_language": "css"}',
                "TikTok-Live-Viewer.html — portiert nach css",
                "Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html",
                "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py",
            ]
        )
    )

    # Farbvariablen für das dunkle Schema (Standard)
    sheet.add(
        rule(
            ":root",
            ("--bg", "#0f1115"),
            ("--card", "#171a21"),
            ("--line", "#262b36"),
            ("--text", "#f2f4f8"),
            ("--muted", "#9aa3b2"),
            ("--tt", "#fe2c55"),
            ("--ok", "#22c55e"),
            ("--warn", "#f59e0b"),
            ("color-scheme", "dark"),
        )
    )

    # Helles Schema, wenn das System es bevorzugt
    sheet.add(
        AtRule(
            "@media (prefers-color-scheme: light)",
            [
                rule(
                    ":root",
                    ("--bg", "#f6f7f9"),
                    ("--card", "#fff"),
                    ("--line", "#e3e6ea"),
                    ("--text", "#16191d"),
                    ("--muted", "#6b7280"),
                )
            ],
        )
    )

    sheet.add(rule("*", ("box-sizing", "border-box")))

    sheet.add(
        rule(
            "body",
            ("margin", "0"),
            ("background", "var(--bg)"),
            ("color", "var(--text)"),
            (
                "font",
                '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", '
                "Roboto, sans-serif",
            ),
        )
    )

    sheet.add(
        rule(
            ".wrap",
            ("max-width", "1180px"),
            ("margin", "0 auto"),
            ("padding", "16px"),
        )
    )

    sheet.add(
        rule(
            "header",
            ("display", "flex"),
            ("gap", "12px"),
            ("align-items", "center"),
            ("flex-wrap", "wrap"),
            ("margin-bottom", "12px"),
        )
    )

    sheet.add(
        rule(
            "h1",
            ("font-size", "17px"),
            ("margin", "0"),
            ("font-weight", "650"),
        )
    )

    sheet.add(
        rule(
            ".badge",
            ("display", "inline-flex"),
            ("align-items", "center"),
            ("gap", "6px"),
            ("font-size", "11.5px"),
            ("font-weight", "700"),
            ("padding", "3px 10px"),
            ("border-radius", "99px"),
            ("background", "#2a2f3a"),
            ("color", "var(--muted)"),
        )
    )

    sheet.add(
        rule(
            ".badge.live",
            ("background", "var(--tt)"),
            ("color", "#fff"),
        )
    )

    sheet.add(
        rule(
            ".badge .dot",
            ("width", "6px"),
            ("height", "6px"),
            ("border-radius", "50%"),
            ("background", "currentColor"),
        )
    )

    sheet.add(rule(".badge.live .dot", ("animation", "pulse 1.6s infinite")))

    # Pulsierender Live-Punkt
    sheet.add(
        AtRule(
            "@keyframes pulse",
            [
                rule("0%, 100%", ("opacity", "1")),
                rule("50%", ("opacity", ".25")),
            ],
        )
    )

    sheet.add(
        rule(
            "input, select, button",
            ("font", "inherit"),
            ("border-radius", "8px"),
            ("border", "1px solid var(--line)"),
            ("background", "var(--card)"),
            ("color", "var(--text)"),
            ("padding", "9px 12px"),
        )
    )

    sheet.add(rule("input", ("min-width", "220px")))

    sheet.add(
        rule(
            "button",
            ("cursor", "pointer"),
            ("font-weight", "600"),
        )
    )

    sheet.add(
        rule(
            "button.primary",
            ("background", "var(--tt)"),
            ("border-color", "var(--tt)"),
            ("color", "#fff"),
        )
    )

    sheet.add(
        rule(
            ".row",
            ("display", "flex"),
            ("gap", "8px"),
            ("flex-wrap", "wrap"),
            ("align-items", "center"),
            ("margin-bottom", "10px"),
        )
    )

    sheet.add(
        rule(
            ".grid",
            ("display", "grid"),
            ("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"),
            ("gap", "14px"),
        )
    )

    # Einspaltig auf schmalen Bildschirmen
    sheet.add(
        AtRule(
            "@media (max-width: 900px)",
            [rule(".grid", ("grid-template-columns", "1fr"))],
        )
    )

    sheet.add(
        rule(
            ".card",
            ("background", "var(--card)"),
            ("border", "1px solid var(--line)"),
            ("border-radius", "12px"),
            ("padding", "14px"),
        )
    )

    sheet.add(
        rule(
            ".player",
            ("position", "relative"),
            ("width", "100%"),
            ("aspect-ratio", "9/16"),
            ("max-height", "80vh"),
            ("background", "#000"),
            ("border-radius", "12px"),
            ("overflow", "hidden"),
            ("border", "1px solid var(--line)"),
        )
    )

    sheet.add(
        rule(
            ".player iframe",
            ("position", "absolute"),
            ("inset", "0"),
            ("width", "100%"),
            ("height", "100%"),
            ("border", "0"),
        )
    )

    sheet.add(
        rule(
            ".ph",
            ("position", "absolute"),
            ("inset", "0"),
            ("display", "flex"),
            ("flex-direction", "column"),
            ("gap", "10px"),
            ("align-items", "center"),
            ("justify-content", "center"),
            ("color", "var(--muted)"),
            ("text-align", "center"),
            ("padding", "26px"),
        )
    )

    sheet.add(
        rule(
            "h2",
            ("font-size", "11.5px"),
            ("text-transform", "uppercase"),
            ("letter-spacing", ".05em"),
            ("color", "var(--muted)"),
            ("margin", "0 0 8px"),
            ("font-weight", "650"),
        )
    )

    sheet.add(
        rule(
            ".meta",
            ("color", "var(--muted)"),
            ("font-size", "13px"),
        )
    )

    sheet.add(
        rule(
            ".strong",
            ("color", "var(--text)"),
            ("font-weight", "600"),
        )
    )

    sheet.add(
        rule(
            ".stream",
            ("display", "flex"),
            ("gap", "10px"),
            ("padding", "6px 0"),
            ("border-bottom", "1px solid var(--line)"),
            ("font-size", "13px"),
        )
    )

    sheet.add(rule(".stream:last-child", ("border-bottom", "0")))

    sheet.add(
        rule(
            ".stream .when",
            ("color", "var(--muted)"),
            ("white-space", "nowrap"),
            ("font-variant-numeric", "tabular-nums"),
        )
    )

    sheet.add(
        rule(
            ".stream .t",
            ("flex", "1"),
            ("min-width", "0"),
            ("overflow", "hidden"),
            ("text-overflow", "ellipsis"),
            ("white-space", "nowrap"),
        )
    )

    sheet.add(
        rule(
            ".stream.now",
            ("color", "var(--tt)"),
            ("font-weight", "650"),
        )
    )

    sheet.add(
        rule(
            ".hint",
            ("font-size", "12.5px"),
            ("color", "var(--muted)"),
            ("line-height", "1.45"),
            ("margin-top", "10px"),
        )
    )

    sheet.add(rule("a", ("color", "var(--tt)")))

    sheet.add(rule("a:hover", ("text-decoration", "underline")))

    sheet.add(
        rule(
            "code",
            ("background", "rgba(127, 127, 127, .15)"),
            ("padding", "1px 5px"),
            ("border-radius", "4px"),
            ("font-size", "12.5px"),
            ("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"),
        )
    )

    return sheet


def main(argv: Sequence[str]) -> int:
    if len(argv) > 1 and argv[1] in ("-h", "--help"):
        print(f"Verwendung: {Path(argv[0]).name} [AUSGABEDATEI]")
        return 0

    target = Path(argv[1]) if len(argv) > 1 else Path("TikTok-Live-Viewer.css")
    css = build_stylesheet().render() + "\n"
    target.write_text(css, encoding="utf-8")
    print(f"{target} geschrieben ({len(css.encode('utf-8'))} Bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
