#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "bca8d696261eec9638b6aaf283ff8097ed4edfc2c36e50b4841780960ba55b7d", "source_sha256": "04518825207cd6ef771c2d840daf0a025f3144f4e384f1d13b46e016570f59df", "target_language": "perl6"}
# fix_gateway_node_path.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/fix_gateway_node_path.sh
# auch in: OpenClaw@gateway2:scripts/fix_gateway_node_path.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Backup der originalen Service-Datei
my $service = '/etc/systemd/system/openclaw-gateway.service';
my $dt = DateTime.now;
my $timestamp = sprintf("%04d%02d%02d_%02d%02d%02d", $dt.year, $dt.month, $dt.day, $dt.hour, $dt.minute, $dt.second);
my $backup = "$service.backup-$timestamp";
$service.IO.copy($backup);

# Korrektur des Node.js Pfads in der Service-Datei
# Annahme: Node.js ist unter /usr/bin/node verfügbar (wie von 'which node' gezeigt)
my $content = slurp $service;
$content = $content.subst('/home/openclaw/.nvm/versions/node/v22.22.2/bin/node', '/usr/bin/node', :g);
spurt $service, $content;

# Service neu laden und neu starten
run 'systemctl', 'daemon-reload';
run 'systemctl', 'restart', 'openclaw-gateway';

# Status prüfen
run 'systemctl', 'status', 'openclaw-gateway', '--no-pager';
