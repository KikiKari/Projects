#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "63cf917d78ec37b0b0fdc7c5e48b06489b6fba26bb77621b912aa41d1cef0f1f", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "perl6"}
# visual-qa.mjs — portiert nach perl6
# Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my @args = $*ARGS.Array;
my @positional = @args.grep({ !.starts-with('--') });
my %flags;

for ^@args.elems -> $i {
    my $arg = @args[$i];
    next unless $arg.starts-with('--');
    my $name = $arg.substr(2);
    next if %flags{$name}:exists;
    if $i + 1 < @args.elems && !@args[$i + 1].starts-with('--') {
        %flags{$name} = @args[$i + 1];
    }
}

my $url = @positional.elems ?? @positional[0] !! 'http://localhost:3000';
my $out = %flags<out> // '/tmp/visual-qa';
my $wait = %flags<wait> // '3500';
my $click = %flags<click> // Nil;
my $full = @args.grep(* eq '--full').elems > 0;
my @engines = (%flags<engines> // 'chrome').split(',').map(*.trim);

$out.IO.mkdir(:parents);

my $bridge = q:to/JS/;
const { chromium, firefox, webkit } = require("playwright");
const { join } = require("node:path");

const config = JSON.parse(process.argv[1]);
const resolutions = [
  { name: "desktop-1920", width: 1920, height: 1080 },
  { name: "desktop-1366", width: 1366, height: 768 },
  { name: "laptop-1440", width: 1440, height: 900 },
  { name: "tablet-1024", width: 1024, height: 768 },
  { name: "mobile-390", width: 390, height: 844 },
];

function emit(event) {
  process.stdout.write(JSON.stringify(event) + "\n");
}

async function launch(engine) {
  if (engine === "chrome") {
    const proxy = process.env.HTTPS_PROXY || process.env.https_proxy || null;
    return chromium.launch({
      executablePath: ["/usr/bin/google-chrome-stable", "/usr/bin/google-chrome"].find(() => true),
      proxy: proxy ? { server: proxy, bypass: "localhost,127.0.0.1,::1" } : undefined,
      args: [
        "--autoplay-policy=no-user-gesture-required",
        "--no-sandbox",
        ...(proxy ? ["--ssl-version-max=tls1.2"] : []),
      ],
    });
  }
  if (engine === "firefox") return firefox.launch();
  if (engine === "webkit") return webkit.launch();
  throw new Error(`Unbekannte Engine: ${engine}`);
}

(async () => {
  let browser;
  try {
    browser = await launch(config.engine);
  } catch (e) {
    emit({ type: "launch-error", engine: config.engine, message: e.message });
    return;
  }

  for (const res of resolutions) {
    const ctx = await browser.newContext({
      viewport: { width: res.width, height: res.height },
      deviceScaleFactor: 1,
    });
    const page = await ctx.newPage();
    try {
      await page.goto(config.url, { waitUntil: "networkidle", timeout: 60000 });
      await page.waitForTimeout(parseInt(config.wait, 10));
      if (config.click !== null) {
        try {
          await page.getByRole("button", { name: config.click }).first().click({ timeout: 8000 });
          await page.waitForTimeout(2000);
        } catch (e) {
          emit({
            type: "click-error",
            engine: config.engine,
            resolution: res.name,
            click: config.click,
            message: e.message,
          });
        }
      }
      const file = join(config.out, `${config.engine}-${res.name}.png`);
      await page.screenshot({ path: file, fullPage: config.full });
      const phase = await page
        .locator("[data-pond-phase]")
        .getAttribute("data-pond-phase")
        .catch(() => null);
      emit({ type: "screenshot", engine: config.engine, resolution: res.name, file, phase });
    } catch (e) {
      emit({
        type: "screenshot-error",
        engine: config.engine,
        resolution: res.name,
        message: e.message,
      });
    } finally {
      await ctx.close();
    }
  }
  await browser.close();
})().catch((e) => {
  emit({ type: "fatal-error", engine: config.engine, message: e.message });
});
JS

my $screenshots = 0;

for @engines -> $engine {
    my $config = to-json({
        engine => $engine,
        url => $url,
        out => $out,
        wait => $wait,
        click => $click,
        full => $full,
    });

    my $proc = run 'node', '-e', $bridge, $config, :out;
    my $output = $proc.out.slurp;

    for $output.lines -> $line {
        next unless $line.chars;
        my %event = from-json($line);

        given %event<type> {
            when 'launch-error' {
                note "[%event<engine>] Start fehlgeschlagen: %event<message>";
            }
            when 'click-error' {
                note "[%event<engine>/%event<resolution>] Klick '%event<click>' fehlgeschlagen: %event<message>";
            }
            when 'screenshot-error' {
                note "ERR %event<engine>/%event<resolution>: %event<message>";
            }
            when 'screenshot' {
                $screenshots++;
                my $phase = %event<phase> // '-';
                say sprintf(
                    "OK  %-8s %-13s phase=%s  %s",
                    %event<engine>,
                    %event<resolution>,
                    $phase,
                    %event<file>
                );
            }
            when 'fatal-error' {
                note "[%event<engine>] Fehler: %event<message>";
            }
        }
    }
}

say "\n{$screenshots} Screenshots in $out";
