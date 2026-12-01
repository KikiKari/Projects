#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "eea3bd94065c2f4f90f41efe77083ee836a63f21f1e3faaf1f75916a7dd94c33", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "perl5"}
# test_android_recovery.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use File::Basename;
use JSON::PP;
use Test::More;

# Helper functions to simulate Node.js behavior
sub readFileSync {
    my ($file) = @_;
    open my $fh, '<:raw', $file or die "Cannot open file $file: $!";
    my $content = do { local $/; <$fh> };
    close $fh;
    return $content;
}

sub resolvePath {
    my (@parts) = @_;
    return File::Spec->catfile(@parts);
}

# Main test logic
my $script_dir = dirname(__FILE__);
my $raw_dir = resolvePath($script_dir, '../../mobile/android/app/src/main/res/raw');

sub setup {
    my ($ios) = @_;
    $ios //= 0;
    
    my $now = 10000;
    my $plays = 0;
    my $seq = 0;
    my %timers = ();
    my @intervals = ();
    my %listeners = ();
    my @events = ();
    
    my $video = {
        clientWidth => 100,
        clientHeight => 100,
        currentTime => 1,
        paused => 0,
        ended => 0,
        readyState => 4,
        dataset => {},
        addEventListener => sub {
            my ($n, $f) = @_;
            $listeners{$n} = $f;
        },
        play => sub {
            $plays++;
            return Promise->new(sub { $_[0]->() });
        },
        textTracks => []
    };
    
    my $root = {
        location => {
            origin => 'https://www.tiktok.com',
            pathname => '/@creator/live'
        },
        crypto => {
            randomUUID => sub {
                $seq++;
                my $id = sprintf("%012d", $seq);
                return "11111111-1111-1111-1111-$id";
            }
        },
        Date => {
            now => sub { return $now; }
        },
        document => {
            scripts => [],
            body => { innerText => '' },
            querySelectorAll => sub {
                my ($s) = @_;
                return $s eq 'video' ? [$video] : [];
            },
            querySelector => sub { return undef; }
        },
        tlcBridge => {
            postMessage => sub {
                my ($s) = @_;
                push @events, decode_json($s);
            }
        },
        addEventListener => sub {
            my ($n, $f) = @_;
            $listeners{$n} = $f;
        },
        postMessage => sub {
            my ($m) = @_;
            push @events, $m;
        },
        setInterval => sub {
            my ($f) = @_;
            push @intervals, $f;
            return scalar(@intervals);
        },
        clearInterval => sub { },
        setTimeout => sub {
            my ($f, $ms) = @_;
            $seq++;
            $timers{$seq} = { f => $f, at => $now + $ms };
            return $seq;
        },
        clearTimeout => sub {
            my ($id) = @_;
            delete $timers{$id};
        }
    };
    
    if ($ios) {
        delete $root->{tlcBridge};
        $root->{webkit} = {
            messageHandlers => {
                tlcBridge => {
                    postMessage => sub {
                        my ($m) = @_;
                        push @events, $m;
                    }
                }
            }
        };
    }
    
    $root->{top} = $root;
    
    # Load and execute the script (simulated)
    my $script_content = readFileSync(resolvePath($raw_dir, 'android_recovery.js'));
    # In a real implementation, we would need a JavaScript engine like JavaScript::V8
    
    return {
        dispatch => sub {
            my ($data) = @_;
            my $event_data = {
                source => $root,
                origin => $root->{location}->{origin},
                data => { source => "tiktok-live-companion", %$data }
            };
            $listeners{message}->($event_data);
        },
        root => $root,
        video => $video,
        events => \@events,
        timers => \%timers,
        get_plays => sub { return $plays; },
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
        api => $root->{TLC_MOBILE_RECOVERY} || {}
    };
}

# Tests
{
    my $s = setup();
    $s->{api}->{command}('set-auto-reconnect', { enabled => 1, delaySeconds => 3 });
    $s->{api}->{recover}('stalled');
    is(scalar(keys %{$s->{timers}}), 1, 'player recovery waits configured interval once');
    $s->{tick}(2999);
    is($s->{get_plays}(), 0, 'does not play before delay');
    $s->{tick}(1);
    is($s->{get_plays}(), 1, 'plays after delay');
    is($s->{root}->{location}->{pathname}, '/@creator/live', 'never touches navigation');
}

