#!/usr/bin/env python3.12
# abstraction-provenance: {"artifact_sha256": "57b32c0ae63f3b873fa99a319b41736ab70ae4075e1ff08b4236a5f8f3531737", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "python"}
# visual-qa.mjs — portiert nach python
# Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

"""
Visual-QA-Tool der Sandbox — rendert eine laufende Seite in echten Browsern
bei mehreren Auflösungen und legt Screenshots ab, damit Claude das Ergebnis
SELBST betrachten kann, bevor es weiterverwendet wird.

Warum echtes Chrome: Der Playwright-Bundle-Chromium hat keine proprietären
Codecs (H.264/AAC) → Videos bleiben schwarz. Google Chrome Stable
(channel/executablePath) dekodiert die MP4-Hero-Videos korrekt.

Nutzung:
  xvfb-run -a python3 scripts/visual-qa.py [URL] [--engines chrome,firefox,webkit]
    [--out <dir>] [--click "<aria-name>"] [--wait <ms>] [--full]

Auflösungen: Desktop 1920x1080 & 1366x768, Laptop 1440x900,
             Tablet 1024x768, Mobile 390x844 (iPhone-Klasse).
"""

import asyncio
import os
import re
import sys
from pathlib import Path

from playwright.async_api import async_playwright


args = sys.argv[1:]
positional = [arg for arg in args if not arg.startswith("--")]


def flag(name, default):
    try:
        index = args.index(f"--{name}")
    except ValueError:
        return default

    if index + 1 < len(args):
        value = args[index + 1]
        if value and not value.startswith("--"):
            return value
    return default


def has(name):
    return f"--{name}" in args


URL = positional[0] if positional else "http://localhost:3000"
OUT = flag("out", "/tmp/visual-qa")


def parse_int(value):
    match = re.match(r"^[\s]*([+-]?\d+)", value)
    return int(match.group(1), 10) if match else float("nan")


WAIT = parse_int(flag("wait", "3500"))
CLICK = flag("click", None)
FULL = has("full")
ENGINES = [engine.strip() for engine in flag("engines", "chrome").split(",")]

RESOLUTIONS = [
    {"name": "desktop-1920", "width": 1920, "height": 1080},
    {"name": "desktop-1366", "width": 1366, "height": 768},
    {"name": "laptop-1440", "width": 1440, "height": 900},
    {"name": "tablet-1024", "width": 1024, "height": 768},
    {"name": "mobile-390", "width": 390, "height": 844},
]

CHROME_PATHS = ["/usr/bin/google-chrome-stable", "/usr/bin/google-chrome"]


async def launch(engine, playwright):
    if engine == "chrome":
        proxy = os.environ.get("HTTPS_PROXY") or os.environ.get("https_proxy")
        options = {
            "executable_path": CHROME_PATHS[0],
            "args": [
                "--autoplay-policy=no-user-gesture-required",
                "--no-sandbox",
                # Externe HTTPS-Ziele: TLS 1.2 max gegen den MITM-Proxy-Reset
                *(["--ssl-version-max=tls1.2"] if proxy else []),
            ],
        }
        if proxy:
            options["proxy"] = {
                "server": proxy,
                "bypass": "localhost,127.0.0.1,::1",
            }
        return await playwright.chromium.launch(**options)

    if engine == "firefox":
        return await playwright.firefox.launch()

    if engine == "webkit":
        return await playwright.webkit.launch()

    raise RuntimeError(f"Unbekannte Engine: {engine}")


async def main():
    Path(OUT).mkdir(parents=True, exist_ok=True)
    manifest = []

    async with async_playwright() as playwright:
        for engine in ENGINES:
            try:
                browser = await launch(engine, playwright)
            except Exception as error:
                print(f"[{engine}] Start fehlgeschlagen: {error}", file=sys.stderr)
                continue

            for res in RESOLUTIONS:
                ctx = await browser.new_context(
                    viewport={"width": res["width"], "height": res["height"]},
                    device_scale_factor=1,
                )
                page = await ctx.new_page()
                try:
                    await page.goto(URL, wait_until="networkidle", timeout=60000)
                    await page.wait_for_timeout(WAIT)

                    if CLICK:
                        try:
                            await (
                                page.get_by_role("button", name=CLICK)
                                .first.click(timeout=8000)
                            )
                            await page.wait_for_timeout(2000)
                        except Exception as error:
                            print(
                                f"[{engine}/{res['name']}] "
                                f"Klick '{CLICK}' fehlgeschlagen: {error}",
                                file=sys.stderr,
                            )

                    file = str(Path(OUT) / f"{engine}-{res['name']}.png")
                    await page.screenshot(path=file, full_page=FULL)

                    try:
                        phase = await page.locator(
                            "[data-pond-phase]"
                        ).get_attribute("data-pond-phase")
                    except Exception:
                        phase = None

                    manifest.append(
                        {
                            "engine": engine,
                            "res": res["name"],
                            "file": file,
                            "phase": phase,
                        }
                    )
                    print(
                        f"OK  {engine:<8} {res['name']:<13} "
                        f"phase={phase if phase is not None else '-'}  {file}"
                    )
                except Exception as error:
                    print(
                        f"ERR {engine}/{res['name']}: {error}",
                        file=sys.stderr,
                    )
                finally:
                    await ctx.close()

            await browser.close()

    print(f"\n{len(manifest)} Screenshots in {OUT}")


asyncio.run(main())
