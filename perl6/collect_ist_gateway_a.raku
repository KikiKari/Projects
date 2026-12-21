#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "f94d586f5d6d8ffe861150ff70e3d0599d1596af20fccf1b852729a0cee1ac0e", "source_sha256": "47064dbc7b32c01d57d42222f8cc3ac7caf9c8d82b98029dc5fc6ecb0d32f2c9", "target_language": "perl6"}
# collect_ist_gateway_a.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/collect_ist_gateway_a.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

sub command-output(Str:D $command, *@args --> List) {
    my $proc = try { run $command, |@args, :out, :err };
    return ('', 127) unless $proc;

    my $stdout = $proc.out.slurp;
    $proc.err.slurp;
    my $status = $proc.exitcode // 1;
    $stdout = $stdout.subst(/\n+$/, '');
    return ($stdout, $status);
}

sub command-text(Str:D $command, *@args --> Str) {
    my ($output, $status) = command-output($command, |@args);
    return $output;
}

sub command-raw(Str:D $command, *@args --> Str) {
    my $proc = try { run $command, |@args, :out, :err };
    return '' unless $proc;

    my $stdout = $proc.out.slurp;
    $proc.err.slurp;
    $stdout;
}

my $home = %*ENV<HOME> // '';
my $base-dir = "$home/.openclaw";
my $out-dir = "$base-dir/workspace/vscode";

my $now-utc = command-text('date', '-u', '+%Y-%m-%dT%H:%M:%SZ');
my $now-local = command-text('date', '+%Y-%m-%d %H:%M:%S %Z');
my $timestamp = command-text('date', '+%Y%m%d-%H%M%S');

$out-dir.IO.mkdir(:parents);

my $ist-file = "$out-dir/IST-ZUSTAND_GATEWAY-A_NODE1.md";
my $inv-file = "$out-dir/ARTEFAKT-INVENTAR_GATEWAY-A_NODE1.md";
my $cfg-file = "$out-dir/OPENCLAW-CONFIG-SNAPSHOT_GATEWAY-A_NODE1.md";
my $env-file = "$out-dir/ENV-STATUS_GATEWAY-A_NODE1.md";
my $run-file = "$out-dir/RUN-$timestamp.md";

my $openclaw-json = "$base-dir/openclaw.json";
my $env-dot = "$base-dir/.env";
my $env-systemd = "$base-dir/gateway.systemd.env";
my $vscode-dir = "$base-dir/.vscode";

my ($hostname-fqdn, $hostname-fqdn-status) = command-output('hostname', '-f');
$hostname-fqdn = command-text('hostname') if $hostname-fqdn-status != 0;
my $hostname-short = command-text('hostname');
my $arch = command-text('uname', '-m');
my $kernel = command-text('uname', '-r');

my $os-pretty = '';
if '/etc/os-release'.IO.f {
    for '/etc/os-release'.IO.lines -> $line {
        if $line.starts-with('PRETTY_NAME=') {
            $os-pretty = $line.substr('PRETTY_NAME='.chars).subst('"', '', :g);
            last;
        }
    }
}

my $ipv4-all = command-text('hostname', '-I').words.join(' ');
my $public-ip = command-text('curl', '-4', '-s', '--max-time', '4', 'ifconfig.me');
my $tailscale-ip = command-text('tailscale', 'ip', '-4').lines.head // '';
my $openclaw-version = command-text('openclaw', '--version');
my $node-version = command-text('node', '-v');

$public-ip = '(nicht ermittelt)' unless $public-ip.chars;
$tailscale-ip = '(nicht ermittelt)' unless $tailscale-ip.chars;
$openclaw-version = '(nicht ermittelt)' unless $openclaw-version.chars;
$node-version = '(nicht ermittelt)' unless $node-version.chars;

my $openclaw-status = $openclaw-json.IO.f ?? 'vorhanden' !! 'fehlt';
my $env-dot-status = $env-dot.IO.f ?? 'vorhanden' !! 'fehlt';
my $env-systemd-status = $env-systemd.IO.f ?? 'vorhanden' !! 'fehlt';
my $plugin-installs = "$base-dir/plugins/installs.json";
my $plugin-installs-status = $plugin-installs.IO.f ?? 'vorhanden' !! 'fehlt';
my $plugin-skills = "$base-dir/plugin-skills";
my $plugin-skills-status = $plugin-skills.IO.d ?? 'vorhanden' !! 'fehlt';

my $ist-content = qq:to/IST/;
# IST-Zustand: Gateway A / Node 1

Stand (lokal): $now-local  
Stand (UTC): $now-utc

