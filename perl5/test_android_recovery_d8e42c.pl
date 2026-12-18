#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "bd61919638e0ca280f4e0e025d426b45c8d6eb01e3f690b5b821fd7dadf4f362", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "perl5"}
# test_android_recovery.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Basename;
use File::Spec;
use JSON::PP;
use Test::More;

# Helper to simulate Node.js path.resolve
sub path_resolve {
    my ($dir, @parts) = @_;
    return File::Spec->catdir($dir, @parts);
}

# Read file as UTF-8 string
sub read_file_utf8 {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path or die "Cannot open $path: $!";
    local $/;
    my $content = <$fh>;
    close $fh;
    return $content;
}

# Simulate Node.js vm.runInNewContext
sub run_in_new_context {
    my ($code, $context) = @_;
    # We'll use a package to isolate execution
    my $pkg = 'VM::Context::' . int(rand(1e9));
    no strict 'refs';
    %{"${pkg}::"} = %$context;
    my $eval_code = "package $pkg; $code";
    eval $eval_code;
    die "VM execution error: $@" if $@;
    # Return updated context
    my %new_context;
    for my $key (keys %$context) {
        no strict 'refs';
        $new_context{$key} = ${"${pkg}::${key}"} if defined ${"${pkg}::${key}"};
    }
    return \%new_context;
}

# Helper to pad string with leading zeros
sub pad_start {
    my ($str, $len, $pad) = @_;
    $pad //= '0';
    my $pad_len = $len - length($str);
    return ($pad x $pad_len) . $str if $pad_len > 0;
    return $str;
}

# Simulate Node.js crypto.randomUUID
sub random_uuid {
    my $seq = shift;
    return sprintf("11111111-1111-1111-1111-%s", pad_start($seq, 12, '0'));
}

