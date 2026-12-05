#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "45721ad2cbbe8e2b573ce1d25894e082039259443a2440b6d374c34a878c3f48", "source_sha256": "da890cc26fb848b78b6a85373d6cfa4e08f6e7c2002921e1c0247960b8b361d7", "target_language": "perl6"}
# collect_ist_gateway_b.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway2:scripts/collect_ist_gateway_b.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use v6.d;

my $BASE-DIR   = $*HOME ~ '/.openclaw';
my $OUT-DIR    = $BASE-DIR ~ '/workspace/vscode';
my $NOW-UTC    = DateTime.now(timezone => 0).fmt('%Y-%m-%dT%H:%M:%SZ');
my $NOW-LOCAL  = DateTime.now.fmt('%Y-%m-%d %H:%M:%S %Z');
my $TS         = DateTime.now.fmt('%Y%m%d-%H%M%S');

mkdir $OUT-DIR unless $OUT-DIR.IO.e;

my $IST-FILE   = $OUT-DIR ~ '/IST-ZUSTAND_GATEWAY-B_NODE7.md';
my $INV-FILE   = $OUT-DIR ~ '/ARTEFAKT-INVENTAR_GATEWAY-B_NODE7.md';
my $CFG-FILE   = $OUT-DIR ~ '/OPENCLAW-CONFIG-SNAPSHOT_GATEWAY-B_NODE7.md';
my $ENV-FILE   = $OUT-DIR ~ '/ENV-STATUS_GATEWAY-B_NODE7.md';
my $RUN-FILE   = "$OUT-DIR/RUN-$TS.md";

my $OPENCLAW-JSON = $BASE-DIR ~ '/openclaw.json';
my $ENV-DOT       = $BASE-DIR ~ '/.env';
my $ENV-SYSTEMD   = $BASE-DIR ~ '/gateway.systemd.env';
my $VSCODE-DIR    = $BASE-DIR ~ '/.vscode';

