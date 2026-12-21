#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "f4ec5f1e9f3f3b67cb5c9cdea1fc86de9cd94030f20baed664fb31259def80e6", "source_sha256": "b00f64d55d344bbcc351ae7ade12137f0d9293b556aa0881ede43bef5bcb778b", "target_language": "perl6"}
# extract-tiktok-yt-dlp.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/extraction-methods/extract-tiktok-yt-dlp.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

class JSONParser {
    has Str $.source;
    has Int $!pos = 0;

    method parse() {
        self.ws;
        my $value = self.value;
        self.ws;
        die "Trailing data in JSON" if $!pos < $.source.chars;
        $value
    }

    method ws() {
        while $!pos < $.source.chars {
            my $char = $.source.substr($!pos, 1);
            last unless $char eq ' ' || $char eq "\t" || $char eq "\r" || $char eq "\n";
            $!pos++;
        }
    }

    method string() {
        die "Expected JSON string" unless $.source.substr($!pos, 1) eq '"';
        $!pos++;
        my $result = '';

        while $!pos < $.source.chars {
            my $char = $.source.substr($!pos, 1);
            $!pos++;

            if $char eq '"' {
                return $result;
            }
            if $char eq '\\' {
                die "Incomplete JSON escape" if $!pos >= $.source.chars;
                my $escape = $.source.substr($!pos, 1);
                $!pos++;

                given $escape {
                    when '"'  { $result ~= '"' }
                    when '\\' { $result ~= '\\' }
                    when '/'  { $result ~= '/' }
                    when 'b'  { $result ~= "\b" }
                    when 'f'  { $result ~= "\f" }
                    when 'n'  { $result ~= "\n" }
                    when 'r'  { $result ~= "\r" }
                    when 't'  { $result ~= "\t" }
                    when 'u' {
                        die "Incomplete JSON unicode escape" if $!pos + 4 > $.source.chars;
                        my $hex = $.source.substr($!pos, 4);
                        die "Invalid JSON unicode escape" unless $hex ~~ /^ <[0..9a..fA..F]> ** 4 $/;
                        $!pos += 4;
                        my $codepoint = :16($hex);

                        if $codepoint >= 0xD800 && $codepoint <= 0xDBFF
                                && $.source.substr($!pos, 2) eq '\\u' {
                            $!pos += 2;
                            die "Incomplete JSON surrogate escape" if $!pos + 4 > $.source.chars;
                            my $low-hex = $.source.substr($!pos, 4);
                            die "Invalid JSON surrogate escape" unless $low-hex ~~ /^ <[0..9a..fA..F]> ** 4 $/;
                            my $low = :16($low-hex);
                            die "Invalid JSON surrogate pair" unless $low >= 0xDC00 && $low <= 0xDFFF;
                            $!pos += 4;
                            $codepoint = 0x10000 + (($codepoint - 0xD800) +< 10) + ($low - 0xDC00);
                        }

                        $result ~= $codepoint.chr;
                    }
                    default { die "Invalid JSON escape" }
                }
            } else {
                die "Unescaped control character in JSON string" if $char.ord < 0x20;
                $result ~= $char;
            }
        }

        die "Unterminated JSON string";
    }

    method value() {
        self.ws;
        die "Unexpected end of JSON" if $!pos >= $.source.chars;
        my $char = $.source.substr($!pos, 1);

        if $char eq '"' {
            return self.string;
        }
        if $char eq '{' {
            $!pos++;
            self.ws;
            my %object;
            if $.source.substr($!pos, 1) eq '}' {
                $!pos++;
                return %object;
            }
            loop {
                self.ws;
                my $key = self.string;
                self.ws;
                die "Expected colon in JSON object" unless $.source.substr($!pos, 1) eq ':';
                $!pos++;
                %object{$key} = self.value;
                self.ws;
                my $separator = $.source.substr($!pos, 1);
                $!pos++;
                last if $separator eq '}';
                die "Expected comma in JSON object" unless $separator eq ',';
            }
            return %object;
        }
        if $char eq '[' {
            $!pos++;
            self.ws;
            my @array;
            if $.source.substr($!pos, 1) eq ']' {
                $!pos++;
                return @array.Array;
            }
            loop {
                @array.push(self.value);
                self.ws;
                my $separator = $.source.substr($!pos, 1);
                $!pos++;
                last if $separator eq ']';
                die "Expected comma in JSON array" unless $separator eq ',';
            }
            return @array.Array;
        }
        if $.source.substr($!pos, 4) eq 'true' {
            $!pos += 4;
            return True;
        }
        if $.source.substr($!pos, 5) eq 'false' {
            $!pos += 5;
            return False;
        }
        if $.source.substr($!pos, 4) eq 'null' {
            $!pos += 4;
            return Nil;
        }

        my $remaining = $.source.substr($!pos);
        if $remaining ~~ /^ \-? [ 0 | <[1..9]> <[0..9]>* ] [ \. <[0..9]>+ ]? [ <[eE]> <[+\-]>? <[0..9]>+ ]? / {
            my $number = ~$0;
            $!pos += $number.chars;
            return $number;
        }

        die "Invalid JSON value";
    }
}