## 1) Identitaet & System

- Gateway: **A**
- Node: **1**
- Hostname (short): \`$hostname-short\`
- Hostname (FQDN): \`$hostname-fqdn\`
- Architektur: \`$arch\`
- Kernel: \`$kernel\`
- OS: \`$os-pretty\`
- IPv4 (lokal): \`$ipv4-all\`
- Public IPv4: \`$public-ip\`
- Tailscale IPv4: \`$tailscale-ip\`
- OpenClaw Version: \`$openclaw-version\`
- Node.js Version: \`$node-version\`

## 2) Arbeitsverzeichnisse

- Basis: \`$base-dir\`
- Funktionell VSCode: \`$vscode-dir\`
- Workspace Doku: \`$out-dir\`

## 3) Kernartefakte (Existenz)

- \`$openclaw-json\`: $openclaw-status
- \`$env-dot\`: $env-dot-status
- \`$env-systemd\`: $env-systemd-status
- \`$plugin-installs\`: $plugin-installs-status
- \`$plugin-skills\`: $plugin-skills-status
IST
$ist-file.IO.spurt($ist-content);

my $top-level = command-text('ls', '-1', $base-dir);
my $vscode-listing = $vscode-dir.IO.d
    ?? command-text('ls', '-la', $vscode-dir)
    !! '(nicht vorhanden)';
my $skills-listing = "$base-dir/plugin-skills".IO.d
    ?? command-text('ls', '-1', "$base-dir/plugin-skills")
    !! '(nicht vorhanden)';

my @backup-files;
if $base-dir.IO.d {
    @backup-files = $base-dir.IO.dir
        .grep({ .basename.starts-with('openclaw.json.bak') })
        .map({ .Str })
        .sort;
}
my $backup-listing = @backup-files.elems
    ?? command-text('ls', '-1', |@backup-files)
    !! '(keine gefunden)';

my $inv-content = qq:to/INV/;
# Artefakt-Inventar: Gateway A / Node 1

Stand: $now-local

## Top-Level in ~/.openclaw

```text
$top-level
```

## ~/.openclaw/.vscode

```text
$vscode-listing
```

## plugin-skills/

```text
$skills-listing
```

## openclaw.json Backups

```text
$backup-listing
```
INV
$inv-file.IO.spurt($inv-content);

my $grep-pattern = '"gateway"|"session"|"dmScope"|"auth"|"secrets"|"tools"|"plugins"|"profile"|"alsoAllow"|"denyCommands"';
my $grep-output = $openclaw-json.IO.f
    ?? command-text('grep', '-nE', $grep-pattern, $openclaw-json)
    !! 'openclaw.json fehlt';
my $config-excerpt = $openclaw-json.IO.f
    ?? command-text('sed', '-n', '580,780p', $openclaw-json)
    !! '{ "error": "openclaw.json fehlt" }';

my $cfg-content = qq:to/CFG/;
# OpenClaw Config Snapshot: Gateway A / Node 1

Stand: $now-local

## Schluesselpositionen (grep)

```text
$grep-output
```

## Ausschnitt gateway/session/auth

```json
$config-excerpt
```
CFG
$cfg-file.IO.spurt($cfg-content);

my $env-files-listing = command-text('ls', '-la', $env-dot, $env-systemd);
my $env-dot-content = $env-dot.IO.f ?? $env-dot.IO.slurp !! '# .env fehlt';
my $env-systemd-content = $env-systemd.IO.f
    ?? $env-systemd.IO.slurp
    !! '# gateway.systemd.env fehlt';

my $env-content = qq:to/ENV/;
# ENV-Status: Gateway A / Node 1

Stand: $now-local

## Dateien

```text
$env-files-listing
```

## .env (vollstaendig)

```dotenv
$env-dot-content
```

## gateway.systemd.env (vollstaendig)

```dotenv
$env-systemd-content
```
ENV
$env-file.IO.spurt($env-content);

my $script-path = command-text('realpath', $*PROGRAM.Str);
my $run-content = qq:to/RUN/;
# Laufprotokoll Gateway A / Node 1

- Zeit (lokal): $now-local
- Zeit (UTC): $now-utc
- Script: $script-path

## Erzeugte Dateien

- {$ist-file.IO.basename}
- {$inv-file.IO.basename}
- {$cfg-file.IO.basename}
- {$env-file.IO.basename}
RUN
$run-file.IO.spurt($run-content);

say 'OK: IST-Zustand erfasst.';
my $output-files = command-text('ls', '-1', $out-dir);
for $output-files.lines -> $line {
    say "- $line";
}
