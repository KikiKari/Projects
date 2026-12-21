#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "2b62cb01cf3fa0b775bdc127316d864cba616b42b7c5c0a34a4639a1cf13904e", "source_sha256": "748c0fc07a58caf07d4983d358cf0e1ce57c4e180b87ae617d598f53c61efcec", "target_language": "perl5"}
# dispatch_job.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/multi-nodes-utils/scripts/dispatch_job.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

use Getopt::Long qw(GetOptions);
use IO::Select;
use IPC::Open3;
use JSON::PP ();
use Symbol qw(gensym);

sub _job_weight_bytes {
    my ($script_path, $target_langs_count) = @_;
    my $size = -s $script_path;
    die "Cannot stat $script_path: $!" unless defined $size;
    return $size * $target_langs_count;
}

# Node-Konfiguration
our %NODES = (
    node1 => { always_available => 1, capacity => 'medium', priority => 3, description => 'Gateway' },
    node2 => { always_available => 0, capacity => 'high', priority => 1, description => 'ARM Server' },
    node3 => { always_available => 0, capacity => 'medium', priority => 4, description => 'AMD Server' },
    node4 => { always_available => 0, capacity => 'low', priority => 5, device => 'Redmi Note 11S' },
    node5 => { always_available => 0, capacity => 'high', priority => 2, device => 'Lenovo' },
    node6 => { always_available => 0, device => 'Lenovo (Docker)' },
);

our %NODE_NAMES = (
    node2 => { map { $_ => 1 } qw(openclaw-node2 arm64-node v2202604104722449961 v2202604104722449961.taild25fea.ts.net 100.82.198.122) },
    node3 => { map { $_ => 1 } qw(openclaw-node3 openclaw-node3.taild25fea.ts.net 100.73.154.125) },
    node4 => { map { $_ => 1 } qw(openclaw-node4 redmi-note-11s redmi-note-11s.taild25fea.ts.net 100.94.134.39) },
    node5 => { map { $_ => 1 } ('openclaw-node5', 'windows node (lenovo-7)') },
    node6 => { map { $_ => 1 } qw(openclaw-node6) },
);

sub fetch_node_status {
    my ($stdout, $stderr, $exit_status);

    my $ok = eval {
        my $err_fh = gensym();
        my $pid = open3(my $in_fh, my $out_fh, $err_fh, 'openclaw', 'nodes', 'status', '--json');
        close $in_fh;

        my $selector = IO::Select->new($out_fh, $err_fh);
        my %which = (fileno($out_fh) => 'stdout', fileno($err_fh) => 'stderr');
        $stdout = '';
        $stderr = '';

        local $SIG{ALRM} = sub { die "command timed out\n" };
        alarm 10;

        while ($selector->count) {
            for my $fh ($selector->can_read) {
                my $buffer = '';
                my $read = sysread($fh, $buffer, 8192);
                die "error reading command output: $!" unless defined $read;
                if ($read == 0) {
                    $selector->remove($fh);
                    close $fh;
                    next;
                }
                if ($which{fileno($fh)} eq 'stdout') {
                    $stdout .= $buffer;
                } else {
                    $stderr .= $buffer;
                }
            }
        }

        waitpid($pid, 0);
        $exit_status = $?;
        alarm 0;
        die "command failed\n" if $exit_status != 0;
        1;
    };

    alarm 0;
    return undef unless $ok;

    my $payload = eval { JSON::PP::decode_json($stdout) };
    return undef if $@ || ref($payload) ne 'HASH' || ref($payload->{nodes}) ne 'ARRAY';

    my %states = map { $_ => 0 } keys %NODE_NAMES;

    for my $item (@{ $payload->{nodes} }) {
        next unless ref($item) eq 'HASH';

        my %names;
        for my $key (qw(displayName nodeId remoteIp)) {
            my $value = exists $item->{$key} && defined $item->{$key} ? "$item->{$key}" : '';
            $names{lc $value} = 1;
        }

        for my $node (keys %NODE_NAMES) {
            my $matched = grep { $names{$_} } keys %{ $NODE_NAMES{$node} };
            if ($matched && JSON::PP::is_bool($item->{connected}) && $item->{connected}) {
                $states{$node} = 1;
            }
        }
    }

    $states{node1} = 1;    # erfolgreiche Gateway-Statusabfrage
    return \%states;
}

sub _uuid_v4 {
    my $bytes;
    if (open my $random, '<:raw', '/dev/urandom') {
        my $read = read($random, $bytes, 16);
        close $random;
        $bytes = undef unless defined $read && $read == 16;
    }

    if (!defined $bytes) {
        $bytes = join '', map { chr int rand 256 } 1 .. 16;
    }

    my @bytes = unpack 'C*', $bytes;
    $bytes[6] = ($bytes[6] & 0x0f) | 0x40;
    $bytes[8] = ($bytes[8] & 0x3f) | 0x80;
    my $hex = unpack 'H*', pack 'C*', @bytes;
    return join '-', substr($hex, 0, 8), substr($hex, 8, 4),
        substr($hex, 12, 4), substr($hex, 16, 4), substr($hex, 20, 12);
}

package JobDispatcher;

sub new {
    my ($class) = @_;
    return bless {}, $class;
}

