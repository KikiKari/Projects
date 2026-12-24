#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "744861e931f4edb5fdfef3f8d549ba8e8fb042f87d8e78efc59e8710d55c7bfb", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "perl6"}
# tiktok-get-stream.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

sub timestamp() {
    DateTime.now.utc.Str
}

sub emit-error-json(%data) {
    note to-json(%data);
}

my $raw-username = $*ARGS[0] // '';
unless $raw-username.chars {
    note 'Usage: raku tiktok-get-stream.raku <username>';
    exit 1;
}

my $username = $raw-username.subst(/^ \@+ /, '');
unless $username.chars {
    note 'Username must not be empty';
    exit 1;
}

my $load-limit = (%*ENV<TIKTOK_MAX_LOAD_PER_CPU> // '').Num;
if $load-limit.is-finite && $load-limit > 0 {
    my $load-average = 0;
    my $cpu-count = 1;

    if '/proc/loadavg'.IO.r {
        my @load-fields = '/proc/loadavg'.IO.slurp.words;
        $load-average = @load-fields[0].Num if @load-fields;
    }

    if '/proc/cpuinfo'.IO.r {
        my $detected = '/proc/cpuinfo'.IO.lines.grep(*.starts-with('processor')).elems;
        $cpu-count = $detected if $detected > 0;
    }

    my $normalized-load = $load-average / $cpu-count;
    if $normalized-load > $load-limit {
        note sprintf(
            'NODE_BUSY normalizedLoad=%.2f limit=%s',
            $normalized-load,
            $load-limit
        );
        exit 75;
    }
}

my $script-directory = $*PROGRAM.IO.absolute.parent;
my $checker-path = $script-directory.add('tiktok-check-profile.js');

sub verify-live-status(Str:D $name --> Bool) {
    my $process;
    try {
        $process = run 'node', $checker-path.Str, $name, :out, :err;
        my $stdout = $process.out.slurp;
        my $stderr = $process.err.slurp;
        my $output = $stdout.chars ?? $stdout !! $stderr;
        my $result = from-json($output);
        return ($result ~~ Associative) && ($result<isLive> // False) === True;
    }
    return False;
}

sub quality(Str:D $url --> Int) {
    my @ranks =
        ['_origin.', 600],
        ['_uhd_60.', 550],
        ['_uhd.', 540],
        ['_hd_60.', 500],
        ['_hd.', 450],
        ['_sd.', 350],
        ['_ld.', 250];

    for @ranks -> $entry {
        return $entry[1] if $url.contains($entry[0]);
    }

    if $url ~~ /(\d+) 'p'/ {
        return +$0;
    }
    return 0;
}

sub get-stream-url(Str:D $name --> Bool) {
    unless verify-live-status($name) {
        emit-error-json({
            username => $name,
            isLive => False,
            error => 'User is not currently live.',
            timestamp => timestamp()
        });
        return False;
    }

    my $browser-bridge = q:to/NODE/;
const { chromium } = require(require.resolve('playwright', { paths: [process.argv[1]] }));
const username = process.argv[2];

(async () => {
    let browser;
    try {
        browser = await chromium.launch({ headless: true });
        const context = await browser.newContext({
            userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
        });
        const page = await context.newPage();
        const flvUrls = [];

        page.on('request', request => {
            const url = request.url();
            if (url.includes('.flv') || url.includes('pull-flv')) {
                flvUrls.push({
                    url,
                    type: request.resourceType(),
                    timestamp: new Date().toISOString()
                });
            }
        });

        await page.goto(`https://www.tiktok.com/@${username}/live`, {
            waitUntil: 'load',
            timeout: 60000
        });

        await page.waitForTimeout(3000);

        const acceptButton = await page.$('button[data-e2e="cookie-banner-accept"]');
        if (acceptButton) {
            await acceptButton.click();
            await page.waitForTimeout(1000);
        }

        await page.waitForTimeout(8000);
        await page.waitForTimeout(10000);

        const video = await page.$('video');
        if (video) {
            await video.evaluate(v => v.play()).catch(() => {});
            await page.waitForTimeout(3000);
        }

        await browser.close();
        browser = null;
        process.stdout.write(JSON.stringify({ flvUrls }));
    } catch (error) {
        if (browser) {
            try {
                await browser.close();
            } catch (_) {}
        }
        process.stdout.write(JSON.stringify({
            error: error && error.message ? error.message : String(error)
        }));
    }
})();
NODE

    my $process;
    my $bridge-output = '';
    my $bridge-error = '';

    try {
        $process = run 'node', '-e', $browser-bridge,
            $script-directory.Str, $name, :out, :err;
        $bridge-output = $process.out.slurp;
        $bridge-error = $process.err.slurp;
    }

    unless $process.defined && $process.exitcode == 0 {
        my $message = $bridge-error.trim;
        $message = 'Browser process failed' unless $message.chars;
        emit-error-json({
            error => True,
            message => $message,
            timestamp => timestamp()
        });
        return False;
    }

    my $bridge-result;
    try {
        $bridge-result = from-json($bridge-output);
    }
    unless $bridge-result ~~ Associative {
        emit-error-json({
            error => True,
            message => 'Invalid response from browser process',
            timestamp => timestamp()
        });
        return False;
    }

    if $bridge-result<error>:exists {
        emit-error-json({
            error => True,
            message => $bridge-result<error>,
            timestamp => timestamp()
        });
        return False;
    }

    my @flv-urls = $bridge-result<flvUrls> // [];
    my @unique-urls;
    my %url-index;

    for @flv-urls -> $item {
        my $url = $item<url> // '';
        if %url-index{$url}:exists {
            @unique-urls[%url-index{$url}] = $item;
        } else {
            %url-index{$url} = @unique-urls.elems;
            @unique-urls.push($item);
        }
    }

    @unique-urls = @unique-urls.sort({
        quality($^b<url> // '') <=> quality($^a<url> // '')
    });

    if @unique-urls.elems {
        say to-json({
            username => $name,
            isLive => True,
            streamCount => @unique-urls.elems,
            streams => @unique-urls,
            vlcCommand => 'vlc "' ~ @unique-urls[0]<url> ~ '"',
            timestamp => timestamp()
        }, :pretty);
        return True;
    }

    emit-error-json({
        username => $name,
        isLive => False,
        error => 'No stream URLs found - user may not be live',
        timestamp => timestamp()
    });
    return False;
}

my $success = False;
try {
    $success = get-stream-url($username);
    CATCH {
        default {
            emit-error-json({
                error => True,
                message => .message,
                timestamp => timestamp()
            });
            exit 1;
        }
    }
}

exit($success ?? 0 !! 1);