# Setup function
sub setup {
    my ($ios) = @_;
    $ios //= 0;

    my $now = 10000;
    my $plays = 0;
    my $seq = 0;
    my %timers;
    my @intervals;
    my %listeners;
    my @events;

    my $video = {
        clientWidth => 100,
        clientHeight => 100,
        currentTime => 1,
        paused => 0,
        ended => 0,
        readyState => 4,
        dataset => {},
        textTracks => [],
        addEventListener => sub {
            my ($self, $n, $f) = @_;
            $listeners{$n} = $f;
        },
        play => sub {
            $plays++;
        }
    };

    my $root = {
        location => {
            origin => 'https://www.tiktok.com',
            pathname => '/@creator/live'
        },
        crypto => {
            randomUUID => sub { random_uuid(++$seq) }
        },
        Date => {
            now => sub { $now }
        },
        document => {
            scripts => [],
            body => { innerText => '' },
            querySelectorAll => sub {
                my ($self, $s) = @_;
                return [$video] if $s eq 'video';
                return [];
            },
            querySelector => sub { return undef }
        },
        tlcBridge => {
            postMessage => sub {
                my ($self, $s) = @_;
                push @events, decode_json($s);
            }
        },
        addEventListener => sub {
            my ($self, $n, $f) = @_;
            $listeners{$n} = $f;
        },
        postMessage => sub {
            my ($self, $m) = @_;
            push @events, $m;
        },
        setInterval => sub {
            my ($self, $f) = @_;
            push @intervals, $f;
            return scalar(@intervals);
        },
        clearInterval => sub {},
        setTimeout => sub {
            my ($self, $f, $ms) = @_;
            my $id = ++$seq;
            $timers{$id} = { f => $f, at => $now + $ms };
            return $id;
        },
        clearTimeout => sub {
            my ($self, $id) = @_;
            delete $timers{$id};
        }
    };

    if ($ios) {
        delete $root->{tlcBridge};
        $root->{webkit} = {
            messageHandlers => {
                tlcBridge => {
                    postMessage => sub {
                        my ($self, $m) = @_;
                        push @events, $m;
                    }
                }
            }
        };
    }

    $root->{top} = $root;

    # Resolve path to android_recovery.js
    my $script_dir = dirname(__FILE__);
    my $raw_dir = path_resolve($script_dir, '../../mobile/android/app/src/main/res/raw');
    my $recovery_script = path_resolve($raw_dir, 'android_recovery.js');

    my $code = eval { read_file_utf8($recovery_script) };
    die "Failed to read recovery script: $@" if $@;

    # Execute in new context
    eval {
        # We'll use a simple approach: temporarily set global variables
        # and eval the code in a safe package
        my $pkg = 'VM::Recovery';
        no strict 'refs';
        for my $k (keys %$root) {
            no strict 'refs';
            *{"${pkg}::${k}"} = $root->{$k} if defined $root->{$k};
        }
        eval "package $pkg; $code";
        die "VM execution error: $@" if $@;
    };
    die "VM execution failed: $@" if $@;

    # Extract the TLC_MOBILE_RECOVERY API
    my $api;
    {
        no strict 'refs';
        $api = ${'TLC_MOBILE_RECOVERY'} // do {
            die "TLC_MOBILE_RECOVERY not defined";
        };
    }

    return {
        dispatch => sub {
            my ($data) = @_;
            my $source = {};
            # Simulate "globalThis"
            my $pkg = 'VM::Recovery';
            no strict 'refs';
            for my $k (keys %$root) {
                no strict 'refs';
                $source->{$k} = ${"${pkg}::${k}"} if defined ${"${pkg}::${k}"};
            }
            my $event = {
                source => $source,
                origin => $root->{location}{origin},
                data => {
                    source => "tiktok-live-companion",
                    %$data
                }
            };
            $listeners{message}->($event) if $listeners{message};
        },
        root => $root,
        video => $video,
        events => \@events,
        timers => \%timers,
        plays => \$plays,
        tick => sub {
            my ($ms) = @_;
            $now += $ms;
            for my $f (@intervals) {
                $f->();
            }
            for my $id (keys %timers) {
                my $t = $timers{$id};
                if ($t->{at} <= $now) {
                    delete $timers{$id};
                    $t->{f}->();
                }
            }
        },
        api => $api
    };
}

# Helper to compare file contents
sub files_identical {
    my ($a, $b) = @_;
    my $ca = eval { read_file_utf8($a) };
    my $cb = eval { read_file_utf8($b) };
    return 0 if $@;
    return $ca eq $cb;
}

# Test 1: player recovery waits configured interval once and never touches navigation
{
    my $s = setup();
    $s->{api}->command('set-auto-reconnect', { enabled => 1, delaySeconds => 3 });
    $s->{api}->recover('stalled');
    is(scalar(keys %{$s->{timers}}), 1, 'One timer set after recover');
    $s->tick(2999);
    is(${$s->{plays}}, 0, 'No plays after 2999ms');
    $s->tick(1);
    is(${$s->{plays}}, 1, 'One play after 3000ms');
    is($s->{root}{location}{pathname}, '/@creator/live', 'Location unchanged');
}

# Test 2: user pause and VLC cancel pending recovery
{
    for my $cmd ('pause', 'set-vlc-active') {
        my $s = setup();
        $s->{api}->command('set-auto-reconnect', { enabled => 1 });
        $s->{api}->recover('stalled');
        $s->{api}->command($cmd, { active => 1 });
        $s->tick(4000);
        is(${$s->{plays}}, 0, "No plays after $cmd command");
    }
}

# Test 3: media progress cancels attempt without replacing media
{
    my $s = setup();
    $s->{api}->command('set-auto-reconnect', { enabled => 1 });
    $s->{api}->recover('waiting');
    $s->{video}{currentTime} = 2;
    $s->tick(3000);
    is(${$s->{plays}}, 0, 'No plays after media progress');
}