sub get_job_weight {
    my ($self, $script_path, $target_langs_count) = @_;
    $target_langs_count = 1 unless defined $target_langs_count;

    return 'medium' unless -e $script_path;

    my $total_work = main::_job_weight_bytes($script_path, $target_langs_count);
    return 'heavy'  if $total_work > 50000;    # > 50KB
    return 'medium' if $total_work > 10000;    # > 10KB
    return 'light';
}

sub select_node {
    my ($self, $job_weight) = @_;

    my $preferred;
    if ($job_weight eq 'heavy') {
        $preferred = [qw(node1 node2 node5 node6)];
    } elsif ($job_weight eq 'medium') {
        $preferred = [qw(node1 node2 node3 node6)];
    } elsif ($job_weight eq 'light') {
        $preferred = [qw(node2 node1 node3 node4)];
    } else {
        die "Unknown job weight: $job_weight";
    }

    my $states = main::fetch_node_status();
    for my $node_id (@$preferred) {
        return $node_id if $states && $states->{$node_id};
    }
    return undef;    # kein verifiziert erreichbarer Node
}

sub check_node_available {
    my ($self, $node_id) = @_;
    my $states = main::fetch_node_status();
    return !!($states && $states->{$node_id});
}

sub execute_translation {
    my ($self, $job, $transport) = @_;
    return main::execute_translation($job, $transport);
}

sub _check_mobile_online {
    my ($self) = @_;
    return $self->check_node_available('node4');
}

sub dispatch {
    my ($self, $job_script, $target_langs, $source_text, $source_language) = @_;
    $target_langs = ['perl5'] unless defined $target_langs;

    my $weight = $self->get_job_weight($job_script, scalar @$target_langs);
    my $selected_node = $self->select_node($weight);
    my @translation_jobs;

    for my $language (@$target_langs) {
        my $job = {
            job_id         => main::_uuid_v4(),
            source         => "$job_script",
            target_language => $language,
            selected_node  => $selected_node,
        };
        $job->{source_text} = $source_text if defined $source_text;
        $job->{source_language} = $source_language if defined $source_language;
        push @translation_jobs, $job;
    }

    return {
        job              => "$job_script",
        weight           => $weight,
        selected_node    => $selected_node,
        target_langs     => $target_langs,
        translation_jobs => \@translation_jobs,
        status           => $selected_node ? 'selected' : 'unavailable',
    };
}

package main;

sub execute_translation {
    my ($job, $transport) = @_;

    die "no verified node or authorized translation transport"
        unless $job->{selected_node} && defined $transport;

    my $response = $transport->($job);
    die "invalid transport response" unless ref($response) eq 'HASH';

    for my $key (qw(job_id selected_node target_language)) {
        my $response_value = $response->{$key};
        my $job_value = $job->{$key};
        die "transport response does not match job"
            unless defined $response_value && defined $job_value
                && $response_value eq $job_value;
    }

    my $code = $response->{code};
    die "translation did not complete with code"
        unless defined $response->{status}
            && $response->{status} eq 'ok'
            && defined $code
            && !ref($code)
            && $code =~ /\S/;

    return $code;
}

sub dispatch_abstraction_job {
    my ($job_script, $target_langs) = @_;
    my $dispatcher = JobDispatcher->new();
    return $dispatcher->dispatch($job_script, $target_langs);
}

sub main {
    my @argv = @_;
    my %opts = (langs => 'perl5');

    Getopt::Long::Configure('no_auto_abbrev', 'no_ignore_case');
    my $parsed = GetOptions(
        \%opts,
        'job|j=s',
        'langs|l=s',
        'weight|w=s',
        'execute|x',
    );
    return 2 unless $parsed && defined $opts{job};

    if (defined $opts{weight}
        && $opts{weight} !~ /\A(?:light|medium|heavy)\z/) {
        return 2;
    }

    my $job_path = $opts{job};
    unless (-e $job_path) {
        print "❌ Job not found: $job_path\n";
        return 1;
    }

    my $dispatcher = JobDispatcher->new();
    my @target_langs = split /,/, $opts{langs}, -1;

    # Gewicht bestimmen
    my $weight = defined $opts{weight}
        ? $opts{weight}
        : $dispatcher->get_job_weight($job_path, scalar @target_langs);

    # Node auswählen
    my $selected_node = $dispatcher->select_node($weight);

    # Ausgabe
    my $size = -s $job_path;
    print "📦 Job Dispatch Information\n";
    print "=" x 50, "\n";
    print "Job: $job_path\n";
    print "Size: $size bytes\n";
    print "Target langs: ", join(', ', @target_langs), "\n";
    print "Job weight: $weight\n";
    print "Selected node: ", (defined $selected_node ? $selected_node : 'None'), "\n";
    print "=" x 50, "\n";

    if ($opts{execute}) {
        print STDERR "\nTranslation dispatch on ",
            (defined $selected_node ? $selected_node : 'None'),
            " is not implemented.\n";
        return 1;
    }

    my $program = $0;
    print "\n💡 To execute: $program --job $job_path --execute\n";
    return 0;
}

unless (caller) {
    binmode STDOUT, ':encoding(UTF-8)';
    binmode STDERR, ':encoding(UTF-8)';
    exit main(@ARGV);
}

1;
