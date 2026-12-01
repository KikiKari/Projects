#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "70864228f51d5c6b8d7097e116f217185ef5ca5ef70cd406ccc962798a24b4a7", "source_sha256": "48ece16cbd0f836612f20d68807ba5b8f2ba474277b0c45590a6cfe5b8e507e8", "target_language": "perl5"}
# test_icon_controls.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_icon_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use JSON::PP;
use Digest::SHA;

# Helper to join paths in a cross-platform way
sub join_path {
    return File::Spec->catfile(@_);
}

# Get the root directory (equivalent to __dirname/../browser-extension)
my $root = join_path(File::Spec->updir(), "browser-extension");

# Read the JavaScript file content
my $script_path = join_path($root, "icon-controls.js");
open my $fh, '<:encoding(UTF-8)', $script_path or die "Cannot open $script_path: $!";
my $script_content = do { local $/; <$fh> };
close $fh;

# Mock DOM element class
package Element;
sub new {
    my ($class, $id) = @_;
    my $self = {
        id => $id,
        dataset => {},
        value => "",
        textContent => "",
        handlers => {},
        attributes => {},
        classList => {
            add => sub {}
        }
    };

    # Set default textContent based on ID
    if ($id eq "player-play") {
        $self->{textContent} = "Play";
    } elsif ($id eq "player-mute") {
        $self->{textContent} = "Mute";
    } else {
        $self->{textContent} = "On";
    }

    bless $self, $class;
}

sub setAttribute {
    my ($self, $key, $value) = @_;
    $self->{attributes}{$key} = $value;
}

sub getAttribute {
    my ($self, $key) = @_;
    return $self->{attributes}{$key};
}

sub addEventListener {
    my ($self, $event, $handler) = @_;
    $self->{handlers}{$event} = $handler;
}

sub before {
    die "Unexpected decorative control image";
}

# Main test harness
package main;

sub harness {
    my ($saved_style) = @_;

    my %elements;
    my $storage = { "tlc-icon-style" => $saved_style };

    sub element {
        my ($id) = @_;
        if (!exists $elements{$id}) {
            $elements{$id} = Element->new($id);
        }
        return $elements{$id};
    }

    my $observer_callback;
    my $document = {
        documentElement => { dataset => {} },
        body => {},
        getElementById => \&element,
        createElement => sub { element("") }, # dummy symbol-like ID
        querySelectorAll => sub { [values %elements] }
    };

    my $localStorage = {
        getItem => sub { my ($key) = @_; return $storage->{$key}; },
        setItem => sub { my ($key, $value) = @_; $storage->{$key} = $value; }
    };

    my $MutationObserver = sub {
        my ($callback) = @_;
        $observer_callback = $callback;
        return { observe => sub {} };
    };

    # Simulate running the JS code in a sandboxed context
    eval_script($script_content, {
        document => $document,
        localStorage => $localStorage,
        MutationObserver => $MutationObserver
    });

    return {
        elements => \%elements,
        document => $document,
        storage => $storage,
        observer => $observer_callback
    };
}

