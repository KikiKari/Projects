#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "8e805bf79a0c034bfa20c10aa6940df21adc6ea694b0fb16bd8af9cf7a3c9fe6", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "perl5"}
# test_issue_controls.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Test2::V0;
use File::Spec;

# Simulate Node.js require behavior with simple hash references
my $fs = {
    readFileSync => sub {
        my ($file, $encoding) = @_;
        open my $fh, '<:encoding(UTF-8)', $file or die "Cannot open $file: $!";
        local $/;
        my $content = <$fh>;
        close $fh;
        return $content;
    }
};

my $path = {
    join => sub { File::Spec->catfile(@_) },
    dirname => sub { (File::Spec->splitpath(shift))[1] }
};

my $vm = {
    createContext => sub {
        my ($sandbox) = @_;
        return $sandbox;
    },
    runInContext => sub {
        my ($code, $context) = @_;
        # Evaluate code in the context of the provided sandbox
        eval $code;
        die "Error running code in context: $@" if $@;
    }
};

# Load source file content
my $source_file = File::Spec->catfile(dirname(__FILE__), '..', 'browser-extension', 'sidepanel.js');
my $source = $fs->{readFileSync}->($source_file, 'utf8');

# Helper to extract code fragments
sub fragment {
    my ($start, $end) = @_;
    my $a = index($source, $start);
    my $b = index($source, $end, $a + length($start));
    ok($a >= 0 && $b > $a, "Fragment found");
    return substr($source, $a, $b - $a);
}

# Mock DOM elements and document
sub controls {
    my %elements;
    my $document = { activeElement => undef };

    # Tie elements hash to auto-vivify with mock element objects
    tie %elements, 'MockElements', $document;

    return { elements => \%elements, document => $document };
}

# Tie class for auto-vivifying mock elements
package MockElements;
use Tie::Hash;
our @ISA = qw(Tie::StdHash);

sub TIEHASH {
    my ($class, $document) = @_;
    return bless { document => $document }, $class;
}

sub FETCH {
    my ($self, $id) = @_;
    unless (exists $self->{$id}) {
        $self->{$id} = {
            hidden => 1,
            disabled => 0,
            textContent => 'Off',
            handlers => {},
            value => '',
            checked => 0,
            addEventListener => sub {
                my ($name, $fn) = @_;
                $self->{$id}->{handlers}->{$name} = $fn;
            },
            focus => sub {
                $self->{document}->{activeElement} = $self->{$id};
            },
            click => sub {
                my ($event) = @_;
                $event //= { target => $self->{$id} };
                return $self->{$id}->{handlers}->{click}->($event) if exists $self->{$id}->{handlers}->{click};
                return undef;
            },
            querySelectorAll => sub {
                my ($selector) = @_;
                return [] unless exists $self->{$id}->{_query_result};
                return $self->{$id}->{_query_result};
            }
        };
    }
    return $self->{$id};
}

# Main test cases adapted from JavaScript

# Test 175
sub test_175 {
    for my $enabled (0, 1) {
        my @spoken;
        my $s = {
            core => {}, # Placeholder for core module
            filterExternalSpeechTriggers => $enabled,
            externalSpeechTriggerCharacters => '.',
            speechEnabled => 1,
            speechQueue => [],
            elements => { 'speech-status' => {} },
            pumpSpeech => sub {},
            speechText => sub {
                my ($item) = @_;
                return "Autor sagt " . $item->{content};
            },
            speechLang => sub { return 'de'; },
            serviceSpeech => sub {
                my ($text) = @_;
                push @spoken, $text;
            },
            browserSpeech => sub {
                ok(0, "Unexpected fallback");
            }
        };

        my $ctx = $vm->{createContext}->($s);
        $vm->{runInContext}->(fragment('  async function speakItem(', '  async function pumpSpeech('), $ctx);
        $vm->{runInContext}->(fragment('  function enqueueSpeech(', '  function '), $ctx);

        for my $content ('.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer') {
            # Simulate async call
            $s->{speakItem}->({content => $content});
            $s->{enqueueSpeech}->({content => $content});
        }

        is(@spoken, $enabled ? 2 : 5, "Spoken count matches expected");
        is(@{$s->{speechQueue}}, $enabled ? 2 : 5, "Queue length matches expected");
    }
}

