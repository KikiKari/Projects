#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "373b3616cd3caec63f0a9375047dbea9732f20f2da712407fdc6debb1fa9e798", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "perl5"}
# wait-for-text.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Time::HiRes qw(sleep);
use POSIX ();

sub usage {
    print <<'USAGE';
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

my $target   = '';
my $pattern  = '';
my $grep_flag = '-E';
my $timeout  = '15';
my $interval = '0.5';
my $lines    = '1000';

while (@ARGV) {
    my $option = shift @ARGV;

    if ($option eq '-t' || $option eq '--target') {
        $target = @ARGV ? shift @ARGV : '';
    }
    elsif ($option eq '-p' || $option eq '--pattern') {
        $pattern = @ARGV ? shift @ARGV : '';
    }
    elsif ($option eq '-F' || $option eq '--fixed') {
        $grep_flag = '-F';
    }
    elsif ($option eq '-T' || $option eq '--timeout') {
        $timeout = @ARGV ? shift @ARGV : '';
    }
    elsif ($option eq '-i' || $option eq '--interval') {
        $interval = @ARGV ? shift @ARGV : '';
    }
    elsif ($option eq '-l' || $option eq '--lines') {
        $lines = @ARGV ? shift @ARGV : '';
    }
    elsif ($option eq '-h' || $option eq '--help') {
        usage();
        exit 0;
    }
    else {
        print STDERR "Unknown option: $option\n";
        usage();
        exit 1;
    }
}

if ($target eq '' || $pattern eq '') {
    print STDERR "target and pattern are required\n";
    usage();
    exit 1;
}

if ($timeout !~ /\A[0-9]+\z/) {
    print STDERR "timeout must be an integer number of seconds\n";
    exit 1;
}

if ($lines !~ /\A[0-9]+\z/) {
    print STDERR "lines must be an integer\n";
    exit 1;
}

my $tmux_found = 0;
for my $directory (split /:/, ($ENV{PATH} // ''), -1) {
    $directory = '.' if $directory eq '';
    if (-f "$directory/tmux" && -x "$directory/tmux") {
        $tmux_found = 1;
        last;
    }
}

if (!$tmux_found) {
    print STDERR "tmux not found in PATH\n";
    exit 1;
}

sub capture_pane {
    my ($target, $lines) = @_;
    my $output = '';

    pipe(my $reader, my $writer) or return $output;
    my $pid = fork();
    if (!defined $pid) {
        close $reader;
        close $writer;
        return $output;
    }

    if ($pid == 0) {
        close $reader;
        open STDOUT, '>&', $writer or POSIX::_exit(127);
        close $writer;
        open STDERR, '>', '/dev/null' or POSIX::_exit(127);
        exec 'tmux', 'capture-pane', '-p', '-J', '-t', $target, '-S', "-$lines";
        POSIX::_exit(127);
    }

    close $writer;
    binmode $reader;
    {
        local $/;
        $output = <$reader> // '';
    }
    close $reader;
    waitpid($pid, 0);

    # Command substitution removes trailing newline characters.
    $output =~ s/\n+\z//;
    return $output;
}

my $regex;
if ($grep_flag eq '-E') {
    {
        local $SIG{__WARN__} = sub {};
        $regex = eval { qr/$pattern/ };
    }
}

my $deadline = time() + $timeout;

while (1) {
    my $pane_text = capture_pane($target, $lines);
    my $found = 0;

    if ($grep_flag eq '-F') {
        for my $line (split /\n/, "$pane_text\n", -1) {
            if (index($line, $pattern) >= 0) {
                $found = 1;
                last;
            }
        }
    }
    elsif (defined $regex) {
        for my $line (split /\n/, "$pane_text\n", -1) {
            if ($line =~ $regex) {
                $found = 1;
                last;
            }
        }
    }

    exit 0 if $found;

    if (time() >= $deadline) {
        print STDERR "Timed out after ${timeout}s waiting for pattern: $pattern\n";
        print STDERR "Last ${lines} lines from $target:\n";
        print STDERR "$pane_text\n";
        exit 1;
    }

    sleep($interval);
}
