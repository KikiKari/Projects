#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "afb2cfc800d82b34196c9939efdbf6d0595f456846f62a2626966b08b59e94b4", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "python"}
# index-erFv57XC.css — portiert nach python
# Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"""Parse a CSS document into rules and declarations, then write it back out."""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path


@dataclass
class Declaration:
    name: str
    value: str

    def render(self) -> str:
        return f"{self.name}:{self.value};"


@dataclass
class Statement:
    text: str

    def render(self) -> str:
        return f"{self.text};"


@dataclass
class Rule:
    prelude: str
    children: list[Node]

    def render(self) -> str:
        return f"{self.prelude}{{{''.join(child.render() for child in self.children)}}}"


Node = Declaration | Statement | Rule


class CSSParser:
    def __init__(self, source: str) -> None:
        self.source = source
        self.position = 0

    def _next_delimiter(self) -> tuple[int, str]:
        text = self.source
        i = self.position
        parentheses = 0
        brackets = 0
        quote: str | None = None

        while i < len(text):
            char = text[i]

            if quote is not None:
                if char == "\\":
                    i += 2
                    continue
                if char == quote:
                    quote = None
                i += 1
                continue

            if text.startswith("/*", i):
                end = text.find("*/", i + 2)
                if end == -1:
                    raise ValueError("Unterminated CSS comment")
                i = end + 2
                continue

            if char in ("'", '"'):
                quote = char
            elif char == "(":
                parentheses += 1
            elif char == ")" and parentheses:
                parentheses -= 1
            elif char == "[":
                brackets += 1
            elif char == "]" and brackets:
                brackets -= 1
            elif parentheses == 0 and brackets == 0 and char in "{;}":
                return i, char

            i += 1

        return len(text), ""

    @staticmethod
    def _make_statement(text: str) -> Node | None:
        text = text.strip()
        if not text:
            return None
        if text.startswith("@"):
            return Statement(text)
        if ":" in text:
            name, value = text.split(":", 1)
            return Declaration(name.strip(), value.strip())
        return Statement(text)

    def _parse_nodes(self, in_block: bool = False) -> list[Node]:
        nodes: list[Node] = []

        while self.position < len(self.source):
            while self.position < len(self.source) and self.source[self.position].isspace():
                self.position += 1

            if self.position >= len(self.source):
                break

            delimiter_at, delimiter = self._next_delimiter()
            segment = self.source[self.position:delimiter_at]
            self.position = delimiter_at

            if delimiter == "{":
                prelude = segment.strip()
                self.position += 1
                children = self._parse_nodes(in_block=True)
                nodes.append(Rule(prelude, children))
            elif delimiter == ";":
                statement = self._make_statement(segment)
                if statement is not None:
                    nodes.append(statement)
                self.position += 1
            elif delimiter == "}":
                statement = self._make_statement(segment)
                if statement is not None:
                    nodes.append(statement)
                self.position += 1
                if not in_block:
                    raise ValueError("Unexpected closing brace in CSS")
                return nodes
            else:
                statement = self._make_statement(segment)
                if statement is not None:
                    nodes.append(statement)
                break

        if in_block:
            raise ValueError("Unclosed CSS block")
        return nodes

    def parse(self) -> list[Node]:
        return self._parse_nodes()


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Build a CSS document from its parsed rule and declaration structure."
    )
    parser.add_argument("output", type=Path, help="Path of the CSS file to write")
    parser.add_argument(
        "--source",
        type=Path,
        default=Path(__file__).with_name("index-erFv57XC.css"),
        help="Source CSS file (defaults to index-erFv57XC.css beside this script)",
    )
    args = parser.parse_args()

    source_text = args.source.read_text(encoding="utf-8")
    document = CSSParser(source_text).parse()
    css = "".join(node.render() for node in document)
    args.output.write_text(css + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
