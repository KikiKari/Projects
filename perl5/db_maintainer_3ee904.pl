#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "5067ba83ee60b28114c7ecf8d9fd35533979a7e9782e7e5ab5d074853f16986b", "source_sha256": "3ee904e4ee842489bd9bef8522f5a93fc06583e6cb1c3c5243afae19a4e2ed5f", "target_language": "perl5"}
# db_maintainer.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/db-maintainer/scripts/db_maintainer.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Digest::MD5 ();
use File::Copy qw(copy);
use File::Find qw(find);
use File::Path qw(make_path);
use File::Spec;
use IO::Select;
use IPC::Open3;
use JSON::PP ();
use POSIX qw(strftime WNOHANG);
use Symbol qw(gensym);
use Time::HiRes qw(time sleep);

my $WORKSPACE = '/home/openclaw/.openclaw/workspace';
my $DB_DIR = File::Spec->catdir($WORKSPACE, 'db');
my $BACKUP_DIR = File::Spec->catdir($DB_DIR, 'backups');
my $LOG_DIR = File::Spec->catdir($WORKSPACE, 'logs', 'db-maintainer');
my $IMPORTANT_DIR = File::Spec->catdir($WORKSPACE, 'important');

make_path($BACKUP_DIR);
make_path($LOG_DIR);

sub iso_now {
    return strftime('%Y-%m-%dT%H:%M:%S', localtime());
}

sub exception_message {
    my ($message) = @_;
    $message = '' unless defined $message;
    $message =~ s/\s+\z//;
    return $message;
}

sub run_command {
    my ($argv, $timeout) = @_;

    my ($stdin, $stdout);
    my $stderr = gensym();
    my $pid = IPC::Open3::open3($stdin, $stdout, $stderr, @$argv);
    close $stdin;

    binmode $stdout;
    binmode $stderr;

    my $select = IO::Select->new($stdout, $stderr);
    my %buffers = (
        fileno($stdout) => '',
        fileno($stderr) => '',
    );
    my %handles = (
        fileno($stdout) => $stdout,
        fileno($stderr) => $stderr,
    );

    my $start = time();
    my $child_status;
    my $child_done = 0;

    while ($select->count() || !$child_done) {
        if (time() - $start >= $timeout) {
            kill 'TERM', $pid;
            sleep(0.2);
            kill 'KILL', $pid;
            waitpid($pid, 0);
            close $_ for values %handles;
            die "Command timed out after $timeout seconds";
        }

        for my $fh ($select->can_read(0.1)) {
            my $fd = fileno($fh);
            my $bytes = '';
            my $read = sysread($fh, $bytes, 8192);

            if (!defined $read) {
                next if $!{EINTR};
                $select->remove($fh);
                close $fh;
                delete $handles{$fd};
                next;
            }

            if ($read == 0) {
                $select->remove($fh);
                close $fh;
                delete $handles{$fd};
                next;
            }

            $buffers{$fd} .= $bytes;
        }

        if (!$child_done) {
            my $result = waitpid($pid, WNOHANG);
            if ($result == $pid) {
                $child_status = $?;
                $child_done = 1;
            }
        }
    }

    if (!$child_done) {
        waitpid($pid, 0);
        $child_status = $?;
    }

    my $returncode = ($child_status >> 8);
    $returncode = -1 if $child_status & 127;

    return {
        returncode => $returncode,
        stdout     => $buffers{fileno($stdout)} // '',
        stderr     => $buffers{fileno($stderr)} // '',
    };
}

package Logger;

sub new {
    my ($class) = @_;
    my $today = main::strftime('%Y-%m-%d', localtime());
    return bless {
        log_file => File::Spec->catfile($main::LOG_DIR, "$today.log"),
    }, $class;
}

sub log {
    my ($self, $level, $message) = @_;
    my $timestamp = main::strftime('%Y-%m-%d %H:%M:%S', localtime());
    my $line = "[$timestamp] [$level] $message";

    print "$line\n";
    open my $fh, '>>', $self->{log_file}
        or die "Could not open log file $self->{log_file}: $!";
    print {$fh} "$line\n"
        or die "Could not write to log file $self->{log_file}: $!";
    close $fh
        or die "Could not close log file $self->{log_file}: $!";
}

