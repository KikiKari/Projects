#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "77a502a6f95dd56e266cf5a6f16df7f32e6c38ffe8526b511e2584ee73dfdaec", "source_sha256": "fecaa7522aec9008996f5664c745893f7fb7a2a4a3134a9f2855acde7f79596c", "target_language": "perl6"}
# extract-tiktok-streamlink.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/extraction-methods/extract-tiktok-streamlink.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

sub timestamp-utc() {
    my $now = DateTime.now(:timezone(0));
    sprintf(
        '%04d-%02d-%02dT%02d:%02d:%02dZ',
        $now.year, $now.month, $now.day,
        $now.hour, $now.minute, $now.second.Int
    );
}

sub emit-json(*@values) {
    my @keys = <success method username url quality author title error timestamp status>;
    my %payload;
    for @keys Z @values -> ($key, $value) {
        %payload{$key} = $value if $value ne '';
    }
    %payload<success> = %payload<success>.lc eq 'true'
        if %payload<success>:exists;
    to-json(%payload);
}

sub find-streamlink() {
    for (%*ENV<PATH> // '').split(':') -> $directory {
        my $candidate = ($directory || '.') ~ '/streamlink';
        return $candidate if try { $candidate.IO.x } // False;
    }
    Nil;
}

sub python-truth($value) {
    return False unless $value.defined;
    return False if $value ~~ Bool && !$value;
    return False if $value ~~ Str && $value eq '';
    return False if $value ~~ Numeric && $value == 0;
    return True;
}

sub python-string($value) {
    return 'None' unless $value.defined;
    return $value ?? 'True' !! 'False' if $value ~~ Bool;
    $value.Str;
}

my $username = $*ARGS[0].subst(/^'@'/, '');
my $quality = ($*ARGS[1] // '') || 'best';
my $json-flag = ($*ARGS[2] // '') || '';
my $timestamp = timestamp-utc();

unless $username ~~ /^ <[A..Za..z0..9._]> ** 1..24 $/ {
    note 'Invalid TikTok username';
    exit 64;
}

unless $quality ~~ /^(best|worst|original|1080p60|720p60|720p|540p|360p|auto)$/ {
    note 'Invalid stream quality';
    exit 64;
}

my $load-per-cpu = 0e0;
try {
    my @load = '/proc/loadavg'.IO.slurp.split(/\s+/);
    my $load = @load[0].Num;
    my $cpu-count = 0;
    if '/proc/cpuinfo'.IO.e {
        $cpu-count = '/proc/cpuinfo'.IO.slurp.lines.grep(* ~~ /^ 'processor' ':' /).elems;
    }
    $cpu-count = 1 if $cpu-count < 1;
    $load-per-cpu = $load / $cpu-count;
}

my $max-load = (%*ENV<TIKTOK_MAX_LOAD_PER_CPU> // '1.5').Num;
if $load-per-cpu > $max-load {
    note emit-json('false', 'streamlink', $username, '', $quality, '', '',
        'host overloaded', $timestamp, 'overloaded');
    exit 75;
}

my $streamlink = find-streamlink();
unless $streamlink.defined {
    note emit-json('false', 'streamlink', $username, '', $quality, '', '',
        'streamlink not installed', $timestamp, 'dependency_missing');
    exit 2;
}

my $live-url = "https://www.tiktok.com/\@$username/live";
my $selector = do given $quality {
    when 'original' { 'origin,uhd_60,hd_60,hd,sd,ld,best,worst' }
    when 'auto'     { 'best,origin,uhd_60,hd_60,hd,sd,ld,worst' }
    when '1080p60'  { 'uhd_60,hd_60,hd,sd,ld,worst' }
    when '720p60'   { 'hd_60,hd,sd,ld,worst' }
    when '720p'     { 'hd,sd,ld,worst' }
    when '540p'     { 'sd,ld,worst' }
    when '360p'     { 'ld,worst' }
    default         { $quality }
};

my $output = '';
my $exit-code = 127;
try {
    my $proc = run $streamlink, '--json', $live-url, $selector,
        :out, :err('/dev/null');
    $output = $proc.out.slurp;
    $exit-code = $proc.exitcode;
}

if $exit-code != 0 || $output eq '' {
    my $url = '';
    my $fallback-code = 127;
    try {
        my $proc = run $streamlink, '--stream-url', $live-url, $selector,
            :out, :err('/dev/null');
        $url = $proc.out.slurp;
        $fallback-code = $proc.exitcode;
    }
    if $fallback-code != 0 || $url eq '' {
        note emit-json('false', 'streamlink', $username, '', $quality, '', '',
            'streamlink failed or no stream found', $timestamp, 'offline');
        exit 1;
    }

    if $json-flag eq '--json' {
        print emit-json('true', 'streamlink', $username, $url.chomp, $quality,
            '', '', '', $timestamp, 'live'), "\n";
    } else {
        say $url.chomp;
    }
    exit 0;
}

my ($url, $author, $title);
my $parse-error = False;
try {
    CATCH {
        default { $parse-error = True }
    }

    my $data = from-json($output);
    die 'invalid data' unless $data ~~ Associative;

    $url = $data<url> // '';
    my $streams = $data<streams> // {};
    if !python-truth($url) && $streams ~~ Associative {
        my @keys = ('best', 'worst', $streams.keys);
        for @keys -> $key {
            my $value = $streams{$key};
            if $value ~~ Associative && python-truth($value<url>) {
                $url = $value<url>;
                last;
            }
        }
    }

    my $metadata = $data<metadata> // {};
    die 'invalid metadata' unless $metadata ~~ Associative;
    $author = $metadata<author> // '';
    $title = $metadata<title> // '';
}
if $parse-error {
    note emit-json('false', 'streamlink', $username, '', $quality, '', '',
        'invalid streamlink JSON', $timestamp, 'technical_error');
    exit 2;
}

$url = python-string($url);
$author = python-string($author);
$title = python-string($title);

if $url eq '' {
    note emit-json('false', 'streamlink', $username, '', $quality, $author, $title,
        'could not extract stream URL', $timestamp, 'offline');
    exit 1;
}

if $json-flag eq '--json' {
    print emit-json('true', 'streamlink', $username, $url, $quality,
        $author, $title, '', $timestamp, 'live'), "\n";
} else {
    say $url;
}
