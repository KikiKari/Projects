#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "2e3fcca81a5377f237a396cf8ba94aed63348af253114b6ec97507dc43c759a2", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "perl5"}
# spawn_agent.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Getopt::Long;
use Pod::Usage;
use JSON;
use File::Spec;
use Cwd qw(realpath);

=head1 NAME

spawn_agent.pl - Sub-Agent Spawner - Einfache CLI fuer sessions_spawn

=head1 SYNOPSIS

spawn_agent.pl [options]

 Options:
   --task, -t          Aufgabenbeschreibung (required)
   --label, -l         Optionaler Label
   --model, -m         KI-Modell
   --thinking          Thinking Level (low|medium|high)
   --timeout           Timeout in Sekunden (default: 900)
   --thread            Thread-Binding aktivieren
   --mode              Run mode (run|session) (default: run)
   --output, -o        Output format (tool|slash|json) (default: tool)
   --help, -h          Hilfe anzeigen

=cut

# WORKSPACE-Pfad festlegen
my $WORKSPACE = "/home/openclaw/.openclaw/workspace";

# Modellkonfiguration laden (simuliert)
# In Python wurde configured_models() verwendet, hier simulieren wir eine Liste
my @MODELS = qw(openrouter/anthropic/claude-haiku-4.5 openrouter/google/gemini-pro openai/gpt-4);

# Pruefen, ob WORKSPACE im Pfad ist und ggf. hinzufuegen
my $found = 0;
for my $path (@INC) {
    if ($path eq $WORKSPACE) {
        $found = 1;
        last;
    }
}
unshift(@INC, $WORKSPACE) unless $found;

# SubAgentSpawner-Klasse simulieren
package SubAgentSpawner;

sub new {
    my $class = shift;
    return bless {}, $class;
}

sub get_spawn_config {
    my ($self, %args) = @_;
    my %config = (
        task => $args{task}
    );

    $config{label} = $args{label} if defined $args{label};
    if (defined $args{model}) {
        # Pruefen, ob Modell verfuegbar ist
        my $valid_model = 0;
        for my $m (@::MODELS) {
            if ($m eq $args{model}) {
                $valid_model = 1;
                last;
            }
        }
        if ($valid_model) {
            $config{model} = $args{model};
        } else {
            warn "Warnung: Modell '$args{model}' nicht verfuegbar.\n";
        }
    }
    $config{thinking} = $args{thinking} if defined $args{thinking};
    $config{runTimeoutSeconds} = $args{timeout} if defined $args{timeout};

    if ($args{thread}) {
        $config{thread} = JSON::true;
        if ($args{mode} eq "run") {
            $config{mode} = "session";  # thread erfordert session mode
        }
    } else {
        $config{mode} = $args{mode};
    }

    return \%config;
}

sub print_spawn_command {
    my ($self, $config) = @_;
    print "\n🛠️  Tool-Aufruf:\n";
    print "=" x 50 . "\n";
    print "sessions_spawn(\n";
    for my $key (sort keys %$config) {
        my $value = $config->{$key};
        if (ref($value) eq 'JSON::XS::Boolean' || ref($value) eq 'JSON::PP::Boolean') {
            print "    $key=" . ($value ? "True" : "False") . "\n";
        } elsif (ref($value)) {
            # Fuer andere Referenzen koennte man eine tiefere Serialisierung implementieren
            print "    $key=$value\n";
        } elsif ($value =~ /^[0-9]+$/) {
            print "    $key=$value\n";
        } else {
            print "    $key=\"$value\"\n";
        }
    }
    print ")\n";
    print "=" x 50 . "\n";
}

sub print_slash_command {
    my ($self, $config) = @_;
    my $task = $config->{task} // "";
    my $label = $config->{label} // "agent";
    my $model = $config->{model} // "";
    my $thinking = $config->{thinking} // "";

    my $cmd = "/subagents spawn $label \"$task\"";
    $cmd .= " --model $model" if $model;
    $cmd .= " --thinking $thinking" if $thinking;

    print "\n💬 Slash Command:\n";
    print "=" x 50 . "\n";
    print "$cmd\n";
    print "=" x 50 . "\n";
}

# Hauptprogramm
package main;

my $task;
my $label;
my $model;
my $thinking;
my $timeout = 900;
my $thread = 0;
my $mode = "run";
my $output = "tool";
my $help = 0;

GetOptions(
    "task|t=s"      => \$task,
    "label|l=s"     => \$label,
    "model|m=s"     => \$model,
    "thinking=s"    => \$thinking,
    "timeout=i"     => \$timeout,
    "thread!"       => \$thread,
    "mode=s"        => \$mode,
    "output|o=s"    => \$output,
    "help|h"        => \$help,
) or pod2usage(2);

pod2usage(1) if $help;

unless (defined $task) {
    print STDERR "Fehler: --task ist erforderlich.\n";
    pod2usage(2);
}

# Modellvalidierung
if (defined $model) {
    my $valid = 0;
    for my $m (@MODELS) {
        if ($m eq $model) {
            $valid = 1;
            last;
        }
    }
    unless ($valid) {
        print STDERR "Fehler: Modell '$model' ist nicht gueltig.\n";
        exit 1;
    }
}

# Denken-Level validieren
if (defined $thinking && $thinking !~ /^(low|medium|high)$/) {
    print STDERR "Fehler: Denken-Level muss 'low', 'medium' oder 'high' sein.\n";
    exit 1;
}

# Mode validieren
unless ($mode eq "run" || $mode eq "session") {
    print STDERR "Fehler: Mode muss 'run' oder 'session' sein.\n";
    exit 1;
}

# Output validieren
unless ($output eq "tool" || $output eq "slash" || $output eq "json") {
    print STDERR "Fehler: Output muss 'tool', 'slash' oder 'json' sein.\n";
    exit 1;
}

my $spawner = SubAgentSpawner->new();
my $config = $spawner->get_spawn_config(
    task      => $task,
    label     => $label,
    model     => $model,
    thinking  => $thinking,
    timeout   => $timeout,
    thread    => $thread,
    mode      => $mode
);

print "✅ Sub-Agent Konfiguration:\n";
print to_json($config, {pretty => 1}) . "\n";

if ($output eq "tool") {
    $spawner->print_spawn_command($config);
} elsif ($output eq "slash") {
    $spawner->print_slash_command($config);
} elsif ($output eq "json") {
    print "\n📄 JSON:\n";
    print to_json($config) . "\n";

    # Speichern in Datei
    my $label_safe = $config->{label} // "spawn";
    $label_safe =~ s/[^a-zA-Z0-9_-]/_/g;  # Sanitize filename
    my $output_file = File::Spec->catfile('/tmp', "subagent_${label_safe}.json");
    open(my $fh, '>', $output_file) or die "Kann Datei '$output_file' nicht schreiben: $!";
    print $fh to_json($config, {pretty => 1});
    close($fh);
    print "💾 Gespeichert: $output_file\n";
}
