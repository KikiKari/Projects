#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "c22300d93631f3d541f8c0dcd4ca12ced91eb2cee15143611ff8e80d4c32c9cf", "source_sha256": "acf29634657ddc4b0dd7488e70f24c496bf7bd82883eecf4ebbed3a1486457cd", "target_language": "perl6"}
# browser-session.mjs — portiert nach perl6
# Quelle: javascript, Onboarding@main:scripts/browser-session.mjs
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use v6;

my $repo = $?FILE.IO.absolute.parent.parent.Str;
my $profile = %*ENV<BROWSER_PROFILE_DIR> // "$repo/.browser-profile";
my $chrome = ("/usr/bin/google-chrome-stable", "/usr/bin/google-chrome")
    .first({ .IO.e }) // "";

my @args = @*ARGS;
my $cmd = @args.shift // "";
my $target = @args.shift // "";
my @rest = @args;

sub flag(Str:D $name, Str:D $default = "") {
    my $i = @rest.first(* eq "--$name", :k);
    return $default unless defined $i;
    return $default unless $i + 1 < @rest.elems;
    my $value = @rest[$i + 1];
    return $value.chars ?? $value !! $default;
}

sub has-flag(Str:D $name --> Bool) {
    @rest.grep(* eq "--$name").elems > 0
}

sub load-env(Str:D $path --> Hash) {
    my %out;
    return %out unless $path.IO.e;

    for $path.IO.lines -> $line {
        if $line ~~ /^\s* (<[A..Z 0..9 _]>+) \s* '=' \s* '"'? (.*?) '"'? \s* $/ {
            %out{$0.Str} = $1.Str;
        }
    }
    %out
}

sub json-string(Str:D $value --> Str) {
    '"' ~ $value.ords.map(-> $code {
        given $code {
            when 34 { '\\"' }
            when 92 { '\\\\' }
            when 8  { '\\b' }
            when 9  { '\\t' }
            when 10 { '\\n' }
            when 12 { '\\f' }
            when 13 { '\\r' }
            when * < 32 { sprintf('\\u%04x', $code) }
            default { $code.chr }
        }
    }).join ~ '"'
}