sub json-quote(Str:D $text --> Str) {
    my $result = '"';
    for $text.ords -> $codepoint {
        given $codepoint {
            when 0x22 { $result ~= '\\"' }
            when 0x5C { $result ~= '\\\\' }
            when 0x08 { $result ~= '\\b' }
            when 0x0C { $result ~= '\\f' }
            when 0x0A { $result ~= '\\n' }
            when 0x0D { $result ~= '\\r' }
            when 0x09 { $result ~= '\\t' }
            default {
                if $codepoint < 0x20 {
                    $result ~= sprintf('\\u%04x', $codepoint);
                } else {
                    $result ~= $codepoint.chr;
                }
            }
        }
    }
    $result ~ '"'
}

sub emit-json(
    Str:D $success,
    Str:D $method,
    Str:D $username,
    Str:D $url,
    Str:D $format,
    Str:D $error,
    Str:D $timestamp,
    Str:D $status
) {
    my @fields = (
        ['success', $success],
        ['method', $method],
        ['username', $username],
        ['url', $url],
        ['format', $format],
        ['error', $error],
        ['timestamp', $timestamp],
        ['status', $status],
    );

    my @members;
    for @fields -> $field {
        my ($key, $value) = $field.list;
        next if $value eq '';
        if $key eq 'success' {
            @members.push(json-quote($key) ~ ':' ~ ($value.lc eq 'true' ?? 'true' !! 'false'));
        } else {
            @members.push(json-quote($key) ~ ':' ~ json-quote($value));
        }
    }
    $*ERR.say('{' ~ @members.join(',') ~ '}');
}

sub make-temp-dir() {
    loop {
        my $path = "/tmp/tiktok-yt-dlp.{$*PID}." ~ (100000 + (rand * 900000).Int);
        my $made = try { $path.IO.mkdir };
        return $path if $made;
    }
}

sub remove-tree(Str:D $path) {
    my $directory = $path.IO;
    return unless $directory.d;
    for $directory.dir -> $entry {
        if $entry.d {
            remove-tree($entry.Str);
        } else {
            try { $entry.unlink };
        }
    }
    try { $directory.rmdir };
}

sub executable-in-path(Str:D $name --> Bool) {
    for (%*ENV<PATH> // '').split(':') -> $directory {
        my $candidate = ($directory eq '' ?? '.' !! $directory) ~ '/' ~ $name;
        return True if $candidate.IO.f && $candidate.IO.x;
    }
    False
}

sub read-load-per-cpu() {
    my $load = try { '/proc/loadavg'.IO.slurp.words[0].Num };
    return Nil unless $load.defined;

    my $cpu-count = 0;
    my $cpuinfo = try { '/proc/cpuinfo'.IO.slurp };
    if $cpuinfo.defined {
        $cpu-count = $cpuinfo.lines.grep({ /^ 'processor' \s* ':' / }).elems;
    }
    $cpu-count = 1 if $cpu-count < 1;
    $load / $cpu-count
}

