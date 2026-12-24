#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "5cb1c0ee29dc9d7b5e97d322d663fd8ef4685c47ffbda868db04e20cf2363ee1", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "perl5"}
# tiktok-get-stream.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use FindBin qw($RealBin);
use HTTP::Tiny;
use IO::Select;
use IO::Socket::INET;
use IPC::Open3;
use JSON::PP;
use MIME::Base64 qw(encode_base64);
use POSIX qw(WNOHANG);
use Scalar::Util qw(blessed);
use Symbol qw(gensym);
use Time::HiRes qw(time sleep);
use Fcntl qw(F_GETFL F_SETFL O_NONBLOCK);

binmode STDOUT, ':raw';
binmode STDERR, ':raw';

my $JSON = JSON::PP->new->utf8;
my $raw_username = $ARGV[0];

if (!defined($raw_username) || $raw_username eq '') {
    print STDERR "Usage: perl tiktok-get-stream.pl <username>\n";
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
    my @parts = gmtime($seconds);
    return sprintf(
        '%04d-%02d-%02dT%02d:%02d:%02d.%03dZ',
        $parts[5] + 1900, $parts[4] + 1, $parts[3],
        $parts[2], $parts[1], $parts[0], $milliseconds
    );
}

sub reject_busy_node {
    my $limit = $ENV{TIKTOK_MAX_LOAD_PER_CPU};
    return if !defined($limit) || $limit !~ /^\s*[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?\s*$/;
    $limit = 0 + $limit;
    return if $limit <= 0;

    my $cpu_count = 0;
    if (open my $cpuinfo, '<', '/proc/cpuinfo') {
        while (my $line = <$cpuinfo>) {
            $cpu_count++ if $line =~ /^processor\s*:/;
        }
        close $cpuinfo;
    }
    $cpu_count = 1 if $cpu_count < 1;

    my $load = 0;
    if (open my $loadinfo, '<', '/proc/loadavg') {
        my $line = <$loadinfo>;
        close $loadinfo;
        ($load) = split /\s+/, $line if defined $line;
    }

    my $normalized_load = $load / $cpu_count;
    if ($normalized_load > $limit) {
        printf STDERR "NODE_BUSY normalizedLoad=%.2f limit=%s\n", $normalized_load, $limit;
        exit 75;
    }
}

reject_busy_node();

sub run_checker {
    my ($program, @args) = @_;
    my ($stdout, $stderr) = ('', '');
    my ($in, $out);
    $stderr = gensym();

    my $pid;
    eval {
        $pid = open3($in, $out, $stderr, $program, @args);
        1;
    } or return { ok => 0, stdout => '', stderr => '' };

    close $in;
    my $selector = IO::Select->new($out, $stderr);
    for my $fh ($out, $stderr) {
        my $flags = fcntl($fh, F_GETFL, 0);
        fcntl($fh, F_SETFL, $flags | O_NONBLOCK) if defined $flags;
    }

    my $start = time();
    my $timed_out = 0;
    my $too_large = 0;
    my $waited = 0;

    while ($selector->count() || !$waited) {
        my $remaining = 60 - (time() - $start);
        if ($remaining <= 0) {
            $timed_out = 1;
            last;
        }

        my @ready = $selector->can_read($remaining > 0.2 ? 0.2 : $remaining);
        for my $fh (@ready) {
            my $buffer = '';
            my $read = sysread($fh, $buffer, 65536);
            if (defined($read) && $read > 0) {
                if (fileno($fh) == fileno($out)) {
                    $stdout .= $buffer;
                    $too_large = 1 if length($stdout) > 1024 * 1024;
                } else {
                    $stderr .= $buffer;
                    $too_large = 1 if length($stderr) > 1024 * 1024;
                }
                if ($too_large) {
                    last;
                }
            } elsif (defined($read) && $read == 0) {
                $selector->remove($fh);
                close $fh;
            }
        }

        if ($too_large) {
            last;
        }

        if (!$waited) {
            my $result = waitpid($pid, WNOHANG);
            $waited = 1 if $result == $pid || $result == -1;
        }
    }

    if ($timed_out || $too_large) {
        kill 'TERM', $pid;
        select undef, undef, undef, 0.2;
        kill 'KILL', $pid;
    }

    if (!$waited) {
        waitpid($pid, 0);
    }

    for my $fh ($selector->handles()) {
        close $fh;
    }

    return {
        ok => (!$timed_out && !$too_large),
        stdout => $stdout,
        stderr => $stderr,
    };
}

sub is_json_true {
    my ($value) = @_;
    return 0 if !blessed($value);
    return 0 if blessed($value) ne 'JSON::PP::Boolean';
    return $value ? 1 : 0;
}

sub verify_live_status {
    my ($user) = @_;
    my $checker_path = "$RealBin/tiktok-check-profile.js";
    my $result = run_checker('node', $checker_path, $user);
    my $output = $result->{stdout};

    if (!$result->{ok}) {
        $output = $result->{stdout} || $result->{stderr};
    }

    my $decoded = eval { $JSON->decode($output) };
    return 0 if $@ || ref($decoded) ne 'HASH';
    return is_json_true($decoded->{isLive});
}

my ($browser_pid, $websocket, $browser_profile, $cdp_id, @flv_urls, %flv_by_url);
my $page_loaded = 0;

sub remember_event {
    my ($message) = @_;
    return if ref($message) ne 'HASH';

    if (($message->{method} || '') eq 'Network.requestWillBeSent') {
        my $params = $message->{params} || {};
        my $request = $params->{request} || {};
        my $url = $request->{url} || '';
        if (index($url, '.flv') >= 0 || index($url, 'pull-flv') >= 0) {
            my $entry = {
                url => $url,
                type => $params->{type} || '',
                timestamp => timestamp(),
            };
            if (!exists $flv_by_url{$url}) {
                push @flv_urls, $url;
            }
            $flv_by_url{$url} = $entry;
        }
    } elsif (($message->{method} || '') eq 'Page.loadEventFired') {
        $page_loaded = 1;
    }
}

sub read_exact {
    my ($socket, $length) = @_;
    my $data = '';
    while (length($data) < $length) {
        my $chunk = '';
        my $read = sysread($socket, $chunk, $length - length($data));
        die "WebSocket connection closed" if !defined($read) || $read == 0;
        $data .= $chunk;
    }
    return $data;
}

sub websocket_send_frame {
    my ($socket, $opcode, $payload) = @_;
    $payload = '' if !defined $payload;
    my $length = length($payload);
    my $header = pack('C', 0x80 | $opcode);

    if ($length < 126) {
        $header .= pack('C', 0x80 | $length);
    } elsif ($length <= 65535) {
        $header .= pack('CCn', 0x80 | 126, 0, $length);
    } else {
        $header .= pack('CQ>', 0x80 | 127, $length);
    }

    my $mask = pack('N', int(rand(0xffffffff)));
    my $masked = '';
    for (my $i = 0; $i < $length; $i++) {
        $masked .= substr($payload, $i, 1) ^ substr($mask, $i % 4, 1);
    }

    my $frame = $header . $mask . $masked;
    my $offset = 0;
    while ($offset < length($frame)) {
        my $written = syswrite($socket, $frame, length($frame) - $offset, $offset);
        die "Could not write WebSocket frame" if !defined($written) || $written == 0;
        $offset += $written;
    }
}

sub websocket_read_frame {
    my ($socket) = @_;
    my $first = read_exact($socket, 2);
    my ($a, $b) = unpack('CC', $first);
    my $opcode = $a & 0x0f;
    my $length = $b & 0x7f;

    if ($length == 126) {
        $length = unpack('n', read_exact($socket, 2));
    } elsif ($length == 127) {
        $length = unpack('Q>', read_exact($socket, 8));
    }

    my $masked = $b & 0x80;
    my $mask = $masked ? read_exact($socket, 4) : '';
    my $payload = $length ? read_exact($socket, $length) : '';

    if ($masked) {
        my $unmasked = '';
        for (my $i = 0; $i < length($payload); $i++) {
            $unmasked .= substr($payload, $i, 1) ^ substr($mask, $i % 4, 1);
        }
        $payload = $unmasked;
    }

    return ($opcode, $payload);
}

sub websocket_connect {
    my ($url) = @_;
    die "Unsupported DevTools WebSocket URL" if $url !~ m{\Aws://([^/:]+):(\d+)(/.*)\z};

    my ($host, $port, $path) = ($1, $2, $3);
    my $socket = IO::Socket::INET->new(
        PeerHost => $host,
        PeerPort => $port,
        Proto => 'tcp',
        Timeout => 10,
    ) or die "Could not connect to DevTools WebSocket";

    my $key = encode_base64(join('', map { chr(int(rand(256))) } 1 .. 16), '');
    print {$socket} "GET $path HTTP/1.1\r\n";
    print {$socket} "Host: $host:$port\r\n";
    print {$socket} "Upgrade: websocket\r\n";
    print {$socket} "Connection: Upgrade\r\n";
    print {$socket} "Sec-WebSocket-Key: $key\r\n";
    print {$socket} "Sec-WebSocket-Version: 13\r\n";
    print {$socket} "Origin: http://localhost\r\n\r\n";

    my $response = '';
    while ($response !~ /\r\n\r\n\z/) {
        my $char = '';
        my $read = sysread($socket, $char, 1);
        die "Invalid WebSocket handshake" if !defined($read) || $read == 0;
        $response .= $char;
        die "Invalid WebSocket handshake" if length($response) > 16384;
    }

    die "DevTools WebSocket handshake failed" if $response !~ /^HTTP\/1\.[01] 101\b/;
    return $socket;
}

sub pump_once {
    my ($timeout) = @_;
    my $selector = IO::Select->new($websocket);
    return 0 if !$selector->can_read($timeout);

    my ($opcode, $payload) = websocket_read_frame($websocket);
    if ($opcode == 8) {
        die "DevTools WebSocket closed";
    } elsif ($opcode == 9) {
        websocket_send_frame($websocket, 10, $payload);
        return 1;
    } elsif ($opcode == 1) {
        my $message = eval { $JSON->decode($payload) };
        remember_event($message) if !$@;
        return $message if !$@ && ref($message) eq 'HASH';
    }
    return 1;
}

sub cdp_call {
    my ($method, $params) = @_;
    $params ||= {};
    my $id = ++$cdp_id;
    websocket_send_frame(
        $websocket,
        1,
        $JSON->encode({ id => $id, method => $method, params => $params })
    );

    my $deadline = time() + 60;
    while (time() < $deadline) {
        my $message = pump_once(0.2);
        if (ref($message) eq 'HASH' && defined($message->{id}) && $message->{id} == $id) {
            die $message->{error}{message} if $message->{error};
            return $message->{result} || {};
        }
    }
    die "Timed out waiting for DevTools response";
}

sub wait_for_seconds {
    my ($duration) = @_;
    my $deadline = time() + $duration;
    while (time() < $deadline) {
        my $remaining = $deadline - time();
        pump_once($remaining > 0.25 ? 0.25 : $remaining);
    }
}

sub find_chrome {
    if (defined($ENV{CHROME_BIN}) && $ENV{CHROME_BIN} ne '') {
        return $ENV{CHROME_BIN};
    }

    for my $candidate (qw(chromium chromium-browser google-chrome google-chrome-stable)) {
        for my $directory (split /:/, ($ENV{PATH} || '')) {
            my $path = "$directory/$candidate";
            return $path if -x $path && !-d $path;
        }
    }
    die "Could not find a Chromium executable";
}

sub start_browser {
    my $chrome = find_chrome();
    my $port_socket = IO::Socket::INET->new(
        LocalAddr => '127.0.0.1',
        LocalPort => 0,
        Proto => 'tcp',
        Listen => 1,
        ReuseAddr => 1,
    ) or die "Could not allocate a DevTools port";
    my $port = $port_socket->sockport;
    close $port_socket;

    $browser_profile = tempdir('tiktok-stream-XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my @args = (
        '--headless=new',
        '--no-sandbox',
        '--disable-dev-shm-usage',
        '--disable-gpu',
        '--remote-debugging-address=127.0.0.1',
        "--remote-debugging-port=$port",
        '--remote-allow-origins=*',
        "--user-data-dir=$browser_profile",
        'about:blank',
    );

    $browser_pid = fork();
    die "Could not start Chromium" if !defined $browser_pid;

    if ($browser_pid == 0) {
        open STDIN, '<', '/dev/null';
        open STDOUT, '>', '/dev/null';
        open STDERR, '>', '/dev/null';
        exec { $chrome } $chrome, @args;
        POSIX::_exit(127);
    }

    my $http = HTTP::Tiny->new(timeout => 2, verify_SSL => 0);
    my $version_url = "http://127.0.0.1:$port/json/version";
    my $version;
    my $deadline = time() + 20;

    while (time() < $deadline) {
        my $response = eval { $http->get($version_url) };
        if ($response && $response->{success}) {
            $version = eval { $JSON->decode($response->{content}) };
            last if ref($version) eq 'HASH';
        }
        sleep 0.2;
    }
    die "Chromium did not start its DevTools endpoint" if ref($version) ne 'HASH';

    my $new_target = $http->request('PUT', "http://127.0.0.1:$port/json/new?about:blank");
    die "Could not create a browser page" if !$new_target->{success};
    my $target = eval { $JSON->decode($new_target->{content}) };
    die "Could not read browser page details" if ref($target) ne 'HASH';

    $websocket = websocket_connect($target->{webSocketDebuggerUrl});
}

sub stop_browser {
    if ($websocket) {
        close $websocket;
        undef $websocket;
    }
    if ($browser_pid) {
        kill 'TERM', $browser_pid;
        my $deadline = time() + 2;
        while (time() < $deadline) {
            my $result = waitpid($browser_pid, WNOHANG);
            if ($result == $browser_pid || $result == -1) {
                $browser_pid = undef;
                last;
            }
            sleep 0.05;
        }
        if ($browser_pid) {
            kill 'KILL', $browser_pid;
            waitpid($browser_pid, 0);
            $browser_pid = undef;
        }
    }
}

sub quality_rank {
    my ($url) = @_;
    my @suffix_ranks = (
        ['_origin.', 600],
        ['_uhd_60.', 550],
        ['_uhd.', 540],
        ['_hd_60.', 500],
        ['_hd.', 450],
        ['_sd.', 350],
        ['_ld.', 250],
    );

    for my $entry (@suffix_ranks) {
        return $entry->[1] if index($url, $entry->[0]) >= 0;
    }
    return $1 + 0 if $url =~ /(\d+)p/;
    return 0;
}

sub emit_error {
    my ($message) = @_;
    print STDERR $JSON->encode({
        error => JSON::PP::true,
        message => "$message",
        timestamp => timestamp(),
    }), "\n";
}

sub get_stream_url {
    my ($user) = @_;

    if (!verify_live_status($user)) {
        print STDERR $JSON->encode({
            username => $user,
            isLive => JSON::PP::false,
            error => 'User is not currently live.',
            timestamp => timestamp(),
        }), "\n";
        return 0;
    }

    my $success = 0;
    eval {
        start_browser();

        cdp_call('Network.enable');
        cdp_call('Page.enable');
        cdp_call('Network.setUserAgentOverride', {
            userAgent => 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        });

        $page_loaded = 0;
        cdp_call('Page.navigate', {
            url => "https://www.tiktok.com/\@$user/live",
        });

        my $load_deadline = time() + 60;
        while (!$page_loaded && time() < $load_deadline) {
            pump_once(0.2);
        }

        wait_for_seconds(3);

        my $cookie_result = cdp_call('Runtime.evaluate', {
            expression => q{(() => { const button = document.querySelector('button[data-e2e="cookie-banner-accept"]'); if (button) { button.click(); return true; } return false; })()},
            returnByValue => JSON::PP::true,
        });

        if ($cookie_result->{result}{value}) {
            wait_for_seconds(1);
        }

        wait_for_seconds(8);
        wait_for_seconds(10);

        my $video_result = cdp_call('Runtime.evaluate', {
            expression => q{(async () => { const video = document.querySelector('video'); if (!video) return false; try { await video.play(); } catch (e) {} return true; })()},
            awaitPromise => JSON::PP::true,
            returnByValue => JSON::PP::true,
        });

        if ($video_result->{result}{value}) {
            wait_for_seconds(3);
        }

        stop_browser();

        if (@flv_urls) {
            my @unique_urls = map { $flv_by_url{$_} } @flv_urls;
            @unique_urls = sort {
                quality_rank($b->{url}) <=> quality_rank($a->{url})
            } @unique_urls;

            my $payload = {
                username => $user,
                isLive => JSON::PP::true,
                streamCount => scalar(@unique_urls),
                streams => \@unique_urls,
                vlcCommand => 'vlc "' . $unique_urls[0]{url} . '"',
                timestamp => timestamp(),
            };

            print $JSON->pretty->encode($payload);
            $success = 1;
        } else {
            print STDERR $JSON->encode({
                username => $user,
                isLive => JSON::PP::false,
                error => 'No stream URLs found - user may not be live',
                timestamp => timestamp(),
            }), "\n";
        }
        1;
    } or do {
        my $error = $@ || 'Unknown error';
        stop_browser();
        $error =~ s/\s+\z//;
        emit_error($error);
        $success = 0;
    };

    return $success;
}

my $success = eval { get_stream_url($username) };
if ($@) {
    my $error = $@;
    $error =~ s/\s+\z//;
    emit_error($error);
    exit 1;
}

exit($success ? 0 : 1);
