#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "90c96f4a25019f337292b66a655c6a597cef03b0fe96fdc71f2359abcfd4bcca", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "perl5"}
# tiktok-check-profile.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Carp qw(longmess);
use HTTP::Tiny;
use IO::Socket::INET;
use JSON::PP qw(encode_json decode_json);
use MIME::Base64 qw(decode_base64);
use POSIX qw(strftime);
use Time::HiRes qw(sleep time);
use Fcntl qw(:DEFAULT);

my $raw_username = $ARGV[0];

if (!defined($raw_username) || $raw_username eq '') {
    print STDERR "Usage: perl tiktok-check-profile.pl <username>\n";
    exit 1;
}

my $username = $raw_username;
$username =~ s/^@+//;

if ($username eq '') {
    print STDERR "Username must not be empty\n";
    exit 1;
}

sub timestamp {
    my $now = time();
    my $seconds = int($now);
    my $milliseconds = int(($now - $seconds) * 1000);
    return strftime('%Y-%m-%dT%H:%M:%S', gmtime($seconds))
        . sprintf('.%03dZ', $milliseconds);
}

sub cpu_count {
    my $count = 0;

    if (open my $fh, '<', '/proc/cpuinfo') {
        while (my $line = <$fh>) {
            $count++ if $line =~ /^processor\s*:/;
        }
        close $fh;
    }

    return $count > 0 ? $count : 1;
}

