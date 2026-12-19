#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "8cb2a5a3c656ebd0d55a56c427c514c80e778a20e1e1238dd2cc145aedbb3019", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "perl5"}
# tree_fallback.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# Fallback tree generator for when the `tree` binary is unavailable.
#
# Produces output similar to `tree -a -L <depth>` and writes it to
# important/openclaw-tree.txt with a timestamp header.
use strict;
use warnings;

use File::Basename qw(dirname);
use File::Path qw(make_path);
use POSIX qw(strftime);
use Time::HiRes qw(gettimeofday);

my $WORKSPACE = '/workspace';
my $DEPTH     = 6;
my %SKIP      = map { $_ => 1 }
    qw(.git node_modules __pycache__ venv .cache .npm .local);
my $OUT = "$WORKSPACE/important/openclaw-tree.txt";

# Equivalent of datetime.now().isoformat(): local time with microseconds.
sub iso_now {
    my ($sec, $usec) = gettimeofday();
    return strftime('%Y-%m-%dT%H:%M:%S', localtime($sec)) . sprintf('.%06d', $usec);
}

sub walk {
    my ($path, $prefix, $depth) = @_;
    $prefix //= '';
    $depth  //= 0;
    my @lines;
    return @lines if $depth >= $DEPTH;

    my $dh;
    if (!opendir($dh, $path)) {
        return @lines;    # PermissionError/OSError -> no entries
    }
    my @names = grep { $_ ne '.' && $_ ne '..' && !$SKIP{$_} } readdir($dh);
    closedir($dh);

    # Sort key from Python: (not is_dir, name) -> directories first.
    my @entries = map {
        my $full = "$path/$_";
        { name => $_, full => $full, is_dir => (-d $full ? 1 : 0) }
    } @names;
    @entries = sort {
        $a->{is_dir} <=> $b->{is_dir} || $a->{name} cmp $b->{name}
    } @entries;

    my $last_idx = $#entries;
    for my $i (0 .. $last_idx) {
        my $entry     = $entries[$i];
        my $last      = $i == $last_idx;
        my $connector = $last ? "└── " : "├── ";
        my $suffix    = $entry->{is_dir} ? '/' : '';
        push @lines, $prefix . $connector . $entry->{name} . $suffix;
        if ($entry->{is_dir} && !-l $entry->{full}) {
            my $extension = $last ? "    " : "│   ";
            push @lines, walk($entry->{full}, $prefix . $extension, $depth + 1);
        }
    }
    return @lines;
}

sub main {
    my @lines = ($WORKSPACE);
    push @lines, walk($WORKSPACE);
    my $body   = join("\n", @lines) . "\n";
    my $header =
          "# OpenClaw Workspace Tree\n"
        . "# Generiert: " . iso_now() . "\n"
        . "# Fallback (tree binary nicht verfuegbar), Tiefe $DEPTH\n"
        . "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n";
    make_path(dirname($OUT));
    open(my $fh, '>', $OUT) or die "Kann $OUT nicht oeffnen: $!\n";
    print {$fh} $header, $body;
    close($fh) or die "Kann $OUT nicht schliessen: $!\n";
    my $count = scalar @lines;
    print "openclaw-tree.txt aktualisiert (Fallback): $OUT ($count Eintraege)\n";
}

main() unless caller;