sub info  { $_[0]->log('INFO',  $_[1]) }
sub warn  { $_[0]->log('WARN',  $_[1]) }
sub error { $_[0]->log('ERROR', $_[1]) }

package DatabaseMaintainer;

sub new {
    my ($class) = @_;
    return bless {
        logger        => Logger->new(),
        state_file    => File::Spec->catfile($main::DB_DIR, 'maintainer_state.json'),
        retention_days => 3,
    }, $class;
}

sub load_state {
    my ($self) = @_;
    if (-e $self->{state_file}) {
        open my $fh, '<', $self->{state_file}
            or die "Could not open $self->{state_file}: $!";
        local $/;
        my $json = <$fh>;
        close $fh or die "Could not close $self->{state_file}: $!";
        return JSON::PP->new->decode($json);
    }

    return {
        last_check      => undef,
        last_backup     => undef,
        last_tree_update => undef,
        file_hashes     => {},
    };
}

sub save_state {
    my ($self, $state) = @_;
    open my $fh, '>', $self->{state_file}
        or die "Could not open $self->{state_file}: $!";
    print {$fh} JSON::PP->new->pretty->encode($state)
        or die "Could not write to $self->{state_file}: $!";
    close $fh or die "Could not close $self->{state_file}: $!";
}

sub get_file_hash {
    my ($self, $filepath) = @_;
    my $digest = eval {
        open my $fh, '<', $filepath or die "Could not open file: $!";
        binmode $fh;
        my $md5 = Digest::MD5->new;
        $md5->addfile($fh);
        close $fh;
        $md5->hexdigest;
    };
    return $@ ? undef : $digest;
}

sub run_tree_command {
    my ($self) = @_;
    my $result = eval {
        main::run_command(['tree', '-a', '-L', '8', $main::WORKSPACE], 60);
    };

    if ($@) {
        $self->{logger}->error('tree command Exception: ' . main::exception_message($@));
        return undef;
    }

    if ($result->{returncode} == 0) {
        $self->{logger}->info('tree -a -L 8 erfolgreich ausgeführt');
        return $result->{stdout};
    }

    $self->{logger}->error("tree command fehlgeschlagen: $result->{stderr}");
    return undef;
}

sub update_tree_file {
    my ($self, $tree_output) = @_;
    return 0 unless $tree_output;

    my $tree_file = File::Spec->catfile($main::IMPORTANT_DIR, 'openclaw-tree.txt');
    my $header = "# OpenClaw Workspace Tree\n"
        . '# Generiert: ' . main::iso_now() . "\n"
        . "# Befehl: tree -a -L 8 $main::WORKSPACE\n"
        . "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n";

    my $ok = eval {
        open my $fh, '>', $tree_file or die "Could not open $tree_file: $!";
        print {$fh} $header, $tree_output or die "Could not write $tree_file: $!";
        close $fh or die "Could not close $tree_file: $!";
        1;
    };

    if ($ok) {
        $self->{logger}->info("openclaw-tree.txt aktualisiert: $tree_file");
        return 1;
    }

    $self->{logger}->error('Fehler beim Schreiben von openclaw-tree.txt: '
        . main::exception_message($@));
    return 0;
}

sub scan_documentations {
    my ($self) = @_;
    my @docs;

    if (-d $main::WORKSPACE) {
        find(
            {
                no_chdir => 1,
                wanted   => sub {
                    my $path = $File::Find::name;
                    return unless -f $path && !-l $path;
                    return unless $path =~ /\.md\z/;
                    return if index($path, 'db/backups') >= 0;
                    return if index($path, 'node_modules') >= 0;

                    my $relative = substr($path, length($main::WORKSPACE));
                    $relative =~ s{\A/}{};
                    my @stat = stat($path);

                    push @docs, {
                        path  => $relative,
                        hash  => $self->get_file_hash($path),
                        mtime => $stat[9],
                    };
                },
            },
            $main::WORKSPACE,
        );
    }

    return \@docs;
}