sub reject_busy_node {
    my $raw_limit = $ENV{TIKTOK_MAX_LOAD_PER_CPU};
    return if !defined $raw_limit;

    my $limit;
    if ($raw_limit =~ /^\s*[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?\s*$/) {
        $limit = 0 + $raw_limit;
    }
    else {
        return;
    }

    return if $limit <= 0;

    my $load = 0;
    if (open my $fh, '<', '/proc/loadavg') {
        my $line = <$fh>;
        close $fh;
        ($load) = split /\s+/, $line if defined $line;
    }

    my $normalized_load = $load / cpu_count();
    if ($normalized_load > $limit) {
        print STDERR sprintf(
            "NODE_BUSY normalizedLoad=%.2f limit=%s\n",
            $normalized_load,
            $limit
        );
        exit 75;
    }
}

reject_busy_node();

my $driver_pid;
my $session_id;
my $http;
my $base_url;

sub wd_request {
    my ($method, $path, $payload) = @_;

    my %options = (
        headers => { 'Content-Type' => 'application/json' },
        timeout => 40,
    );
    $options{content} = encode_json($payload) if defined $payload;

    my $response = $http->request($method, $base_url . $path, \%options);
    die "WebDriver request failed: $response->{status} $response->{reason}"
        if !$response->{success};

    my $decoded = eval { decode_json($response->{content}) };
    die "Invalid WebDriver response: $response->{content}" if $@;

    if (ref($decoded) eq 'HASH'
        && ref($decoded->{value}) eq 'HASH'
        && defined $decoded->{value}{error}) {
        my $message = $decoded->{value}{message} // $decoded->{value}{error};
        die "WebDriver error: $message";
    }

    return $decoded->{value};
}

sub execute_script {
    my ($script, $args) = @_;
    return wd_request(
        'POST',
        "/session/$session_id/execute/sync",
        { script => $script, args => $args // [] }
    );
}

sub cleanup {
    if (defined $session_id && defined $http && defined $base_url) {
        eval {
            wd_request('DELETE', "/session/$session_id", undef);
            1;
        };
        $session_id = undef;
    }

    if (defined $driver_pid) {
        kill 'TERM', $driver_pid;
        waitpid($driver_pid, 0);
        $driver_pid = undef;
    }
}

sub start_chromedriver {
    my $port = 20000 + ($$ % 30000);
    $base_url = "http://127.0.0.1:$port";
    $http = HTTP::Tiny->new(timeout => 2);

    my $pid = fork();
    die "Could not start chromedriver: $!" if !defined $pid;

    if ($pid == 0) {
        open STDOUT, '>', '/dev/null';
        open STDERR, '>', '/dev/null';
        exec 'chromedriver', "--port=$port", '--allowed-ips=127.0.0.1';
        exit 127;
    }

    $driver_pid = $pid;
    $http = HTTP::Tiny->new(timeout => 40);

    my $ready = 0;
    for (1 .. 50) {
        my $probe = HTTP::Tiny->new(timeout => 1)->get("$base_url/status");
        if ($probe->{success}) {
            $ready = 1;
            last;
        }
        sleep 0.1;
    }
    die "chromedriver did not become ready" if !$ready;

    my $capabilities = {
        capabilities => {
            alwaysMatch => {
                browserName => 'chrome',
                'goog:chromeOptions' => {
                    args => [
                        '--headless=new',
                        '--no-sandbox',
                        '--disable-dev-shm-usage',
                        '--window-size=1920,1080',
                        '--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                    ],
                },
            },
        },
    };

    my $value = wd_request('POST', '/session', $capabilities);
    if (ref($value) eq 'HASH') {
        $session_id = $value->{sessionId};
    }
    die "WebDriver did not return a session ID" if !defined $session_id;
}

sub check_live_status {
    my ($profile_username) = @_;

    start_chromedriver();

    wd_request(
        'POST',
        "/session/$session_id/timeouts",
        { pageLoad => 30000, script => 30000, implicit => 0 }
    );

    wd_request(
        'POST',
        "/session/$session_id/url",
        { url => "https://www.tiktok.com/\@$profile_username" }
    );

    sleep 2;

    # DSGVO-Banner schließen – mehrere Varianten probieren.
    # Variante 1: „Verstanden“-Button (deutsch).
    my $first_cookie_click = execute_script(<<'JS');
const candidates = Array.from(document.querySelectorAll(
  'button, [data-e2e="cookie-banner-accept"]'
));
const button = candidates.find(el => {
  const text = (el.innerText || el.textContent || '').trim();
  return text.includes('Verstanden')
      || el.matches('[data-e2e="cookie-banner-accept"]')
      || text.includes('Accept');
});
if (button) {
  try { button.click(); } catch (_) {}
  return true;
}
return false;
JS

    sleep 1 if $first_cookie_click;

    # Variante 2: Weitere Cookie-Buttons.
    my $second_cookie_click = execute_script(<<'JS');
const selectors = [
  'button',
  '[data-testid="cookie-policy-banner-accept"]'
];
const matches = [
  'Akzeptieren',
  'Alle akzeptieren',
  'Allow all',
  'Accept all'
];
for (const selector of selectors) {
  for (const el of document.querySelectorAll(selector)) {
    const text = (el.innerText || el.textContent || '').trim();
    const matchingText = matches.some(value => text.includes(value));
    const specialButton = el.matches('button.TUXButton')
      && text.includes('Accept');
    const specialTestId = el.matches(
      '[data-testid="cookie-policy-banner-accept"]'
    );
    if (matchingText || specialButton || specialTestId) {
      try { el.click(); } catch (_) {}
      return true;
    }
  }
}
return false;
JS

    sleep 0.5 if $second_cookie_click;

    # Auf den vollständigen Seitenaufbau warten.
    sleep 3;

    # Zusätzlich auf Netzwerkruhe für API-Aufrufe warten.
    my $network_quiet = execute_script('return performance.getEntriesByType("resource").length;');
    my $quiet_since = time();
    my $deadline = time() + 5;
    while (time() < $deadline) {
        sleep 0.25;
        my $current = execute_script('return performance.getEntriesByType("resource").length;');
        if (defined($current) && defined($network_quiet) && $current != $network_quiet) {
            $network_quiet = $current;
            $quiet_since = time();
        }
        last if time() - $quiet_since >= 0.5;
    }

    # Noch kurz auf die Live-Status-Prüfung durch TikTok warten.
    sleep 2;

    if (defined $ENV{DEBUG} && $ENV{DEBUG} eq '1') {
        my $image = wd_request('GET', "/session/$session_id/screenshot", undef);
        if (defined $image) {
            open my $fh, '>', "/tmp/tiktok-$profile_username.png"
                or die "Could not write screenshot: $!";
            binmode $fh;
            print {$fh} decode_base64($image);
            close $fh or die "Could not close screenshot: $!";
        }
    }

    my $indicators = execute_script(<<'JS', [$profile_username]);
const username = arguments[0];
const scopes = Array.from(document.querySelectorAll(
  '[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]'
));

function isVisible(el) {
  if (!el) return false;
  const style = window.getComputedStyle(el);
  if (style.display === 'none'
      || style.visibility === 'hidden'
      || Number(style.opacity) === 0) return false;
  const rect = el.getBoundingClientRect();
  return rect.width > 0 && rect.height > 0;
}

function scopedElements(selector) {
  const found = [];
  for (const scope of scopes) {
    if (scope.matches(selector)) found.push(scope);
    found.push(...scope.querySelectorAll(selector));
  }
  return found;
}

// Indikator 1: Profilgebundenes Live-Icon.
const liveIcon = scopedElements('[data-e2e="live-icon"]')
  .find(isVisible) || null;
const liveIconVisible = isVisible(liveIcon);

// Indikator 2: LIVE-Text oder -Badge im Profilbereich.
let liveBadge = null;
for (const scope of scopes) {
  const candidates = [scope, ...scope.querySelectorAll('*')];
  liveBadge = candidates.find(el =>
    (el.innerText || el.textContent || '').trim() === 'LIVE'
    && isVisible(el)
  ) || null;
  if (liveBadge) break;
}
const liveBadgeVisible = isVisible(liveBadge);

// Indikator 3: Roter Rahmen um das Profilbild.
const profileSelectors = [
  'img[data-e2e="avatar"]',
  'div[data-e2e="profile-avatar"] img',
  '[data-e2e="creator-page-header"] img[alt*="profile"]'
];
let hasLiveBorder = false;
for (const selector of profileSelectors) {
  const profileImg = document.querySelector(selector);
  if (!profileImg) continue;

  const computed = window.getComputedStyle(profileImg);
  const parent = profileImg.parentElement;
  const parentComputed = parent ? window.getComputedStyle(parent) : null;
  const styles = {
    borderColor: computed.borderColor,
    outlineColor: computed.outlineColor,
    boxShadow: computed.boxShadow,
    parentBorderColor: parentComputed ? parentComputed.borderColor : null
  };

  const redIndicators = [
    styles.borderColor,
    styles.outlineColor,
    styles.parentBorderColor
  ];
  for (const color of redIndicators) {
    if (color && (
      color.includes('255')
      || color.includes('red')
      || color.includes('rgb(254')
      || color.includes('fe2c55')
      || color.includes('#fe2c')
    )) {
      hasLiveBorder = true;
      break;
    }
  }

  if (styles.boxShadow
      && (styles.boxShadow.includes('255')
          || styles.boxShadow.includes('254'))) {
    hasLiveBorder = true;
  }
  if (hasLiveBorder) break;
}

// Indikator 4: Profilgebundener Live-Link.
const liveLink = Array.from(document.querySelectorAll('a[href]')).some(
  el => el.getAttribute('href').includes('/@' + username + '/live')
);
const hasLiveLink = liveLink;

// Indikator 5: Pulsierender roter Punkt oder Live-Badge im Profilbereich.
const liveIndicator = scopedElements(
  '[class*="live-indicator"], div[class*="LiveBadge"]'
).find(isVisible) || null;
const liveIndicatorVisible = isVisible(liveIndicator);

return {
  liveIcon: liveIconVisible,
  liveBadge: liveBadgeVisible,
  liveBorder: hasLiveBorder,
  liveLink: hasLiveLink,
  liveIndicator: liveIndicatorVisible
};
JS

    my $is_live = $indicators->{liveIcon}
        || $indicators->{liveBadge}
        || $indicators->{liveBorder}
        || $indicators->{liveLink}
        || $indicators->{liveIndicator};

    print encode_json({
        username => $profile_username,
        isLive => $is_live ? JSON::PP::true : JSON::PP::false,
        timestamp => timestamp(),
        indicators => {
            liveIcon => $indicators->{liveIcon} ? JSON::PP::true : JSON::PP::false,
            liveBadge => $indicators->{liveBadge} ? JSON::PP::true : JSON::PP::false,
            liveBorder => $indicators->{liveBorder} ? JSON::PP::true : JSON::PP::false,
            liveLink => $indicators->{liveLink} ? JSON::PP::true : JSON::PP::false,
            liveIndicator => $indicators->{liveIndicator} ? JSON::PP::true : JSON::PP::false,
        },
    }) . "\n";

    return $is_live ? 1 : 0;
}

my $is_live;
my $ok = eval {
    $is_live = check_live_status($username);
    1;
};

if (!$ok) {
    my $error = $@ || 'Unknown error';
    $error =~ s/\s+\z//;
    cleanup();

    print STDERR encode_json({
        error => JSON::PP::true,
        message => $error,
        stack => longmess($error),
        timestamp => timestamp(),
    }) . "\n";
    exit 1;
}

cleanup();
exit($is_live ? 0 : 1);
