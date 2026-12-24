#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "c85719e6d478800cb3c50dd75ce37e74923615f94530662cd120e408ff61fcf8", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "perl5"}
# tiktok-common.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

package TikTokCommon;

use Exporter qw(import);
use JSON::PP ();
use POSIX ();
use Scalar::Util qw(looks_like_number);

our @EXPORT_OK = qw(
    classifyDirectLiveState
    classifyFinalFailure
    enforceLoadLimit
    exitCodeForResult
    forcedOffline
    isAllowedStreamUrl
    isSuccessfulStreamResponse
    liveHrefSelectors
    loadState
    normalizeExtractorResult
    normalizeUsername
    qualityKeyFromUrl
);

my $DEFAULT_MAX_LOAD_PER_CPU = 1.5;
my %FAILURE_STATUSES = map { $_ => 1 } qw(
    offline
    restricted
    overloaded
    dependency_missing
    technical_error
);

sub _js_string {
    my ($value) = @_;
    return 'undefined' unless defined $value;
    return 'true' if JSON::PP::is_bool($value) && $value;
    return 'false' if JSON::PP::is_bool($value) && !$value;
    return "$value";
}

sub _js_truthy {
    my ($value) = @_;
    return 0 unless defined $value;
    return 0 if JSON::PP::is_bool($value) && !$value;
    return 0 if !ref($value) && ($value eq '' || $value eq '0');
    return 1;
}

sub _js_number {
    my ($value) = @_;
    return 0 unless defined $value;

    my $string = _js_string($value);
    $string =~ s/^\s+|\s+$//g;
    return 0 if $string eq '';
    return 9**9**9 if $string =~ /^\+?Infinity$/;
    return -(9**9**9) if $string eq '-Infinity';

    if ($string =~ /^0[xX]([0-9a-fA-F]+)$/) {
        return hex($string);
    }
    if ($string =~ /^0[bB]([01]+)$/) {
        return oct("0b$1");
    }
    if ($string =~ /^0[oO]([0-7]+)$/) {
        return oct("0$1");
    }
    return 0 + $string
        if $string =~ /^[+-]?(?:(?:\d+\.?\d*)|(?:\.\d+))(?:[eE][+-]?\d+)?$/;
    return undef;
}

sub _is_finite_number {
    my ($number) = @_;
    return 0 unless defined $number && looks_like_number($number);
    return 0 if "$number" =~ /(?:nan|inf)/i;
    return 1;
}

sub _cpu_count {
    my $count;
    eval {
        my $key = POSIX::_SC_NPROCESSORS_ONLN();
        $count = POSIX::sysconf($key);
    };
    return defined($count) && $count > 0 ? $count : 1;
}

sub _load_average {
    if (open my $fh, '<', '/proc/loadavg') {
        my $line = <$fh>;
        close $fh;
        return 0 + $1 if defined($line) && $line =~ /^\s*([+-]?(?:\d+\.?\d*|\.\d+))/;
    }
    return 0;
}

sub normalizeUsername {
    my ($raw) = @_;
    my $username = _js_truthy($raw) ? _js_string($raw) : '';
    $username =~ s/^\s+|\s+$//g;
    $username =~ s/^@+//;

    die "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores\n"
        unless $username =~ /^[A-Za-z0-9._]{1,24}$/;

    return $username;
}

sub loadState {
    my ($env) = @_;
    $env = \%ENV unless defined $env;
    die "loadState expects an environment hash reference\n" unless ref($env) eq 'HASH';

    my $cpu_count = _cpu_count();
    $cpu_count = 1 if $cpu_count < 1;

    my $observed = exists $env->{TIKTOK_TEST_LOAD_PER_CPU}
        ? _js_number($env->{TIKTOK_TEST_LOAD_PER_CPU})
        : _load_average() / $cpu_count;
    my $maximum = exists $env->{TIKTOK_MAX_LOAD_PER_CPU}
        ? _js_number($env->{TIKTOK_MAX_LOAD_PER_CPU})
        : $DEFAULT_MAX_LOAD_PER_CPU;

    die "Invalid TikTok load configuration\n"
        unless _is_finite_number($observed)
            && _is_finite_number($maximum)
            && $maximum > 0;

    return {
        overloaded => $observed > $maximum ? JSON::PP::true : JSON::PP::false,
        loadPerCpu => $observed,
        maximum    => $maximum,
    };
}

