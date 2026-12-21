#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "41d734251370aa533f93316b63017e01dcff5a8b843f38f21269ab5c118c5507", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "perl6"}
# wait-for-text.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

sub usage() {
    print q:to/USAGE/;
Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help
USAGE
}

my $target = '';
my $pattern = '';
my $fixed = False;
my $timeout = '15';
my $interval = '0.5';
my $lines = '1000';

my @args = @*ARGS;
while @args {
    my $option = @args.shift;

    given $option {
        when '-t' | '--target'   { $target = @args.shift // '' }
        when '-p' | '--pattern'  { $pattern = @args.shift // '' }
        when '-F' | '--fixed'    { $fixed = True }
        when '-T' | '--timeout'  { $timeout = @args.shift // '' }
        when '-i' | '--interval' { $interval = @args.shift // '' }
        when '-l' | '--lines'    { $lines = @args.shift // '' }
        when '-h' | '--help'     { usage(); exit 0 }
        default {
            note "Unknown option: $option";
            usage();
            exit 1;
        }
    }
}

unless $target.chars && $pattern.chars {
    note 'target and pattern are required';
    usage();
    exit 1;
}

unless $timeout ~~ /^ \d+ $/ {
    note 'timeout must be an integer number of seconds';
    exit 1;
}

unless $lines ~~ /^ \d+ $/ {
    note 'lines must be an integer';
    exit 1;
}

my $path = %*ENV<PATH> // '';
my $tmux-found = False;
for $path.split(':') -> $directory {
    my $candidate = ($directory.chars ?? $directory !! '.') ~ '/tmux';
    if $candidate.IO ~~ :x {
        $tmux-found = True;
        last;
    }
}

unless $tmux-found {
    note 'tmux not found in PATH';
    exit 1;
}

my $deadline = DateTime.now.posix.Int + $timeout.Int;

loop {
    my $capture = run 'tmux', 'capture-pane', '-p', '-J', '-t', $target,
        '-S', "-$lines", :out, :err;

    my $pane-text = $capture.out.slurp;
    $capture.err.slurp;
    $capture.exitcode;

    $pane-text ~~ s/\n+ $//;

    my $grep = run 'grep', ($fixed ?? '-F' !! '-E'), '--', $pattern,
        :in, :out, :err;
    $grep.in.print($pane-text ~ "\n");
    $grep.in.close;
    $grep.out.slurp;
    $grep.err.slurp;
    my $grep-status = $grep.exitcode;

    exit 0 if $grep-status == 0;

    if DateTime.now.posix.Int >= $deadline {
        note "Timed out after {$timeout}s waiting for pattern: $pattern";
        note "Last {$lines} lines from $target:";
        note $pane-text;
        exit 1;
    }

    my $sleeper = run 'sleep', $interval;
    my $sleep-status = $sleeper.exitcode;
    exit $sleep-status if $sleep-status != 0;
}