# Test 187 input truncation
sub test_187_input_truncation {
    my @calls;
    my $ctrls = controls();
    my $s = {
        %$ctrls,
        core => {},
        filterExternalSpeechTriggers => 0,
        externalSpeechTriggerCharacters => '.',
        send => sub {
            my ($type, $payload) = @_;
            push @calls, { type => $type, %$payload };
        }
    };

    # Run the relevant code fragment
    my $code_fragment = fragment('  elements["filter-external-speech-triggers"].addEventListener','  elements["game-mode"].addEventListener');
    eval $code_fragment;
    die "Error in test_187_input_truncation code: $@" if $@;

    # Test input value truncation
    my $input = $s->{elements}->{'external-speech-trigger-characters'};
    $input->{value} = '.,-;:!';
    $input->{handlers}->{input}->();
    is($input->{value}, '.,-;:', "Input truncated correctly");

    is($calls[-1]->{externalSpeechTriggerCharacters}, '.,-;:', "Send called with correct value");

    # Test checkbox change
    my $toggle = $s->{elements}->{'filter-external-speech-triggers'};
    $toggle->{checked} = 1;
    $toggle->{handlers}->{change}->();
    $toggle->{checked} = 0;
    $toggle->{handlers}->{change}->();
    is($input->{value}, '.,-;:', "Input value preserved");
    is($input->{disabled}, 0, "Input not disabled");

    is($calls[-1]->{filterExternalSpeechTriggers}, 0, "Filter setting sent correctly");

    # Test emoji truncation
    $input->{value} = '😀😁😂😃😄😅';
    $input->{handlers}->{input}->();
    is($input->{value}, '😀😁😂😃😄', "Emoji input truncated correctly");

    # Test empty input
    $input->{value} = '';
    $input->{handlers}->{input}->();
    is($calls[-1]->{externalSpeechTriggerCharacters}, '', "Empty input handled correctly");
}

# Test 187 custom prefixes
sub test_187_custom_prefixes {
    for my $enabled (0, 1) {
        my @spoken;
        my $s = {
            core => {},
            filterExternalSpeechTriggers => $enabled,
            externalSpeechTriggerCharacters => '.,-',
            speechEnabled => 1,
            speechQueue => [],
            elements => { 'speech-status' => {} },
            pumpSpeech => sub {},
            speechText => sub {
                my ($item) = @_;
                return "Autor sagt " . $item->{content};
            },
            speechLang => sub { return 'de'; },
            serviceSpeech => sub {
                my ($text) = @_;
                push @spoken, $text;
            },
            browserSpeech => sub {
                ok(0, "Unexpected fallback");
            }
        };

        my $ctx = $vm->{createContext}->($s);
        $vm->{runInContext}->(fragment('  async function speakItem(', '  async function pumpSpeech('), $ctx);
        $vm->{runInContext}->(fragment('  function enqueueSpeech(', '  function '), $ctx);

        for my $content ('.Hallo', ',Hallo', '- Hallo', 'Hallo, zusammen.') {
            $s->{speakItem}->({content => $content});
            $s->{enqueueSpeech}->({content => $content});
        }

        is(@spoken, $enabled ? 1 : 4, "Custom prefix spoken count matches");
        is(@{$s->{speechQueue}}, $enabled ? 1 : 4, "Custom prefix queue length matches");
    }
}

# Test 176 speech switch
sub test_176_speech_switch {
    my $s = controls();
    $s->{speechEnabled} = 0;
    $s->{send} = sub {};
    $s->{refresh} = sub {};
    $s->{activateSpeech} = sub { $s->{speechEnabled} = 1; };
    $s->{stopSpeech} = sub { $s->{speechEnabled} = 0; };

    # Run relevant code fragment
    my $code_fragment = fragment('  elements["toggle-speech"].addEventListener','  elements["speech-volume"].addEventListener');
    eval $code_fragment;
    die "Error in test_176_speech_switch code: $@" if $@;

    # First click - should enable speech
    $s->{elements}->{'toggle-speech'}->click();
    is($s->{speechEnabled}, 1, "Speech enabled after first click");

    # Second click with failure - should remain enabled but show error
    $s->{send} = sub { die "failed"; };
    $s->{elements}->{'toggle-speech'}->click();
    is($s->{speechEnabled}, 1, "Speech remains enabled after failed request");
    like($s->{elements}->{'speech-status'}->{textContent}, qr/failed/, "Error message displayed");

    # Third click - should disable speech
    $s->{send} = sub {};
    $s->{elements}->{'toggle-speech'}->click();
    is($s->{speechEnabled}, 0, "Speech disabled after successful request");
}

