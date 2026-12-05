#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "55a4352733ffa8153cb4d140fea24ea1f008756877e5c6e23abf5935d08a07c3", "source_sha256": "1b01ca0f5943b16d3905faf557953600ee54f15ecf1dc18c1461585eba94d376", "target_language": "perl6"}
# abstractions-manager-cron.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/abstractions-manager-cron.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# set -eo pipefail: Raku bricht bei Fehlern ab

%*ENV<PATH> = '/home/openclaw/.local/bin:/usr/local/bin:/usr/bin:/bin';

# set -a: alle Zuweisungen werden exportiert
my $env-file = '/home/openclaw/.openclaw/.env';
die "cannot source $env-file" unless $env-file.IO.e;

for $env-file.IO.lines -> $raw {
    my $line = $raw.trim;
    next if $line eq '' || $line.starts-with('#');
    $line ~~ s/^ 'export' \s+ //;
    my ($key, $val) = $line.split('=', 2);
    next unless $key.defined && $val.defined;
    $key = $key.trim;
    $val = $val.trim;
    if $val.chars >= 2 {
        my $first = $val.substr(0, 1);
        my $last  = $val.substr($val.chars - 1, 1);
        if ($first eq '"' && $last eq '"') || ($first eq "'" && $last eq "'") {
            $val = $val.substr(1, $val.chars - 2);
        }
    }
    %*ENV{$key} = $val;
}

die 'OPENROUTER_API_KEY fehlt'
    unless %*ENV<OPENROUTER_API_KEY>:exists && %*ENV<OPENROUTER_API_KEY> ne '';

my $gh = %*ENV<GITHUB_TOKEN> // '';
$gh = %*ENV<GH_TOKEN> // '' if $gh eq '';
$gh = %*ENV<GH_ACCESS_TOKEN> // '' if $gh eq '';
%*ENV<GITHUB_TOKEN> = $gh;

my $lock   = '/home/openclaw/.openclaw/locks/abstractions-manager.lock';
my $script = '/home/openclaw/.openclaw/workspace/skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py';

my $proc = run '/usr/bin/flock', '--nonblock', $lock,
    '/usr/bin/python3', $script, |@*ARGS;

exit $proc.exitcode;