sub run-extractor(@args, Str:D $tmp-dir, Str:D $timestamp --> Int) {
    my $username = @args.elems > 0 ?? @args[0].Str.subst(/^ '@'/, '') !! '';
    my $format = @args.elems > 1 && @args[1].Str ne '' ?? @args[1].Str !! 'best';
    my $json-flag = @args.elems > 2 ?? @args[2].Str !! '';

    unless $username ~~ /^ <[A..Z a..z 0..9 . _]> ** 1..24 $/ {
        $*ERR.say('Invalid TikTok username');
        return 64;
    }

    my %valid-formats = (
        'hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld' => True,
        'hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld' => True,
        'hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld' => True,
        'hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld' => True,
        'hls-sd/hls-ld/flv-sd/flv-ld' => True,
        'hls-ld/flv-ld' => True,
        'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld' => True,
    );

    unless %valid-formats{$format}:exists {
        $*ERR.say('Invalid yt-dlp format');
        return 64;
    }

    my $load-per-cpu = read-load-per-cpu();
    my $max-load-string = %*ENV<TIKTOK_MAX_LOAD_PER_CPU> // '1.5';
    my $max-load = try { $max-load-string.Num };

    if $load-per-cpu.defined && $max-load.defined && $load-per-cpu > $max-load {
        emit-json('false', 'yt-dlp', $username, '', $format, 'host overloaded', $timestamp, 'overloaded');
        return 75;
    }

    unless executable-in-path('yt-dlp') {
        emit-json('false', 'yt-dlp', $username, '', $format, 'yt-dlp not installed', $timestamp, 'dependency_missing');
        return 2;
    }

    my $stdout-path = "$tmp-dir/stdout.json".IO;
    my $stderr-path = "$tmp-dir/stderr.log".IO;
    my $stdout-handle = $stdout-path.open(:w);
    my $stderr-handle = $stderr-path.open(:w);
    my $process;

    try {
        $process = run(
            'yt-dlp',
            '--no-warnings',
            '--dump-single-json',
            '--skip-download',
            '--format',
            $format,
            "https://www.tiktok.com/\@$username/live",
            :out($stdout-handle),
            :err($stderr-handle)
        );
    }

    $stdout-handle.close;
    $stderr-handle.close;

    my $exit-code = $process.defined ?? $process.exitcode !! 1;
    if $exit-code != 0 {
        my $stderr-text = try { $stderr-path.slurp };
        $stderr-text //= '';
        my $offline = $stderr-text ~~ /:i 'not currently live' | 'No live cdn found' | 'not available' | 'private video' /;
        my $status = $offline ?? 'offline' !! 'technical_error';
        my $code = $offline ?? 1 !! 2;
        my $message = $stderr-text.substr(0, 1000);
        emit-json('false', 'yt-dlp', $username, '', $format, $message, $timestamp, $status);
        return $code;
    }

    my $data;
    my $stdout-text = try { $stdout-path.slurp };
    if $stdout-text.defined {
        $data = try { JSONParser.new(source => $stdout-text).parse };
    }

    my @candidates;
    if $data ~~ Associative {
        @candidates.push($data<url>) if $data<url> ~~ Str;
        if $data<formats> ~~ Positional {
            for $data<formats>.list -> $item {
                @candidates.push($item<url>) if $item ~~ Associative && $item<url> ~~ Str;
            }
        }
    }

    my $url = '';
    for @candidates -> $candidate {
        my $lower = $candidate.lc;
        if $candidate.starts-with('https://')
                && ($lower.contains('.m3u8') || $lower.contains('.flv'))
                && !$lower.contains('only_audio=1') {
            $url = $candidate;
            last;
        }
    }

    if $url eq '' {
        emit-json('false', 'yt-dlp', $username, '', $format, 'could not extract HTTPS video URL', $timestamp, 'offline');
        return 1;
    }

    if $json-flag eq '--json' {
        emit-json('true', 'yt-dlp', $username, $url, $format, '', $timestamp, 'live');
    } else {
        $*OUT.say($url);
    }

    0
}

sub MAIN(*@args) {
    my $timestamp = DateTime.now(:timezone(0)).strftime('%Y-%m-%dT%H:%M:%SZ');
    my $tmp-dir = make-temp-dir();
    my $code = run-extractor(@args, $tmp-dir, $timestamp);
    remove-tree($tmp-dir);
    exit $code;
}