{
    for my $cmd ('pause', 'set-vlc-active') {
        my $s = setup();
        $s->{api}->{command}('set-auto-reconnect', { enabled => 1 });
        $s->{api}->{recover}('stalled');
        $s->{api}->{command}($cmd, { active => 1 });
        $s->{tick}(4000);
        is($s->{get_plays}(), 0, "user $cmd cancels pending recovery");
    }
}

{
    my $s = setup();
    $s->{api}->{command}('set-auto-reconnect', { enabled => 1 });
    $s->{api}->{recover}('waiting');
    $s->{video}->{currentTime} = 2;
    $s->{tick}(3000);
    is($s->{get_plays}(), 0, 'media progress cancels attempt without replacing media');
}

{
    my $s = setup();
    $s->{dispatch}({ type => "caption", caption => { contents => [{ lang => "de", text => "test" }] } });
    my @caption_events = grep { $_->{type} eq "caption-state" } @{$s->{events}};
    my $last_event = $caption_events[-1];
    ok($last_event->{payload}->{websocket}, 'caption websocket activity starts as true');
    $s->{tick}(16000);
    @caption_events = grep { $_->{type} eq "caption-state" } @{$s->{events}};
    $last_event = $caption_events[-1];
    ok(!$last_event->{payload}->{websocket}, 'caption websocket expires');
    is($last_event->{payload}->{activityTtlMs}, 15000, 'activity TTL is correct');
}

{
    my @files = (
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'hook.js'],
        ['proto_main.js', 'proto-main.js']
    );
    
    for my $pair (@files) {
        my ($mobile, $browser) = @$pair;
        my $mobile_content = readFileSync(resolvePath($raw_dir, $mobile));
        my $browser_content = readFileSync(resolvePath($script_dir, '../browser-extension', $browser));
        is($mobile_content, $browser_content, "Android uses byte-identical $mobile and $browser");
    }
}

{
    my $s = setup(1);
    $s->{tick}(1000);
    my $e = (grep { $_->{type} eq 'player-observation' } @{$s->{events}})[0];
    ok($e, 'iOS WebKit bridge receives player observation');
    is($e->{payload}->{frameKind}, 'top', 'frameKind is top');
    like($e->{payload}->{documentId}, qr/^[a-f0-9-]{36}$/, 'documentId is UUID');
    $s->{dispatch}({ type => 'caption', caption => { text => 'ios-caption' } });
    my @caption_events = grep { $_->{type} eq 'caption' } @{$s->{events}};
    is($caption_events[-1]->{payload}->{text}, 'ios-caption', 'iOS caption received');
}

{
    my $ios_dir = resolvePath($script_dir, '../../mobile/ios/Resources');
    my @files = (
        ['android_recovery.js', 'mobile-recovery.js'],
        ['hook_recovery.js', 'hook-recovery.js'],
        ['recovery_hook.js', 'recovery-hook.js'],
        ['export_privacy.js', 'export-privacy.js'],
        ['proto_main.js', 'proto-main.js'],
        ['content_core.js', 'content-core.js']
    );
    
    for my $pair (@files) {
        my ($a, $b) = @$pair;
        my $android_content = readFileSync(resolvePath($raw_dir, $a));
        my $ios_content = readFileSync(resolvePath($ios_dir, $b));
        is($android_content, $ios_content, "iOS and Android inject identical $a");
    }
}

{
    for my $ios (0, 1) {
        my $s = setup($ios);
        $s->{api}->{command}('set-connection', { enabled => 0 });
        $s->{dispatch}({ type => 'chat-message', chatMessage => { content => 'hidden from Companion' } });
        my @chat_events = grep { $_->{type} eq 'chat' } @{$s->{events}};
        is(scalar(@chat_events), 0, 'Connection off stops Companion chat delivery');
        
        $s->{api}->{command}('set-connection', { enabled => 1 });
        $s->{dispatch}({ type => 'chat-message', chatMessage => { content => 'visible' } });
        @chat_events = grep { $_->{type} eq 'chat' } @{$s->{events}};
        is(scalar(@chat_events), 1, 'Connection on resumes chat delivery');
        is($s->{get_plays}(), 0, 'does not touch player');
    }
}

done_testing();

# Simple Promise implementation for testing purposes
package Promise;
sub new {
    my ($class, $executor) = @_;
    my $self = {};
    bless $self, $class;
    $executor->(sub {}, sub {});
    return $self;
}
1;