sub check_for_changes {
    my ($self) = @_;
    my $state = $self->load_state();
    my $current_docs = $self->scan_documentations();

    my @changes;
    my %current_hashes;

    for my $doc (@$current_docs) {
        my $path = $doc->{path};
        $current_hashes{$path} = $doc->{hash};

        if (!exists $state->{file_hashes}{$path}) {
            push @changes, "NEW: $path";
        } elsif (
            (!defined $state->{file_hashes}{$path} && defined $doc->{hash})
            || (defined $state->{file_hashes}{$path} && !defined $doc->{hash})
            || (defined $state->{file_hashes}{$path}
                && defined $doc->{hash}
                && $state->{file_hashes}{$path} ne $doc->{hash})
        ) {
            push @changes, "CHANGED: $path";
        }
    }

    for my $old_path (keys %{$state->{file_hashes}}) {
        push @changes, "DELETED: $old_path"
            unless exists $current_hashes{$old_path};
    }

    return (\@changes, \%current_hashes);
}

sub update_databases {
    my ($self) = @_;
    my $result = eval {
        main::run_command(
            ['python3', File::Spec->catfile($main::WORKSPACE, 'scripts', 'update_docs_db.py')],
            60,
        );
    };

    if ($@) {
        $self->{logger}->error('DB-Update Exception: ' . main::exception_message($@));
        return 0;
    }

    if ($result->{returncode} == 0) {
        $self->{logger}->info('docs.db aktualisiert');
        return 1;
    }

    $self->{logger}->error("DB-Update fehlgeschlagen: $result->{stderr}");
    return 0;
}

sub update_tree_db_v2 {
    my ($self) = @_;
    my $result = eval {
        main::run_command(
            ['python3', File::Spec->catfile($main::WORKSPACE, 'scripts', 'tree_indexer_v2.py')],
            120,
        );
    };

    if ($@) {
        $self->{logger}->error('Tree-DB v2 Exception: ' . main::exception_message($@));
        return 0;
    }

    if ($result->{returncode} == 0) {
        $self->{logger}->info('tree.db v2 aktualisiert');
        return 1;
    }

    $self->{logger}->error("Tree-DB v2 fehlgeschlagen: $result->{stderr}");
    return 0;
}

sub create_backup {
    my ($self) = @_;
    my $timestamp = main::strftime('%Y-%m-%d_%H-%M', localtime());

    for my $db_name ('docs.db', 'tree.db') {
        my $source = File::Spec->catfile($main::DB_DIR, $db_name);
        next unless -e $source;

        my $backup_name = "${timestamp}_${db_name}.bak";
        my $backup_path = File::Spec->catfile($main::BACKUP_DIR, $backup_name);

        copy($source, $backup_path)
            or die "Could not copy $source to $backup_path: $!";

        my @stat = stat($source);
        chmod($stat[2] & 07777, $backup_path)
            or die "Could not set permissions on $backup_path: $!";
        utime($stat[8], $stat[9], $backup_path)
            or die "Could not set timestamps on $backup_path: $!";

        $self->{logger}->info("Backup erstellt: $backup_name");
    }

    return $timestamp;
}