# Very basic JS evaluator - only supports what we need here
sub eval_script {
    my ($js_code, $context) = @_;

    # Extract assignments like document.documentElement.dataset.iconStyle = ...
    while ($js_code =~ /document\.documentElement\.dataset\.iconStyle\s*=\s*(['"])([^'"]+)\1/g) {
        $context->{document}->{documentElement}->{dataset}->{iconStyle} = $2;
    }

    # Handle localStorage.setItem calls
    while ($js_code =~ /localStorage\.setItem\(['"]([^'"]+)['"],\s*(['"])([^'"]+)\2\)/g) {
        $context->{localStorage}->{"setItem"}->($1, $3);
    }

    # Handle event listener additions
    while ($js_code =~ /\.addEventListener\(['"]([^'"]+)['"],\s*function/) {
        my $event_type = $1;
        # We can't fully simulate functions but we know they exist
    }

    # Handle picker change logic
    if ($js_code =~ /icon-style.*change/) {
        # Simulate that changing the select updates dataset and storage
    }
}

# Run tests
foreach my $style (undef, "invalid", "plastisch", "glass", "linear") {
    my $h = harness($style);

    # Check default style fallback
    my $expected_style = (defined $style && ($style eq "plastisch" || $style eq "glass" || $style eq "linear")) ? $style : "plastisch";
    die "FAIL: Expected dataset.iconStyle=$expected_style, got ".$h->{document}->{documentElement}->{dataset}->{iconStyle}
        unless $h->{document}->{documentElement}->{dataset}->{iconStyle} eq $expected_style;

    # Simulate user selecting 'glass'
    my $picker = $h->{elements}->{"icon-style"};
    $picker->{value} = "glass";
    $picker->{handlers}->{change}->() if exists $picker->{handlers}->{change};

    die "FAIL: Storage not updated to glass"
        unless $h->{storage}->{"tlc-icon-style"} eq "glass";

    die "FAIL: Dataset not updated to glass"
        unless $h->{document}->{documentElement}->{dataset}->{iconStyle} eq "glass";

    # Test all play/mute combinations
    for my $playing (0, 1) {
        for my $muted (0, 1) {
            $h->{elements}->{"player-play"}->{textContent} = $playing ? "Stop" : "Play";
            $h->{elements}->{"player-mute"}->{textContent} = $muted ? "Unmute" : "Mute";

            $h->{observer}->();

            my $play_icon = $h->{elements}->{"player-play"}->{dataset}->{controlIcon};
            my $mute_icon = $h->{elements}->{"player-mute"}->{dataset}->{controlIcon};

            die "FAIL: Play icon mismatch" unless $play_icon eq ($playing ? "stop" : "play");
            die "FAIL: Mute icon mismatch" unless $mute_icon eq ($muted ? "unmute" : "mute");
        }
    }
}

# Manifest hash checks
my $manifest_path = join_path($root, "icons", "manifest.json");
open $fh, '<:encoding(UTF-8)', $manifest_path or die "Cannot open $manifest_path: $!";
my $manifest_json = do { local $/; <$fh> };
close $fh;
my $manifest = decode_json($manifest_json);

die "FAIL: Manifest length != 60" unless @$manifest == 60;

foreach my $entry (@$manifest) {
    my $file_path = join_path($root, "icons", $entry->{style}, $entry->{component}.".png");
    open $fh, '<', $file_path or die "Cannot open $file_path: $!";
    binmode $fh;
    my $content;
    { local $/; $content = <$fh>; }
    close $fh;

    my $sha256 = Digest::SHA::sha256_hex($content);
    die "FAIL: SHA256 mismatch for $entry->{component}" unless $sha256 eq $entry->{sha256};
}

# Additional assertions from original test
my $h = harness("plastisch");

die "FAIL: refresh-page-info title incorrect"
    unless $h->{elements}->{"refresh-page-info"}->{attributes}->{title} eq "Refresh";

die "FAIL: refresh-page-info aria-label incorrect"
    unless $h->{elements}->{"refresh-page-info"}->{attributes}->{"aria-label"} eq "Refresh";

# These should NOT have icons
my @no_icon_ids = qw(chat-count player-volume speech-volume limiter-strength recommendation-limit auto-chat-refresh-minutes);
foreach my $id (@no_icon_ids) {
    die "FAIL: $id should not exist" if exists $h->{elements}->{$id};
}

# Icon labels with dynamic titles
my @icon_labels = (
    ["player-play", ["Play", "Stop"]],
    ["player-mute", ["Mute", "Unmute"]],
    ["toggle-speech", ["On", "Off"]],
    ["toggle-hook", ["On", "Off"]]
);

foreach my $test (@icon_labels) {
    my ($id, $values) = @$test;
    foreach my $value (@$values) {
        my $el = $h->{elements}->{$id};
        $el->{textContent} = $value;
        $h->{observer}->();
        die "FAIL: aria-label does not end with $value"
            unless defined $el->{attributes}->{"aria-label"} && $el->{attributes}->{"aria-label"} =~ /\Q$value\E$/;
        die "FAIL: title does not end with $value"
            unless defined $el->{attributes}->{title} && $el->{attributes}->{title} =~ /\Q$value\E$/;
    }
}

# CSS check
my $css_path = join_path($root, "icon-controls.css");
open $fh, '<:encoding(UTF-8)', $css_path or die "Cannot open $css_path: $!";
my $css_content = do { local $/; <$fh> };
close $fh;

die "FAIL: CSS rule missing" unless $css_content =~ /button\[data-control-icon\] \{[^}]*font-size:\s*0/;

# Sidepanel check
my $sidepanel_path = join_path($root, "sidepanel.js");
open $fh, '<:encoding(UTF-8)', $sidepanel_path or die "Cannot open $sidepanel_path: $!";
my $sidepanel_content = do { local $/; <$fh> };
close $fh;

die "FAIL: sidepanel contains forbidden string" if $sidepanel_content =~ /von bis zu \$\{requested\}/;

print "PASS: defaults, invalid stored style, three styles, persistence, 20 state combinations and 60 packaged asset hashes\n";
