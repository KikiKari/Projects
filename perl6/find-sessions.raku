#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "e3c7fe48511dc8b8fe5cab904461127e3a3431a656fffa1210d21af7e113b8ae", "source_sha256": "a137d03b3b37332439a1592831d60479ff86315c7e6d6ed7da0fb799db0f13f7", "target_language": "perl6"}
# find-sessions.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/find-sessions.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/find-sessions.sh
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

use v6;

sub usage() {
  say q:to/USAGE/;
  Usage: find-sessions.raku [-L socket-name|-S socket-path|-A] [-q pattern]

  List tmux sessions on a socket (default tmux socket if none provided).

  Options:
    -L, --socket       tmux socket name (passed to tmux -L)
    -S, --socket-path  tmux socket path (passed to tmux -S)
    -A, --all          scan all sockets under CLAWDBOT_TMUX_SOCKET_DIR
    -q, --query        case-insensitive substring to filter session names
    -h, --help         show this help
  USAGE
}

my $socket-name = '';
my $socket-path = '';
my $query = '';
my $scan-all = False;
my $socket-dir = %*ENV<CLAWDBOT_TMUX_SOCKET_DIR> // "$*TMPDIR/clawdbot-tmux-sockets";

my @args = @*ARGS;
while @args {
  given @args.shift {
    when '-L' | '--socket' {
      $socket-name = @args.shift // '';
    }
    when '-S' | '--socket-path' {
      $socket-path = @args.shift // '';
    }
    when '-A' | '--all' {
      $scan-all = True;
    }
    when '-q' | '--query' {
      $query = @args.shift // '';
    }
    when '-h' | '--help' {
      usage();
      exit 0;
    }
    default {
      put "Unknown option: $_" >&2;
      usage();
      exit 1;
    }
  }
}

if $scan-all && ($socket-name ne '' || $socket-path ne '') {
  put "Cannot combine --all with -L or -S" >&2;
  exit 1;
}

if $socket-name ne '' && $socket-path ne '' {
  put "Use either -L or -S, not both" >&2;
  exit 1;
}

my $tmux-exists = shell('command -v tmux', :out).out.slurp(:close) ne '';
unless $tmux-exists {
  put "tmux not found in PATH" >&2;
  exit 1;
}

sub list-sessions($label, @tmux-args) {
  my @cmd = <tmux>, @tmux-args, 'list-sessions', '-F', '#{session_name}\t#{session_attached}\t#{session_created_string}';
  my $result = shell(@cmd, :out, :err);
  my $sessions = $result.out.slurp(:close);

  if $result.exit != 0 || $sessions eq '' {
    put "No tmux server found on $label" >&2;
    return False;
  }

  if $query ne '' {
    $sessions = $sessions.lines.grep(*.lc.contains($query.lc)).join("\n");
  }

  if $sessions eq '' {
    put "No sessions found on $label";
    return True;
  }

  put "Sessions on $label:";
  for $sessions.lines -> $line {
    my ($name, $attached, $created) = $line.split("\t", 3);
    my $attached-label = $attached eq '1' ?? 'attached' !! 'detached';
    put "  - $name ($attached-label, started $created)";
  }

  return True;
}

if $scan-all {
  unless $socket-dir.IO.d {
    put "Socket directory not found: $socket-dir" >&2;
    exit 1;
  }

  my @sockets = $socket-dir.IO.dir(:test<:f>, :test<:s>).grep(*.IO.s).map(*.Str);
  if @sockets == 0 {
    put "No sockets found under $socket-dir" >&2;
    exit 1;
  }

  my $exit-code = 0;
  for @sockets -> $sock {
    unless $sock.IO.s && $sock.IO.l {
      next;
    }
    unless list-sessions("socket path '$sock'", '-S', $sock) {
      $exit-code = 1;
    }
  }
  exit $exit-code;
}

my @tmux-args;
my $socket-label = 'default socket';

if $socket-name ne '' {
  @tmux-args = '-L', $socket-name;
  $socket-label = "socket name '$socket-name'";
} elsif $socket-path ne '' {
  @tmux-args = '-S', $socket-path;
  $socket-label = "socket path '$socket-path'";
}

list-sessions($socket-label, @tmux-args) or exit 1;