# Test 4: caption websocket activity expires independently from menu
{
    my $s = setup();
    $s->dispatch({ type => "caption", caption => { contents => [{ lang => "de", text => "test" }] } });
    my @caption_events = grep { $_->{type} eq "caption-state" } @{$s->{events}};
    my $last_caption = $caption_events[-1];
    ok(defined $last_caption, 'caption-state event exists');
    is($last_caption->{payload}{websocket}, 1, 'websocket activity initially true');
    $s->tick(16000);
    @caption_events = grep { $_->{type} eq "caption-state" } @{$s->{events}};
    $last_caption = $caption_events[-1];
    is($last_caption->{payload}{websocket}, 0, 'websocket activity expired');
    is($last_caption->{payload}{activityTtlMs}, 15000, 'activityTtlMs is 15000');
}

# Test 5: Android uses byte-identical browser controller and protocol parser
{
    my $script_dir = dirname(__FILE__);
    my $raw_dir = path_resolve($script_dir, '../../mobile/android/app/src/main/res/raw');
    my $browser_dir = path_resolve($script_dir, '../browser-extension');

    my @pairs = (
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'hook.js'],
        ['proto_main.js', 'proto-main.js']
    );

    for my $pair (@pairs) {
        my ($mobile, $browser) = @$pair;
        my $mobile_path = path_resolve($raw_dir, $mobile);
        my $browser_path = path_resolve($browser_dir, $browser);
        ok(files_identical($mobile_path, $browser_path), "$mobile and $browser are byte-identical");
    }
}

# Test 6: iOS WebKit bridge receives correlated recovery observations
{
    my $s = setup(1);
    $s->tick(1000);
    my @obs_events = grep { $_->{type} eq 'player-observation' } @{$s->{events}};
    my $e = $obs_events[-1];
    ok(defined $e, 'player-observation event exists');
    is($e->{payload}{frameKind}, 'top', 'frameKind is top');
    like($e->{payload}{documentId}, qr/^[a-f0-9-]{36}$/, 'documentId is UUID format');
    $s->dispatch({ type => 'caption', caption => { text => 'ios-caption' } });
    my @caption_events = grep { $_->{type} eq 'caption' } @{$s->{events}};
    is($caption_events[-1]{payload}{text}, 'ios-caption', 'iOS caption received');
}

# Test 7: iOS and Android inject identical recovery implementations
{
    my $script_dir = dirname(__FILE__);
    my $raw_dir = path_resolve($script_dir, '../../mobile/android/app/src/main/res/raw');
    my $ios_dir = path_resolve($script_dir, '../../mobile/ios/Resources');

    my @pairs = (
        ['android_recovery.js', 'mobile-recovery.js'],
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'recovery-hook.js'],
        ['export_privacy.js', 'export-privacy.js'],
        ['proto_main.js', 'proto-main.js'],
        ['content_core.js', 'content-core.js']
    );

    for my $pair (@pairs) {
        my ($a, $b) = @$pair;
        my $a_path = path_resolve($raw_dir, $a);
        my $b_path = path_resolve($ios_dir, $b);
        ok(files_identical($a_path, $b_path), "$a and $b are identical");
    }
}

# Test 8: Connection off stops Companion chat delivery, on resumes without touching player
{
    for my $ios (0, 1) {
        my $s = setup($ios);
        $s->{api}->command('set-connection', { enabled => 0 });
        $s->dispatch({ type => 'chat-message', chatMessage => { content => 'hidden from Companion' } });
        my @chat_events = grep { $_->{type} eq 'chat' } @{$s->{events}};
        is(scalar(@chat_events), 0, 'No chat events when connection disabled');
        $s->{api}->command('set-connection', { enabled => 1 });
        $s->dispatch({ type => 'chat-message', chatMessage => { content => 'visible' } });
        @chat_events = grep { $_->{type} eq 'chat' } @{$s->{events}};
        is(scalar(@chat_events), 1, 'One chat event after connection re-enabled');
        is(${$s->{plays}}, 0, 'No plays affected by connection toggle');
    }
}

done_testing();