my $HOSTNAME-FQDN = try { shell('hostname -f').out.slurp.trim } // shell('hostname').out.slurp.trim;
my $HOSTNAME-SHORT = shell('hostname').out.slurp.trim;
my $ARCH           = shell('uname -m').out.slurp.trim;
my $KERNEL         = shell('uname -r').out.slurp.trim;
my $OS-PRETTY      = try {
    my $line = $*SPEC.catdir('/etc', 'os-release').IO.slurp.lines.first(*.starts-with('PRETTY_NAME=')) // '';
    $line.subst(/^PRETTY_NAME\=/, '').subst(/\"/, '');
} // '';
my $IPV4-ALL       = try { shell('hostname -I').out.slurp.trim } // '';
my $PUBLIC-IP      = try {
    shell('curl -4 -s --max-time 4 ifconfig.me').out.slurp.trim
} // '';
my $TAILSCALE-IP   = try {
    shell('tailscale ip -4').out.slurp.lines[0].trim
} // '';
my $OPENCLAW-VER   = try { shell('openclaw --version').out.slurp.trim } // '';
my $NODE-VER       = try { shell('node -v').out.slurp.trim } // '';

$PUBLIC-IP      = "(nicht ermittelt)" if $PUBLIC-IP eq '';
$TAILSCALE-IP   = "(nicht ermittelt)" if $TAILSCALE-IP eq '';
$OPENCLAW-VER   = "(nicht ermittelt)" if $OPENCLAW-VER eq '';
$NODE-VER       = "(nicht ermittelt)" if $NODE-VER eq '';

my $IST-CONTENT = q:to/EOF/;
# IST-Zustand: Gateway B / Node 7

Stand (lokal): $NOW-LOCAL  
Stand (UTC): $NOW-UTC

## 1) Identität & System

- Gateway: **B**
- Node: **7**
- Hostname (short): `$HOSTNAME-SHORT`
- Hostname (FQDN): `$HOSTNAME-FQDN`
- Architektur: `$ARCH`
- Kernel: `$KERNEL`
- OS: `$OS-PRETTY`
- IPv4 (lokal): `$IPV4-ALL`
- Public IPv4: `$PUBLIC-IP`
- Tailscale IPv4: `$TAILSCALE-IP`
- OpenClaw Version: `$OPENCLAW-VER`
- Node.js Version: `$NODE-VER`

## 2) Arbeitsverzeichnisse

- Basis: `$BASE-DIR`
- Funktionell VSCode: `$VSCODE-DIR`
- Workspace Doku: `$OUT-DIR`

## 3) Kernartefakte (Existenz)

- `$OPENCLAW-JSON`: { $OPENCLAW-JSON.IO.f ?? 'vorhanden' !! 'fehlt' }
- `$ENV-DOT`: { $ENV-DOT.IO.f ?? 'vorhanden' !! 'fehlt' }
- `$ENV-SYSTEMD`: { $ENV-SYSTEMD.IO.f ?? 'vorhanden' !! 'fehlt' }
- `$BASE-DIR/plugins/installs.json`: { ($BASE-DIR ~ '/plugins/installs.json').IO.f ?? 'vorhanden' !! 'fehlt' }
- `$BASE-DIR/plugin-skills`: { ($BASE-DIR ~ '/plugin-skills').IO.d ?? 'vorhanden' !! 'fehlt' }

## 4) Hinweis

Diese Datei wird bei jedem Lauf neu geschrieben.
Zusätzlich wird ein Laufprotokoll als `RUN-*.md` erzeugt.
EOF

$IST-FILE.IO.spurt($IST-CONTENT);

my $INV-CONTENT = q:to/EOF/;
# Artefakt-Inventar: Gateway B / Node 7

Stand: $NOW-LOCAL

## Top-Level in ~/.openclaw

```text
{ try { $BASE-DIR.IO.dir.map(*.basename).sort.join("\n") } // '' }
```

## ~/.openclaw/.vscode

```text
{ $VSCODE-DIR.IO.d ?? $VSCODE-DIR.IO.dir.map(*.s).sort.join("\n") !! '(nicht vorhanden)' }
```

## plugin-skills/

```text
{ ($BASE-DIR ~ '/plugin-skills').IO.d ?? ($BASE-DIR ~ '/plugin-skills').IO.dir.map(*.basename).sort.join("\n") !! '(nicht vorhanden)' }
```

## openclaw.json Backups

```text
{ try { ($BASE-DIR ~ '/openclaw.json.bak*').IO.glob.map(*.basename).sort.join("\n") } // '(keine gefunden)' }
```
EOF

$INV-FILE.IO.spurt($INV-CONTENT);

my $CFG-CONTENT = q:to/EOF/;
# OpenClaw Config Snapshot: Gateway B / Node 7

Stand: $NOW-LOCAL

## Schlüsselpositionen (grep)

```text
{ $OPENCLAW-JSON.IO.f 
    ?? try { $OPENCLAW-JSON.IO.slurp.lines.grep(/:i '"gateway"' | '"session"' | '"dmScope"' | '"auth"' | '"secrets"' | '"tools"' | '"plugins"' | '"profile"' | '"alsoAllow"' | '"denyCommands"'/).map({ "$_.key: $_" }).join("\n") } // ''
    !! 'openclaw.json fehlt'
}
```

## Ausschnitt gateway/session/auth (ungefiltert, betriebsnah)

```json
{ $OPENCLAW-JSON.IO.f 
    ?? try { $OPENCLAW-JSON.IO.slurp.lines[579..779].join("\n") } // ''
    !! '{ "error": "openclaw.json fehlt" }'
}
```
EOF

$CFG-FILE.IO.spurt($CFG-CONTENT);

my $ENV-CONTENT = q:to/EOF/;
# ENV-Status: Gateway B / Node 7

Stand: $NOW-LOCAL

## Dateien

```text
{ try { ($ENV-DOT, $ENV-SYSTEMD).map({ "$_.IO.f ?? $_.IO.basename !! '' }).grep(*.chars).join("\n") } // '' }
```

## .env (vollständig, ungefiltert)

```dotenv
{ $ENV-DOT.IO.f ?? $ENV-DOT.IO.slurp !! '# .env fehlt' }
```

## gateway.systemd.env (vollständig, ungefiltert)

```dotenv
{ $ENV-SYSTEMD.IO.f ?? $ENV-SYSTEMD.IO.slurp !! '# gateway.systemd.env fehlt' }
```
EOF

$ENV-FILE.IO.spurt($ENV-CONTENT);

my $RUN-CONTENT = q:to/EOF/;
# Laufprotokoll Gateway B / Node 7

- Zeit (lokal): $NOW-LOCAL
- Zeit (UTC): $NOW-UTC
- Script: { $*PROGRAM-NAME.IO.absolute }

## Erzeugte Dateien

- { $IST-FILE.IO.basename }
- { $INV-FILE.IO.basename }
- { $CFG-FILE.IO.basename }
- { $ENV-FILE.IO.basename }

EOF

$RUN-FILE.IO.spurt($RUN-CONTENT);

say "OK: IST-Zustand erfasst.";
say "Ausgabeordner: $OUT-DIR";
say "Dateien:";
for $OUT-DIR.IO.dir -> $f {
    say "- " ~ $f.basename;
}
