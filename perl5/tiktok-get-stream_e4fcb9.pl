#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "14e2c94b9a68c1ad8cb340e8ae9cab1bcc29361ccb8a7c991ac4ccd2b03a317e", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "perl5"}
# tiktok-get-stream.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use Fcntl qw(F_GETFL F_SETFL O_NONBLOCK);
use File::Basename qw(dirname);
use File::Spec;
use IO::Select;
use JSON::PP qw(decode_json encode_json);
use POSIX qw(_exit);
use Time::HiRes qw(time sleep);

use constant FALLBACK_TIMEOUT => 45;
use constant FALLBACK_MAX_OUTPUT => 1024 * 1024;

sub log_message {
    print STDERR $_[0], "\n";
}

sub timestamp {
    my @t = gmtime();
    return sprintf(
        '%04d-%02d-%02dT%02d:%02d:%02d.%03dZ',
        $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0],
        int((time() - int(time())) * 1000)
    );
}

sub normalize_username {
    my ($username) = @_;
    die "Invalid username\n" if !defined $username;

    $username =~ s/^\s+|\s+$//g;
    $username =~ s/^@//;
    die "Invalid username\n"
        if $username eq ''
        || length($username) > 24
        || $username !~ /\A[A-Za-z0-9._]+\z/;

    return $username;
}

sub enforce_load_limit {
    my ($name) = @_;
    my $limit = $ENV{TIKTOK_LOAD_LIMIT};
    return if !defined($limit) || $limit !~ /\A\d+\z/ || $limit == 0;

    my $file = $ENV{TIKTOK_LOAD_FILE};
    return if !defined($file) || !-e $file;

    if (open my $fh, '<', $file) {
        my $count = <$fh>;
        close $fh;
        if (defined($count) && $count =~ /\A\s*(\d+)/ && $1 >= $limit) {
            log_message("Load limit reached for $name.");
            exit 75;
        }
    }
}

sub forced_offline {
    my ($name, $username) = @_;
    my $forced = $ENV{TIKTOK_FORCE_OFFLINE} // '';
    return 0 if $forced eq '';

    return 1 if $forced eq '1' || lc($forced) eq 'true';
    return 1 if $forced eq $username || $forced eq "\@$username";

    my %forced_users = map { $_ => 1 } split /[\s,]+/, $forced;
    return $forced_users{$username} ? 1 : 0;
}

