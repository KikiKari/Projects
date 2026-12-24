#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "beb4132af4093f51d6fa538bc550d89f5827f59007622a966d2a695cda9d3fbe", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "python"}
# artifact_template.css — portiert nach python
# Quelle: css, Projects@abstractions:css/artifact_template.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

from __future__ import annotations

import argparse
from dataclasses import dataclass, field
from pathlib import Path


@dataclass(frozen=True)
class CSSRule:
    selector: str
    declarations: tuple[tuple[str, str], ...] = ()
    children: tuple[CSSRule, ...] = field(default_factory=tuple)


COMMENTS = (
    '/* abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"} */',
    "/* artifact_template.html — portiert nach css */",
    "/* Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html */",
    "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */",
)

RULES = (
    CSSRule(":root", (
        ("--bg", "#ffffff"),
        ("--soft", "#f6f7f9"),
        ("--line", "#e3e6ea"),
        ("--text", "#16191d"),
        ("--muted", "#6b7280"),
        ("--accent", "#2481cc"),
        ("--accent-soft", "#e8f2fb"),
        ("--discord", "#5865f2"),
        ("--discord-soft", "#eceefe"),
        ("--ok", "#15803d"),
        ("--ok-soft", "#e7f6ec"),
        ("--err", "#b91c1c"),
        ("--err-soft", "#fdeceb"),
        ("--warn", "#b45309"),
        ("--warn-soft", "#fdf3e3"),
        ("color-scheme", "light"),
    )),
    CSSRule("*", (("box-sizing", "border-box"),)),
    CSSRule("body", (
        ("margin", "0"),
        ("background", "var(--bg)"),
        ("color", "var(--text)"),
        ("font", '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'),
    )),
    CSSRule(".wrap", (
        ("max-width", "940px"),
        ("margin", "0 auto"),
        ("padding", "4px 2px 40px"),
    )),
    CSSRule("h1", (
        ("font-size", "20px"),
        ("margin", "0 0 4px"),
    )),
    CSSRule("h2", (
        ("font-size", "14px"),
        ("margin", "26px 0 10px"),
        ("text-transform", "uppercase"),
        ("letter-spacing", ".05em"),
        ("color", "var(--muted)"),
        ("font-weight", "650"),
    )),
    CSSRule(".sub", (
        ("color", "var(--muted)"),
        ("font-size", "13px"),
        ("margin", "0 0 12px"),
    )),
    CSSRule(".bar", (
        ("display", "flex"),
        ("gap", "8px"),
        ("flex-wrap", "wrap"),
        ("align-items", "center"),
        ("margin", "12px 0 6px"),
    )),
    CSSRule("select,input", (
        ("font", "inherit"),
        ("border", "1px solid var(--line)"),
        ("border-radius", "8px"),
        ("padding", "7px 10px"),
        ("background", "var(--bg)"),
        ("color", "var(--text)"),
    )),
    CSSRule("button", (
        ("font", "inherit"),
        ("font-weight", "600"),
        ("border", "1px solid var(--line)"),
        ("background", "var(--bg)"),
        ("color", "var(--text)"),
        ("border-radius", "8px"),
        ("padding", "7px 13px"),
        ("cursor", "pointer"),
    )),
    CSSRule("button.primary", (
        ("background", "var(--accent)"),
        ("border-color", "var(--accent)"),
        ("color", "#fff"),
    )),
    CSSRule("button:disabled", (
        ("opacity", ".55"),
        ("cursor", "default"),
    )),
    CSSRule(".live", (
        ("display", "inline-flex"),
        ("align-items", "center"),
        ("gap", "7px"),
        ("font-size", "12.5px"),
        ("color", "var(--muted)"),
        ("font-weight", "600"),
    )),
    CSSRule(".dot", (
        ("width", "9px"),
        ("height", "9px"),
        ("border-radius", "50%"),
        ("background", "var(--ok)"),
        ("animation", "pulse 1.8s infinite"),
    )),
    CSSRule(".dot.paused", (
        ("background", "var(--muted)"),
        ("animation", "none"),
    )),
    CSSRule(".dot.err", (
        ("background", "var(--err)"),
        ("animation", "none"),
    )),
    CSSRule("@keyframes pulse", children=(
        CSSRule("0%,100%", (("opacity", "1"),)),
        CSSRule("50%", (("opacity", ".3"),)),
    )),
    CSSRule(".chips", (
        ("display", "flex"),
        ("gap", "6px"),
        ("flex-wrap", "wrap"),
        ("margin", "8px 0 4px"),
    )),
    CSSRule(".chip", (
        ("font-size", "11.5px"),
        ("padding", "3px 9px"),
        ("border-radius", "99px"),
        ("background", "var(--ok-soft)"),
        ("color", "var(--ok)"),
        ("font-weight", "650"),
    )),
    CSSRule(".chip.off", (
        ("background", "var(--soft)"),
        ("color", "var(--muted)"),
    )),
    CSSRule(".chip.mode", (
        ("background", "var(--accent-soft)"),
        ("color", "var(--accent)"),
    )),
    CSSRule(".chip.warn", (
        ("background", "var(--warn-soft)"),
        ("color", "var(--warn)"),
    )),
    CSSRule(".card", (
        ("border", "1px solid var(--line)"),
        ("border-radius", "12px"),
        ("padding", "14px 16px"),
        ("margin-bottom", "10px"),
    )),
    CSSRule(".head", (
        ("display", "flex"),
        ("gap", "11px"),
        ("align-items", "flex-start"),
    )),
    CSSRule(".avatar", (
        ("width", "38px"),
        ("height", "38px"),
        ("border-radius", "50%"),
        ("object-fit", "cover"),
        ("background", "var(--soft)"),
        ("flex", "none"),
    )),
    CSSRule(".title", (
        ("font-weight", "650"),
        ("font-size", "15px"),
        ("display", "flex"),
        ("gap", "7px"),
        ("align-items", "center"),
        ("flex-wrap", "wrap"),
    )),
    CSSRule(".meta", (
        ("color", "var(--muted)"),
        ("font-size", "12.5px"),
        ("margin-top", "2px"),
    )),
    CSSRule(".desc", (
        ("font-size", "13.5px"),
        ("margin-top", "7px"),
        ("white-space", "pre-wrap"),
    )),
    CSSRule(".tag", (
        ("font-size", "11px"),
        ("padding", "2px 7px"),
        ("border-radius", "5px"),
        ("background", "var(--soft)"),
        ("color", "var(--muted)"),
        ("font-weight", "650"),
    )),
    CSSRule(".tag.tg", (
        ("background", "var(--accent-soft)"),
        ("color", "var(--accent)"),
    )),
    CSSRule(".tag.dc", (
        ("background", "var(--discord-soft)"),
        ("color", "var(--discord)"),
    )),
    CSSRule(".tag.ok", (
        ("background", "var(--ok-soft)"),
        ("color", "var(--ok)"),
    )),
    CSSRule(".tag.no", (
        ("background", "var(--err-soft)"),
        ("color", "var(--err)"),
    )),
    CSSRule(".score", (
        ("font-variant-numeric", "tabular-nums"),
        ("font-size", "11.5px"),
        ("color", "var(--muted)"),
        ("border", "1px solid var(--line)"),
        ("border-radius", "5px"),
        ("padding", "1px 6px"),
    )),
    CSSRule(".stream", (
        ("max-height", "430px"),
        ("overflow", "auto"),
        ("border", "1px solid var(--line)"),
        ("border-radius", "10px"),
        ("padding", "4px 12px"),
        ("margin-top", "11px"),
        ("background", "var(--soft)"),
    )),
    CSSRule(".post", (
        ("border-left", "3px solid var(--accent-soft)"),
        ("padding", "6px 0 6px 11px"),
        ("margin", "9px 0"),
        ("background", "var(--bg)"),
        ("border-radius", "0 6px 6px 0"),
        ("padding-right", "8px"),
    )),
    CSSRule(".post.fresh", (
        ("border-left-color", "var(--ok)"),
        ("background", "#f3fbf5"),
    )),
    CSSRule(".when", (
        ("color", "var(--muted)"),
        ("font-size", "12px"),
    )),
    CSSRule(".txt", (
        ("font-size", "13.5px"),
        ("white-space", "pre-wrap"),
        ("margin-top", "3px"),
        ("word-break", "break-word"),
    )),
    CSSRule(".reac", (
        ("font-size", "12px"),
        ("color", "var(--muted)"),
        ("margin-top", "4px"),
    )),
    CSSRule(".new-badge", (
        ("background", "var(--ok)"),
        ("color", "#fff"),
        ("font-size", "10.5px"),
        ("font-weight", "700"),
        ("padding", "1px 6px"),
        ("border-radius", "4px"),
        ("margin-left", "6px"),
    )),
    CSSRule(".empty", (
        ("color", "var(--muted)"),
        ("border", "1px dashed var(--line)"),
        ("border-radius", "10px"),
        ("padding", "16px"),
        ("text-align", "center"),
        ("font-size", "13.5px"),
    )),
    CSSRule(".errbox", (
        ("background", "var(--err-soft)"),
        ("border", "1px solid #f5c6c2"),
        ("color", "var(--err)"),
        ("padding", "9px 12px"),
        ("border-radius", "8px"),
        ("font-size", "13px"),
        ("margin-top", "8px"),
    )),
    CSSRule(".note", (
        ("background", "var(--soft)"),
        ("border", "1px solid var(--line)"),
        ("border-radius", "10px"),
        ("padding", "12px 14px"),
        ("font-size", "13.5px"),
        ("color", "var(--muted)"),
        ("margin-top", "18px"),
    )),
    CSSRule(".note b", (("color", "var(--text)"),)),
    CSSRule("code", (
        ("background", "var(--soft)"),
        ("padding", "1px 5px"),
        ("border-radius", "4px"),
        ("font-size", "12.5px"),
        ("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"),
    )),
    CSSRule("a", (
        ("color", "var(--accent)"),
        ("text-decoration", "none"),
    )),
    CSSRule("a:hover", (("text-decoration", "underline"),)),
    CSSRule("details", (
        ("margin-top", "20px"),
        ("border", "1px solid var(--line)"),
        ("border-radius", "12px"),
        ("padding", "12px 14px"),
    )),
    CSSRule("summary", (
        ("cursor", "pointer"),
        ("font-weight", "650"),
        ("font-size", "14px"),
    )),
)


def render_rule(rule: CSSRule, depth: int = 0) -> list[str]:
    indent = "  " * depth
    lines = [f"{indent}{rule.selector}{{"]
    if rule.children:
        for child in rule.children:
            lines.extend(render_rule(child, depth + 1))
    else:
        for property_name, value in rule.declarations:
            lines.append(f"{indent}  {property_name}:{value};")
    lines.append(f"{indent}}}")
    return lines


def build_document() -> str:
    lines = list(COMMENTS)
    lines.append("")
    for index, rule in enumerate(RULES):
        lines.extend(render_rule(rule))
        if index != len(RULES) - 1:
            lines.append("")
    return "\n".join(lines) + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Erzeugt das CSS-Artefakt und schreibt es in eine Datei."
    )
    parser.add_argument("output", type=Path, help="Pfad der zu erzeugenden CSS-Datei")
    arguments = parser.parse_args()
    arguments.output.write_text(build_document(), encoding="utf-8")


if __name__ == "__main__":
    main()