sub cleanup_old_backups {
    my ($self) = @_;
    my $cutoff = time() - ($self->{retention_days} * 24 * 60 * 60);
    my $deleted = 0;

    for my $db_name ('docs.db', 'tree.db') {
        my $pattern = qr/_(?:\Q$db_name\E)\.bak\z/;

        opendir my $dh, $main::BACKUP_DIR
            or die "Could not open backup directory $main::BACKUP_DIR: $!";
        my @backups = grep { /$pattern/ } readdir $dh;
        closedir $dh;

        for my $backup_name (@backups) {
            my $backup_path = File::Spec->catfile($main::BACKUP_DIR, $backup_name);

            my $backup_time;
            if ($backup_name =~ /\A(\d{4}-\d{2}-\d{2})_(\d{2}-\d{2})_\Q$db_name\E\.bak\z/) {
                my ($date, $hm) = ($1, $2);
                my ($year, $month, $day) = split /-/, $date;
                my ($hour, $minute) = split /-/, $hm;
                my $parsed = eval {
                    Time::Piece->strptime(
                        "$year-$month-$day $hour:$minute",
                        '%Y-%m-%d %H:%M',
                    )->epoch;
                };
                $backup_time = $parsed unless $@;
            }

            if (!defined $backup_time) {
                $self->{logger}->warn("Konnte Backup-Datum nicht parsen: $backup_name");
                next;
            }

            if ($backup_time < $cutoff) {
                unlink $backup_path
                    or die "Could not delete $backup_path: $!";
                $deleted++;
                $self->{logger}->info("Altes Backup gelöscht: $backup_name");
            }
        }
    }

    if ($deleted == 0) {
        $self->{logger}->info('Keine alten Backups zum Löschen');
    } else {
        $self->{logger}->info("$deleted alte Backups gelöscht (< 3 Tage)");
    }
}

sub parse_iso_datetime {
    my ($value) = @_;
    require Time::Piece;

    if ($value =~ /\A(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2}:\d{2})(?:\.\d+)?\z/) {
        return Time::Piece->strptime("$1 $2", '%Y-%m-%d %H:%M:%S')->epoch;
    }

    die "Invalid isoformat string: '$value'";
}

sub run_cycle {
    my ($self) = @_;
    $self->{logger}->info('=' x 60);
    $self->{logger}->info('DB MAINTAINER CYCLE START');
    $self->{logger}->info('=' x 60);

    my $state = $self->load_state();

    $self->{logger}->info('Führe tree -a -L 8 aus...');
    my $tree_output = $self->run_tree_command();
    if ($tree_output) {
        $self->update_tree_file($tree_output);
        $state->{last_tree_update} = main::iso_now();
    }

    $self->{logger}->info('Aktualisiere tree.db v2...');
    $self->update_tree_db_v2();

    $self->{logger}->info('Prüfe auf Dokumentations-Änderungen...');
    my ($changes, $current_hashes) = $self->check_for_changes();

    if (@$changes) {
        $self->{logger}->info(scalar(@$changes) . ' Änderungen gefunden:');
        my $limit = @$changes < 10 ? scalar(@$changes) : 10;
        for my $index (0 .. $limit - 1) {
            $self->{logger}->info("  - $changes->[$index]");
        }
        if (@$changes > 10) {
            $self->{logger}->info('  ... und ' . (@$changes - 10) . ' weitere');
        }

        $self->{logger}->info('Aktualisiere docs.db...');
        if ($self->update_databases()) {
            $state->{last_check} = main::iso_now();
            $state->{file_hashes} = $current_hashes;
        }
    } else {
        $self->{logger}->info('Keine Dokumentations-Änderungen gefunden');
    }

    my $last_backup = $state->{last_backup};
    my $do_backup;
    if ($last_backup) {
        $do_backup = time() - main::parse_iso_datetime($last_backup) >= 60 * 60;
    } else {
        $do_backup = 1;
    }

    if ($do_backup) {
        $self->{logger}->info('Erstelle stündliches Backup...');
        my $timestamp = $self->create_backup();
        $state->{last_backup} = main::iso_now();

        $self->{logger}->info('Räume alte Backups auf (3 Tage Retention)...');
        $self->cleanup_old_backups();
    } else {
        $self->{logger}->info('Backup nicht nötig (letztes < 1h)');
    }

    $self->save_state($state);

    $self->{logger}->info('=' x 60);
    $self->{logger}->info('DB MAINTAINER CYCLE END');
    $self->{logger}->info('=' x 60);
}

package main;

sub main {
    my $maintainer = DatabaseMaintainer->new();

    eval {
        $maintainer->run_cycle();
        1;
    } or do {
        my $error = exception_message($@);
        $maintainer->{logger}->error("CRITICAL ERROR: $error");
        exit 1;
    };
}

main() unless caller;