my $socks = flag("socks", "");
my $proxy = $socks.chars
    ?? "socks5://$socks"
    !! (%*ENV<HTTPS_PROXY> // %*ENV<https_proxy> // "");

my %cfg = (
    repo       => $repo,
    profile    => $profile,
    chrome     => $chrome,
    cmd        => $cmd,
    target     => $target,
    proxy      => $proxy,
    insecure   => has-flag("insecure") ?? "1" !! "0",
    wait       => flag("wait", "2500"),
    out        => flag("out", ""),
    full       => has-flag("full") ?? "1" !! "0",
    user-field => flag("user-field", "input[type=email], input[name=email], input[name=username], input[id*=email i]"),
    pass-field => flag("pass-field", "input[type=password]"),
);

if $cmd eq "login" {
    my %env = load-env("$repo/.env");
    my $user-key = flag("env-user", "");
    my $pass-key = flag("env-pass", "");
    %cfg<user> = (%env{$user-key} // "") || flag("user", "");
    %cfg<pass> = (%env{$pass-key} // "") || flag("pass", "");
}

my $payload = '{' ~ %cfg.keys.sort.map({
    json-string($_) ~ ':' ~ json-string(%cfg{$_}.Str)
}).join(',') ~ '}';

my $driver = q:to/JS/;
const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");

(async () => {
  const c = JSON.parse(fs.readFileSync(0, "utf8"));
  fs.mkdirSync(c.profile, { recursive: true });

  const requireFromRepo = createRequire(path.join(c.repo, "package.json"));
  const { chromium } = requireFromRepo("playwright");

  const args = [
    "--no-sandbox",
    "--autoplay-policy=no-user-gesture-required",
    "--disable-blink-features=AutomationControlled",
    ...(c.proxy ? ["--ssl-version-max=tls1.2"] : []),
  ];

  const options = {
    headless: false,
    viewport: { width: 1440, height: 900 },
    acceptDownloads: true,
    ignoreHTTPSErrors: c.insecure === "1",
    args,
  };
  if (c.chrome) options.executablePath = c.chrome;
  if (c.proxy) {
    options.proxy = {
      server: c.proxy,
      bypass: "localhost,127.0.0.1,::1",
    };
  }

  const ctx = await chromium.launchPersistentContext(c.profile, options);
  const page = ctx.pages()[0] || await ctx.newPage();

  async function acceptCookies(page) {
    const labels = [
      "Accept all", "Accept All", "Alle akzeptieren", "Accept all cookies",
      "Alle Cookies akzeptieren", "I agree", "Ich stimme zu", "Zustimmen",
      "Allow all", "Akzeptieren", "Accept", "Got it", "Agree",
    ];

    for (const name of labels) {
      try {
        const btn = page.getByRole("button", { name, exact: false }).first();
        if (await btn.isVisible({ timeout: 800 })) {
          await btn.click({ timeout: 1500 });
          return name;
        }
      } catch {
        // Weiter versuchen.
      }
    }

    for (const selector of [
      "#onetrust-accept-btn-handler",
      "[aria-label*='accept' i]",
      "button[title*='accept' i]",
    ]) {
      try {
        const element = page.locator(selector).first();
        if (await element.isVisible({ timeout: 500 })) {
          await element.click({ timeout: 1500 });
          return selector;
        }
      } catch {
        // Weiter versuchen.
      }
    }

    return null;
  }

  try {
    if (c.cmd === "state") {
      const cookies = await ctx.cookies();
      const domains = [...new Set(cookies.map(cookie => cookie.domain))].sort();
      console.log(`Profil: ${c.profile}`);
      console.log(`${cookies.length} Cookies über ${domains.length} Domains:`);
      domains.forEach(domain => console.log("  " + domain));
    } else if (c.cmd === "open" || c.cmd === "shot") {
      if (!c.target) throw new Error("URL fehlt");

      await page.goto(c.target, {
        waitUntil: "domcontentloaded",
        timeout: 60000,
      });
      await page.waitForTimeout(parseInt(c.wait, 10));

      const accepted = await acceptCookies(page);
      if (accepted) {
        console.log(`Cookie-Consent bestätigt via: ${accepted}`);
      }

      await page.waitForTimeout(1000);
      const out = c.out || path.join("/tmp", `browser-${Date.now()}.png`);
      await page.screenshot({ path: out, fullPage: c.full === "1" });
      console.log(`Screenshot: ${out}`);
      console.log(`URL final: ${page.url()}`);
    } else if (c.cmd === "login") {
      if (!c.target) throw new Error("URL fehlt");

      await page.goto(c.target, {
        waitUntil: "domcontentloaded",
        timeout: 60000,
      });
      await page.waitForTimeout(2500);
      await acceptCookies(page);

      if (c.user) {
        await page.locator(c["user-field"]).first().fill(c.user, { timeout: 8000 });
      }
      if (c.pass) {
        await page.locator(c["pass-field"]).first().fill(c.pass, { timeout: 8000 });
      }

      const out = c.out || path.join("/tmp", `login-${Date.now()}.png`);
      await page.screenshot({ path: out });
      console.log(
        `Login-Formular ausgefüllt (user=${c.user ? "gesetzt" : "-"}, pass=${c.pass ? "gesetzt" : "-"}). Screenshot: ${out}`
      );
      console.log("Absenden bewusst NICHT automatisch — nächster Schritt nach Sichtprüfung.");
    } else {
      console.log("Befehle: open <URL> | shot <URL> | login <URL> | state");
    }
  } finally {
    await ctx.close();
  }
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
JS

my $process = run "node", "-e", $driver, :in, :out, :err;
$process.in.print($payload);
$process.in.close;

my $stdout = $process.out.slurp;
my $stderr = $process.err.slurp;
print $stdout if $stdout.chars;
note $stderr if $stderr.chars;
exit($process.exitcode // 0);