# Test 176 connection state
sub test_176_connection_state {
    my @calls;
    my $s = controls();
    $s->{currentState} = { hook => { armed => 0 } };
    $s->{send} = sub {
        my ($cmd) = @_;
        push @calls, $cmd;
    };
    $s->{refresh} = sub {
        $s->{currentState}->{hook}->{armed} = !$s->{currentState}->{hook}->{armed};
    };

    # Run relevant code fragment
    my $code_fragment = fragment('  elements["toggle-hook"].addEventListener','  elements["reset-tab"].addEventListener');
    eval $code_fragment;
    die "Error in test_176_connection_state code: $@" if $@;

    # Toggle twice
    $s->{elements}->{'toggle-hook'}->click();
    $s->{elements}->{'toggle-hook'}->click();
    is(\@calls, ['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK'], "Hook commands sent correctly");

    # Fail case
    $s->{send} = sub { die "failed"; };
    $s->{elements}->{'toggle-hook'}->click();
    is($s->{currentState}->{hook}->{armed}, 0, "State remains unchanged on failure");
    like($s->{elements}->{notice}->{textContent}, qr/failed/, "Error message shown");
}

# Test 176 connection dialog focus
sub test_176_connection_dialog_focus {
    my $s = controls();

    # Run relevant code fragments
    my $code1 = fragment('  elements["open-connection-settings"].addEventListener','  elements["open-speech-settings"].addEventListener');
    eval $code1;
    die "Error in test_176_connection_dialog_focus code1: $@" if $@;

    my $key;
    $s->{document}->{addEventListener} = sub {
        my ($name, $fn) = @_;
        $key = $fn if $name eq "keydown";
    };

    my $code2 = fragment('  document.addEventListener("keydown"','  elements["keep-speech-active"].addEventListener');
    eval $code2;
    die "Error in test_176_connection_dialog_focus code2: $@" if $@;

    # Open dialog
    $s->{elements}->{'open-connection-settings'}->click();
    is($s->{elements}->{'connection-settings-modal'}->{hidden}, 0, "Modal opened");
    is($s->{document}->{activeElement}, $s->{elements}->{'close-connection-settings'}, "Focus moved to close button");

    # Setup tab navigation
    my $first = $s->{elements}->{'close-connection-settings'};
    my $last = $s->{elements}->{'quick-recover-seconds'};
    $s->{elements}->{'connection-settings-modal'}->{_query_result} = [$first, $last];

    my $prevented = 0;
    my $prevent_default = sub { $prevented++; };

    # Shift+Tab
    $key->({key => 'Tab', shiftKey => 1, preventDefault => $prevent_default});
    is($s->{document}->{activeElement}, $last, "Shift+Tab moves to last element");

    # Tab
    $key->({key => 'Tab', shiftKey => 0, preventDefault => $prevent_default});
    is($s->{document}->{activeElement}, $first, "Tab moves to first element");
    is($prevented, 2, "PreventDefault called twice");

    # Escape
    $key->({key => 'Escape'});
    is($s->{elements}->{'connection-settings-modal'}->{hidden}, 1, "Modal closed on Escape");
    is($s->{document}->{activeElement}, $s->{elements}->{'open-connection-settings'}, "Focus returned to opener");
}

# Run all tests
test_175();
test_187_input_truncation();
test_187_custom_prefixes();
test_176_speech_switch();
test_176_connection_state();
test_176_connection_dialog_focus();

done_testing();

# Helper function to get directory name (approximation)
sub dirname {
    my ($file) = @_;
    my ($volume, $directories, $filename) = File::Spec->splitpath($file);
    my @dirs = File::Spec->splitdir($directories);
    pop @dirs;
    return File::Spec->catdir($volume, @dirs);
}
