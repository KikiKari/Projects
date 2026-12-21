<?php
// abstraction-provenance: {"artifact_sha256": "695341c23ec899f06f91090fc3df5579a7fc63efb245fb3a497699578d55f2f0", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "php"}
// visual-qa.mjs — portiert nach php
// Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
$args = array_slice($argv, 1);

$getFlag = static function (string $name, ?string $default) use ($args): ?string {
    $index = array_search('--' . $name, $args, true);
    if ($index === false || !isset($args[$index + 1])) {
        return $default;
    }

    $value = $args[$index + 1];
    return $value !== '' && !str_starts_with($value, '--') ? $value : $default;
};

$positional = array_values(array_filter(
    $args,
    static fn(string $arg): bool => !str_starts_with($arg, '--')
));

$config = [
    'url' => $positional[0] ?? 'http://localhost:3000',
    'out' => $getFlag('out', '/tmp/visual-qa'),
    'wait' => $getFlag('wait', '3500'),
    'click' => $getFlag('click', null),
    'full' => in_array('--full', $args, true),
    'engines' => array_map(
        'trim',
        explode(',', $getFlag('engines', 'chrome'))
    ),
];

$bridge = <<<'JS'
const fs = require("node:fs");
const path = require("node:path");
const { chromium, firefox, webkit } = require("playwright");

(async () => {
  const config = JSON.parse(fs.readFileSync(0, "utf8"));
  const URL = config.url;
  const OUT = config.out;
  const WAIT = Number.parseInt(config.wait, 10);
  const CLICK = config.click;
  const FULL = config.full;
  const ENGINES = config.engines;

  const RESOLUTIONS = [
    { name: "desktop-1920", width: 1920, height: 1080 },
    { name: "desktop-1366", width: 1366, height: 768 },
    { name: "laptop-1440", width: 1440, height: 900 },
    { name: "tablet-1024", width: 1024, height: 768 },
    { name: "mobile-390", width: 390, height: 844 },
  ];

  const CHROME_PATHS = [
    "/usr/bin/google-chrome-stable",
    "/usr/bin/google-chrome",
  ];

  async function launch(engine) {
    if (engine === "chrome") {
      const PROXY =
        process.env.HTTPS_PROXY || process.env.https_proxy || null;

      return chromium.launch({
        executablePath: CHROME_PATHS.find(() => true),
        proxy: PROXY
          ? { server: PROXY, bypass: "localhost,127.0.0.1,::1" }
          : undefined,
        args: [
          "--autoplay-policy=no-user-gesture-required",
          "--no-sandbox",
          ...(PROXY ? ["--ssl-version-max=tls1.2"] : []),
        ],
      });
    }

    if (engine === "firefox") return firefox.launch();
    if (engine === "webkit") return webkit.launch();

    throw new Error(`Unbekannte Engine: ${engine}`);
  }

  fs.mkdirSync(OUT, { recursive: true });
  const manifest = [];

  for (const engine of ENGINES) {
    let browser;

    try {
      browser = await launch(engine);
    } catch (error) {
      console.error(`[${engine}] Start fehlgeschlagen: ${error.message}`);
      continue;
    }

    for (const res of RESOLUTIONS) {
      const ctx = await browser.newContext({
        viewport: { width: res.width, height: res.height },
        deviceScaleFactor: 1,
      });
      const page = await ctx.newPage();

      try {
        await page.goto(URL, { waitUntil: "networkidle", timeout: 60000 });
        await page.waitForTimeout(WAIT);

        if (CLICK) {
          try {
            await page
              .getByRole("button", { name: CLICK })
              .first()
              .click({ timeout: 8000 });
            await page.waitForTimeout(2000);
          } catch (error) {
            console.error(
              `[${engine}/${res.name}] Klick '${CLICK}' fehlgeschlagen: ${error.message}`
            );
          }
        }

        const file = path.join(OUT, `${engine}-${res.name}.png`);
        await page.screenshot({ path: file, fullPage: FULL });

        const phase = await page
          .locator("[data-pond-phase]")
          .getAttribute("data-pond-phase")
          .catch(() => null);

        manifest.push({ engine, res: res.name, file, phase });
        console.log(
          `OK  ${engine.padEnd(8)} ${res.name.padEnd(13)} phase=${phase ?? "-"}  ${file}`
        );
      } catch (error) {
        console.error(`ERR ${engine}/${res.name}: ${error.message}`);
      } finally {
        await ctx.close();
      }
    }

    await browser.close();
  }

  console.log(`\n${manifest.length} Screenshots in ${OUT}`);
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
JS;

$process = proc_open(
    ['node', '-e', $bridge],
    [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ],
    $pipes
);

if (!is_resource($process)) {
    fwrite(STDERR, "Node.js konnte nicht gestartet werden.\n");
    exit(1);
}

fwrite($pipes[0], json_encode($config, JSON_THROW_ON_ERROR));
fclose($pipes[0]);

$stdout = stream_get_contents($pipes[1]);
fclose($pipes[1]);

$stderr = stream_get_contents($pipes[2]);
fclose($pipes[2]);

$status = proc_close($process);

if ($stdout !== '') {
    fwrite(STDOUT, $stdout);
}

if ($stderr !== '') {
    fwrite(STDERR, $stderr);
}

exit($status === -1 ? 1 : $status);