sub is_allowed_tiktok_flv {
    my ($url) = @_;
    return 0 if !defined($url) || $url !~ m{\Ahttps://}i;
    return 0 if $url !~ /\.flv(?:[?#]|\z)/i;
    return 0 if $url =~ /[\r\n\0]/;

    my ($host) = $url =~ m{\Ahttps://([^/:?#]+)}i;
    return 0 if !defined $host;
    $host = lc $host;

    return $host =~ /(?:^|\.)tiktokcdn\.com\z/
        || $host =~ /(?:^|\.)tiktokv\.com\z/
        || $host =~ /(?:^|\.)byteoversea\.com\z/
        || $host =~ /(?:^|\.)ibytedtos\.com\z/
        || $host =~ /(?:^|\.)muscdn\.com\z/
        || $host =~ /(?:^|\.)bytecdn\.cn\z/;
}

sub quality_key_from_url {
    my ($url) = @_;
    return 'original' if $url =~ /_origin\.flv/i;
    return '1080p60' if $url =~ /_uhd_60\.flv/i;
    return '720p60' if $url =~ /_hd_60\.flv/i;
    return '720p' if $url =~ /_hd\.flv/i;
    return '540p' if $url =~ /_sd\.flv/i;
    return '360p' if $url =~ /_ld\.flv/i;
    return 'unknown';
}

sub normalize_extractor_result {
    my ($value, $method, $username) = @_;
    $value = {} if ref($value) ne 'HASH';

    my %result = %{$value};
    $result{method} = $method if !defined $result{method};
    $result{username} = $username if !defined $result{username};

    if ($result{success}) {
        if (!is_allowed_tiktok_flv($result{url})) {
            return {
                success => JSON::PP::false,
                status => 'technical_error',
                method => $method,
                username => $username,
                message => 'Extractor returned a URL that is not an allowed HTTPS TikTok-CDN FLV URL.'
            };
        }
        $result{success} = JSON::PP::true;
        $result{status} = 'live' if !defined $result{status};
        $result{url} = "$result{url}";
        return \%result;
    }

    $result{success} = JSON::PP::false;
    $result{status} = 'technical_error' if !defined $result{status};
    return \%result;
}

sub classify_final_failure {
    my ($results) = @_;
    my @statuses = map {
        ref($_) eq 'HASH' && defined($_->{status}) ? $_->{status} : ''
    } @{$results};

    return 'overloaded' if grep { $_ eq 'overloaded' } @statuses;
    return 'restricted' if grep { $_ eq 'restricted' } @statuses;
    return 'offline' if grep { $_ eq 'offline' } @statuses;
    return 'quality_unavailable' if grep { $_ eq 'quality_unavailable' } @statuses;
    return 'dependency_missing' if grep { $_ eq 'dependency_missing' } @statuses;
    return 'technical_error';
}

sub exit_code_for_result {
    my ($result) = @_;
    return 0 if $result->{success};
    return 75 if ($result->{status} // '') eq 'overloaded';
    return 1 if ($result->{status} // '') =~ /\A(?:offline|restricted|quality_unavailable)\z/;
    return 2;
}

sub run_command {
    my ($argv, $timeout, $max_output) = @_;
    pipe(my $out_r, my $out_w) or return { code => 2, stdout => '', stderr => "pipe: $!" };
    pipe(my $err_r, my $err_w) or return { code => 2, stdout => '', stderr => "pipe: $!" };

    my $pid = fork();
    return { code => 2, stdout => '', stderr => "fork: $!" } if !defined $pid;

    if ($pid == 0) {
        eval { setpgrp(0, 0); };
        close $out_r;
        close $err_r;
        close STDIN;
        open STDIN, '<', '/dev/null' or _exit(127);
        open STDOUT, '>&', $out_w or _exit(127);
        open STDERR, '>&', $err_w or _exit(127);
        close $out_w;
        close $err_w;
        exec { $argv->[0] } @{$argv};
        print STDERR "exec failed: $!\n";
        _exit(127);
    }

    close $out_w;
    close $err_w;

    my $flags = fcntl($out_r, F_GETFL, 0);
    fcntl($out_r, F_SETFL, $flags | O_NONBLOCK) if defined $flags;
    $flags = fcntl($err_r, F_GETFL, 0);
    fcntl($err_r, F_SETFL, $flags | O_NONBLOCK) if defined $flags;

    my $select = IO::Select->new($out_r, $err_r);
    my %which = (fileno($out_r) => 'stdout', fileno($err_r) => 'stderr');
    my %data = (stdout => '', stderr => '');
    my $overflow = 0;
    my $timed_out = 0;
    my $start = time();
    my $term_at;

    while ($select->count) {
        my $now = time();
        if (!$timed_out && $now - $start >= $timeout) {
            $timed_out = 1;
            $term_at = $now;
            kill 'TERM', -$pid;
        } elsif ($timed_out && defined($term_at) && $now - $term_at >= 3) {
            kill 'KILL', -$pid;
            $term_at = undef;
        }

        for my $fh ($select->can_read(0.1)) {
            my $buffer = '';
            my $read = sysread($fh, $buffer, 65536);
            if (!defined($read) && ($!{EAGAIN} || $!{EWOULDBLOCK})) {
                next;
            }
            if (!defined($read) || $read == 0) {
                $select->remove($fh);
                close $fh;
                next;
            }

            my $channel = $which{fileno($fh)} // 'stderr';
            if (length($data{$channel}) + $read > $max_output) {
                $overflow = 1;
                kill 'TERM', -$pid;
                next;
            }
            $data{$channel} .= $buffer;
        }
    }

    waitpid($pid, 0);
    my $status = $?;
    my $code = ($status & 127) ? 2 : ($status >> 8);

    if ($overflow) {
        return { code => 2, stdout => '', stderr => 'fallback output exceeded limit' };
    }
    if ($timed_out) {
        $data{stderr} .= "\nfallback timeout";
        $data{stderr} =~ s/^\s+|\s+$//g;
        return { code => 2, stdout => $data{stdout}, stderr => $data{stderr} };
    }

    for my $key (qw(stdout stderr)) {
        $data{$key} =~ s/^\s+|\s+$//g;
    }
    return { code => $code, stdout => $data{stdout}, stderr => $data{stderr} };
}

sub parse_fallback_result {
    my ($method, $username, $execution) = @_;

    for my $text ($execution->{stdout}, $execution->{stderr}) {
        next if !defined($text) || $text eq '';
        my $value = eval { decode_json($text) };
        if (!$@ && ref($value) eq 'HASH') {
            return normalize_extractor_result($value, $method, $username);
        }
    }

    return normalize_extractor_result({
        success => JSON::PP::false,
        status => $execution->{code} == 75 ? 'overloaded' : 'technical_error',
        method => $method,
        username => $username,
        message => $execution->{stderr} || "fallback exited $execution->{code}"
    }, $method, $username);
}

my $playwright_helper = <<'JAVASCRIPT';
const { chromium } = require('playwright');
const fs = require('fs');

const username = process.argv[1];
const qualityPreference = process.argv[2];

function isoNow() {
    return new Date().toISOString();
}
function humanDelay(min = 2000, max = 4000) {
    return Math.floor(Math.random() * (max - min + 1)) + min;
}
function allowedUrl(url) {
    if (!/^https:\/\//i.test(url) || !/\.flv(?:[?#]|$)/i.test(url)) return false;
    let host;
    try { host = new URL(url).hostname.toLowerCase(); } catch (_) { return false; }
    return /(^|\.)tiktokcdn\.com$/.test(host)
        || /(^|\.)tiktokv\.com$/.test(host)
        || /(^|\.)byteoversea\.com$/.test(host)
        || /(^|\.)ibytedtos\.com$/.test(host)
        || /(^|\.)muscdn\.com$/.test(host)
        || /(^|\.)bytecdn\.cn$/.test(host);
}
function successfulStreamResponse(status, url) {
    return status >= 200 && status < 300 && allowedUrl(url);
}
function qualityKeyFromUrl(url) {
    if (/_origin\.flv/i.test(url)) return 'original';
    if (/_uhd_60\.flv/i.test(url)) return '1080p60';
    if (/_hd_60\.flv/i.test(url)) return '720p60';
    if (/_hd\.flv/i.test(url)) return '720p';
    if (/_sd\.flv/i.test(url)) return '540p';
    if (/_ld\.flv/i.test(url)) return '360p';
    return 'unknown';
}
async function handlePopups(page) {
    let closed = false;
    const selectors = [
        'button:has-text("Verstanden")', '[data-e2e="cookie-banner-accept"]',
        'button:has-text("Accept")', 'button:has-text("Akzeptieren")',
        'button:has-text("Alle akzeptieren")', 'button:has-text("Allow all")',
        'button:has-text("Accept all")', '[data-testid="cookie-policy-banner-accept"]'
    ];
    for (const sel of selectors) {
        try {
            const btn = await page.waitForSelector(sel, { state: 'visible', timeout: 3000 });
            if (btn) {
                await btn.click();
                await page.waitForTimeout(humanDelay(1000, 2000));
                closed = true;
                break;
            }
        } catch (_) {}
    }
    try {
        const loginText = await page.$('text="Bei TikTok anmelden"');
        if (loginText) {
            const closeBtn = await page.$('div[role="dialog"] [aria-label="Close"], div[role="dialog"] button[aria-label="Schließen"], div[role="dialog"] svg');
            if (closeBtn) {
                await closeBtn.click();
                await page.waitForTimeout(humanDelay(1000, 2000));
                closed = true;
            }
        }
    } catch (_) {}
    try {
        const skipBtn = await page.$('button:has-text("Jetzt nicht"), button:has-text("Not now")');
        if (skipBtn) {
            await skipBtn.click();
            await page.waitForTimeout(humanDelay(1000, 2000));
            closed = true;
        }
    } catch (_) {}
    return closed;
}
async function checkRestrictions(page) {
    const selectors = [
        'text="Bei TikTok anmelden"',
        'text=/Dieses LIVE enthält Themen/',
        'text="Melde dich an für das vollständige Erlebnis"',
        'text=/Melde dich an für das volle/',
        'text="Log in to TikTok"',
        'text=/mature content/',
        'text=/age-restricted/'
    ];
    for (const sel of selectors) {
        try {
            const el = await page.$(sel);
            if (el && await el.isVisible()) {
                return { restricted: true, reason: sel.replace('text=', '').replace(/[\/"]/g, '') };
            }
        } catch (_) {}
    }
    return { restricted: false, reason: null };
}
async function main() {
    let browser;
    try {
        const executable = chromium.executablePath();
        fs.accessSync(executable, fs.constants.X_OK);
    } catch (error) {
        return {
            success: false, method: 'playwright', status: 'dependency_missing',
            error: `Playwright Chromium unavailable: ${error.message}`
        };
    }

    try {
        browser = await chromium.launch({
            headless: true,
            args: ['--no-sandbox', '--disable-setuid-sandbox', '--disable-gpu', '--disable-dev-shm-usage']
        });
        const context = await browser.newContext({
            userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            viewport: { width: 1920, height: 1080 }
        });
        const page = await context.newPage();
        const collectedUrls = [];

        page.on('response', response => {
            try {
                const url = response.url();
                const status = response.status();
                if (collectedUrls.length < 100 && successfulStreamResponse(status, url)) {
                    collectedUrls.push({ url, status, timestamp: isoNow() });
                }
            } catch (_) {}
        });

        await page.goto(`https://www.tiktok.com/@${username}/live`, {
            waitUntil: 'domcontentloaded',
            timeout: 30000
        });
        await handlePopups(page);
        await page.waitForTimeout(humanDelay(3000, 5000));
        try { await page.waitForLoadState('networkidle', { timeout: 10000 }); } catch (_) {}

        const restrictions = await checkRestrictions(page);
        if (restrictions.restricted) {
            console.error(`Playwright: Stream restricted - ${restrictions.reason}`);
            return {
                success: false, method: 'playwright', status: 'restricted',
                restricted: true, reason: restrictions.reason
            };
        }

        try {
            const video = await page.$('video');
            if (video) await video.evaluate(v => v.play()).catch(() => {});
        } catch (_) {}

        await page.waitForTimeout(humanDelay(8000, 12000));
        await handlePopups(page);
        await page.waitForTimeout(humanDelay(3000, 5000));

        const restrictions2 = await checkRestrictions(page);
        if (restrictions2.restricted) {
            console.error(`Playwright: Stream became restricted after wait - ${restrictions2.reason}`);
            return {
                success: false, method: 'playwright', status: 'restricted',
                restricted: true, reason: restrictions2.reason
            };
        }

        if (collectedUrls.length === 0) {
            console.error('Playwright: No FLV URLs captured via network monitoring.');
            return {
                success: false, method: 'playwright', status: 'offline',
                restricted: false, reason: 'No FLV URLs found'
            };
        }

        const unique = new Map();
        for (const item of collectedUrls) {
            unique.set(item.url.split('?')[0], item);
        }
        const uniqueUrls = [...unique.values()];
        const qualityOrder = {
            original: ['_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
            '1080p60': ['_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
            '720p60': ['_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
            '720p': ['_hd.flv', '_sd.flv', '_ld.flv'],
            '540p': ['_sd.flv', '_ld.flv'],
            '360p': ['_ld.flv'],
            auto: ['_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv']
        }[qualityPreference];

        let bestUrl = null;
        for (const suffix of qualityOrder) {
            bestUrl = uniqueUrls.find(item => item.url.includes(suffix));
            if (bestUrl) break;
        }
        if (!bestUrl && (qualityPreference === 'auto' || qualityPreference === 'original')) {
            bestUrl = uniqueUrls[0];
        }
        if (!bestUrl) {
            return {
                success: false, method: 'playwright', status: 'quality_unavailable',
                reason: `Requested quality ${qualityPreference} was not captured in this fresh browser session`
            };
        }

        return {
            success: true, status: 'live', method: 'playwright', username,
            url: bestUrl.url, quality: qualityPreference,
            allUrls: uniqueUrls.map(item => ({ url: item.url, quality: qualityKeyFromUrl(item.url) })),
            allUrlsCount: uniqueUrls.length,
            timestamp: isoNow()
        };
    } catch (error) {
        console.error(`Playwright error: ${error.message}`);
        return {
            success: false, method: 'playwright', status: 'technical_error',
            error: error.message
        };
    } finally {
        if (browser) await browser.close();
    }
}
main().then(result => {
    process.stdout.write(JSON.stringify(result));
}).catch(error => {
    process.stderr.write(`Unhandled Playwright error: ${error.message}\n`);
    process.stdout.write(JSON.stringify({
        success: false, method: 'playwright', status: 'technical_error',
        error: error.message
    }));
});
JAVASCRIPT

sub extract_with_playwright {
    my ($username, $quality) = @_;

    my $execution = run_command(
        ['node', '-e', $playwright_helper, $username, $quality],
        120,
        FALLBACK_MAX_OUTPUT
    );

    my $value = eval { decode_json($execution->{stdout}) };
    if (!$@ && ref($value) eq 'HASH') {
        return normalize_extractor_result($value, 'playwright', $username);
    }

    my $message = $execution->{stderr} || "Playwright helper exited $execution->{code}";
    return normalize_extractor_result({
        success => JSON::PP::false,
        method => 'playwright',
        status => $message =~ /Cannot find module ['"]playwright['"]/i
            ? 'dependency_missing' : 'technical_error',
        error => $message
    }, 'playwright', $username);
}

sub try_streamlink {
    my ($directory, $username, $quality) = @_;
    my $script = File::Spec->catfile($directory, 'extraction-methods', 'extract-tiktok-streamlink.sh');
    my $execution = run_command(['bash', $script, $username, $quality, '--json'],
        FALLBACK_TIMEOUT, FALLBACK_MAX_OUTPUT);
    return parse_fallback_result('streamlink', $username, $execution);
}

sub try_yt_dlp {
    my ($directory, $username, $quality) = @_;
    my %formats = (
        original => 'hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld',
        '1080p60' => 'hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
        '720p60' => 'hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
        '720p' => 'hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld',
        '540p' => 'hls-sd/hls-ld/flv-sd/flv-ld',
        '360p' => 'hls-ld/flv-ld',
        auto => 'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld'
    );
    my $script = File::Spec->catfile($directory, 'extraction-methods', 'extract-tiktok-yt-dlp.sh');
    my $execution = run_command(['bash', $script, $username, $formats{$quality}, '--json'],
        FALLBACK_TIMEOUT, FALLBACK_MAX_OUTPUT);
    return parse_fallback_result('yt-dlp', $username, $execution);
}

sub get_stream_url {
    my ($directory, $username, $quality) = @_;
    my $started_at = timestamp();

    log_message("[1/3] Trying Playwright for \@$username...");
    my $pw_result = extract_with_playwright($username, $quality);
    if ($pw_result->{success}) {
        $pw_result->{timestamp} = $started_at;
        return $pw_result;
    }
    return $pw_result
        if ($pw_result->{status} // '') eq 'restricted'
        || ($pw_result->{status} // '') eq 'overloaded';
    log_message('Playwright result: ' . ($pw_result->{reason} || $pw_result->{error} || 'failed'));

    log_message("[2/3] Trying streamlink for \@$username (quality: $quality)...");
    my $sl_result = try_streamlink($directory, $username, $quality);
    return $sl_result if $sl_result->{success};
    return $sl_result
        if ($sl_result->{status} // '') eq 'restricted'
        || ($sl_result->{status} // '') eq 'overloaded';
    log_message('Streamlink result: ' . ($sl_result->{message} || $sl_result->{error} || 'failed'));

    log_message("[3/3] Trying yt-dlp for \@$username...");
    my $yt_result = try_yt_dlp($directory, $username, $quality);
    return $yt_result if $yt_result->{success};
    return $yt_result
        if ($yt_result->{status} // '') eq 'restricted'
        || ($yt_result->{status} // '') eq 'overloaded';
    log_message('yt-dlp result: ' . ($yt_result->{message} || $yt_result->{error} || 'failed'));

    return {
        success => JSON::PP::false,
        status => classify_final_failure([$pw_result, $sl_result, $yt_result]),
        username => $username,
        message => 'All extraction methods failed (Playwright, streamlink, yt-dlp).',
        playwrightReason => $pw_result->{reason} || $pw_result->{error},
        streamlinkReason => $sl_result->{message} || $sl_result->{error},
        ytdlpReason => $yt_result->{message} || $yt_result->{error},
        timestamp => $started_at
    };
}

sub main {
    if (@ARGV < 1) {
        print STDERR "Usage: perl tiktok-get-stream.pl <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]\n";
        return 1;
    }

    my $username = eval { normalize_username($ARGV[0]) };
    if ($@) {
        my $error = $@;
        $error =~ s/\s+\z//;
        print STDERR "$error\n";
        return 64;
    }

    enforce_load_limit('playwright_streamlink_ytdlp');
    return 1 if forced_offline('playwright_streamlink_ytdlp', $username);

    my ($quality) = grep { !/^--/ } @ARGV[1 .. $#ARGV];
    $quality = 'auto' if !defined $quality;
    my $json_output = grep { $_ eq '--json' } @ARGV;

    my %valid_quality = map { $_ => 1 } qw(original 1080p60 720p60 720p 540p 360p auto);
    if (!$valid_quality{$quality}) {
        print STDERR "Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto\n";
        return 64;
    }

    my $script_path = abs_path($0) // $0;
    my $directory = dirname($script_path);

    my $result = eval { get_stream_url($directory, $username, $quality) };
    if ($@) {
        my $error = $@;
        $error =~ s/\s+\z//;
        print STDERR "Unhandled error: $error\n";
        return 2;
    }

    if ($json_output) {
        print JSON::PP->new->canonical(0)->pretty(1)->encode($result);
    } elsif ($result->{success}) {
        print $result->{url}, "\n";
    } else {
        print STDERR ($result->{message} // ''), "\n";
    }

    return exit_code_for_result($result);
}

exit main();