sub enforceLoadLimit {
    my ($method) = @_;
    my $state = loadState();
    return $state unless $state->{overloaded};

    my $rounded = sprintf('%.3f', $state->{loadPerCpu});
    print STDERR JSON::PP->new->canonical(0)->encode({
        status     => 'overloaded',
        method     => $method,
        loadPerCpu => 0 + $rounded,
        maximum    => $state->{maximum},
        message    => 'Host is overloaded; retry on another node or later',
    }), "\n";
    exit 75;
}

sub liveHrefSelectors {
    my ($username) = @_;
    my $href = "/\@$username/live";
    return [
        qq{a[href="$href"]},
        qq{a[href^="$href?"]},
    ];
}

sub _parse_url_path {
    my ($value) = @_;
    return unless defined $value;

    my $string = _js_string($value);
    return unless $string =~ m{^([A-Za-z][A-Za-z0-9+.-]*):(.*)\z}s;

    my ($scheme, $rest) = (lc($1), $2);
    my ($hostname, $pathname);

    if ($rest =~ s{^//}{}) {
        my ($authority, $tail) = $rest =~ m{^([^/?#]*)(.*)\z}s;
        return unless defined $authority && length $authority;

        $authority =~ s/^.*@//;
        if ($authority =~ /^\[([^\]]+)\](?::\d*)?$/) {
            $hostname = "[$1]";
        } elsif ($authority =~ /^([^:]+)(?::\d*)?$/) {
            $hostname = $1;
        } else {
            return;
        }
        return unless length $hostname;
        return if $hostname =~ /[\s<>"]/;

        my ($path) = (defined($tail) ? $tail : '') =~ m{^([^?#]*)};
        $pathname = defined($path) && length($path) ? $path : '/';
    } else {
        $pathname = ($rest =~ m{^([^?#]*)})[0];
        $pathname = '' unless defined $pathname;
    }

    return {
        scheme   => $scheme,
        hostname => defined($hostname) ? lc($hostname) : undef,
        pathname => $pathname,
    };
}

sub isAllowedStreamUrl {
    my ($value) = @_;
    my $url = _parse_url_path($value);
    return 0 unless $url;

    my $hostname = $url->{hostname};
    return 0 unless defined $hostname;

    return $url->{scheme} eq 'https'
        && index(lc($url->{pathname}), '.flv') >= 0
        && $hostname =~ /(?:^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com\z/;
}

sub isSuccessfulStreamResponse {
    my ($status, $value) = @_;
    return 0 unless defined $status && !ref($status)
        && "$status" =~ /^\d+$/;
    return $status >= 200 && $status < 300 && isAllowedStreamUrl($value);
}

sub qualityKeyFromUrl {
    my ($value) = @_;
    my $url = _parse_url_path($value);
    return undef unless $url;

    my $pathname = lc($url->{pathname});
    return $1 if $pathname =~ /_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(?:flv|m3u8)/;
    return undef;
}

sub _is_js_true {
    my ($value) = @_;
    return JSON::PP::is_bool($value) && $value ? 1 : 0;
}

sub normalizeExtractorResult {
    my ($value, $method, $username) = @_;

    my $technical_error = {
        success  => JSON::PP::false,
        status   => 'technical_error',
        method   => $method,
        username => $username,
        message  => 'invalid extractor result',
    };

    return $technical_error unless ref($value) eq 'HASH';

    if (_is_js_true($value->{success})) {
        return $technical_error
            unless defined($value->{status})
                && !ref($value->{status})
                && $value->{status} eq 'live'
                && isAllowedStreamUrl($value->{url});

        return {
            %{$value},
            success => JSON::PP::true,
            status  => 'live',
        };
    }

    return $technical_error unless JSON::PP::is_bool($value->{success})
        && !$value->{success};

    my %result = (
        %{$value},
        success => JSON::PP::false,
        status  => defined($value->{status})
            && !ref($value->{status})
            && $FAILURE_STATUSES{$value->{status}}
                ? $value->{status}
                : 'technical_error',
        method  => defined($value->{method}) && !ref($value->{method})
            ? $value->{method}
            : $method,
        username => defined($value->{username}) && !ref($value->{username})
            ? $value->{username}
            : $username,
    );

    delete @result{qw(url streams allUrls)};
    return \%result;
}

sub classifyFinalFailure {
    my ($results) = @_;
    my %statuses;

    if (ref($results) eq 'ARRAY') {
        for my $result (@{$results}) {
            next unless ref($result) eq 'HASH';
            my $status = $result->{status};
            $statuses{$status} = 1
                if defined($status) && !ref($status) && $FAILURE_STATUSES{$status};
        }
    }

    return 'overloaded'         if $statuses{overloaded};
    return 'restricted'         if $statuses{restricted};
    return 'technical_error'   if $statuses{technical_error};
    return 'offline'            if $statuses{offline};
    return 'dependency_missing' if $statuses{dependency_missing};
    return 'technical_error';
}

sub exitCodeForResult {
    my ($result) = @_;
    return 2 unless ref($result) eq 'HASH';

    return 0
        if _is_js_true($result->{success})
            && defined($result->{status})
            && !ref($result->{status})
            && $result->{status} eq 'live';
    return 75
        if defined($result->{status}) && !ref($result->{status})
            && $result->{status} eq 'overloaded';
    return 1
        if defined($result->{status}) && !ref($result->{status})
            && ($result->{status} eq 'offline' || $result->{status} eq 'restricted');
    return 2;
}

sub classifyDirectLiveState {
    my ($args) = @_;
    $args = {} unless ref($args) eq 'HASH';

    my $username = $args->{username};
    my $expected_path = '/@' . (defined($username) ? _js_string($username) : 'undefined') . '/live';

    if (!defined($args->{currentPath}) || $args->{currentPath} ne $expected_path) {
        return { status => 'offline', reason => 'target live page redirected' };
    }
    if (_js_truthy($args->{successfulStreamResponse})) {
        return { status => 'live', reason => 'successful TikTok CDN stream response' };
    }

    my $body = _js_truthy($args->{bodyText}) ? _js_string($args->{bodyText}) : '';
    $body =~ s/\s+/ /g;
    $body = lc($body);

    my $title = _js_truthy($args->{title}) ? _js_string($args->{title}) : '';
    $title = lc($title);
    my $normalized_username = defined($username) ? lc(_js_string($username)) : 'undefined';
    my $account_live_title = index($title, "(\@$normalized_username) is live") >= 0;

    my @ended_markers = (
        'live has ended',
        'das live ist beendet',
        'live wurde beendet',
        'dieses live ist beendet',
        'stream has ended',
    );

    for my $marker (@ended_markers) {
        return { status => 'offline', reason => 'target live page reports ended stream' }
            if index($body, $marker) >= 0;
    }

    my @restriction_markers = (
        'dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten',
        'melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen',
        'bei tiktok anmelden',
        'melde dich an für das volle live-erlebnis',
        'melde dich an für das vollständige erlebnis',
        'this live may contain content that could be uncomfortable',
        'log in to tiktok',
        'log in for the full live experience',
        'mature content',
        'age-restricted',
        'viewer discretion',
    );

    if ($account_live_title) {
        for my $marker (@restriction_markers) {
            return { status => 'restricted', reason => 'target live page requires authentication' }
                if index($body, $marker) >= 0;
        }
        return {
            status => 'restricted',
            reason => 'target is live but no accessible media response was available',
        };
    }

    return { status => 'offline', reason => 'no account-specific live signal' };
}

sub forcedOffline {
    my ($method, $username) = @_;
    return 0 unless defined($ENV{TIKTOK_TEST_OFFLINE}) && $ENV{TIKTOK_TEST_OFFLINE} eq '1';

    print STDERR JSON::PP->new->canonical(0)->encode({
        success  => JSON::PP::false,
        status   => 'offline',
        method   => $method,
        username => $username,
        message  => 'forced offline test mode',
    }), "\n";
    return 1;
}

1;
