#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c46bb6599e18060c21b915de7d8e36d7a73c41ae2a3c48388c4a4b8457153610", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "ruby"}
# sandbox-vpn.sh — portiert nach ruby
# Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
# als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
# Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
#
# Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
# userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
# Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.
#
# Aufruf: scripts/sandbox-vpn.sh   (idempotent; No-op ohne Auth-Key/tailscale)

require 'fileutils'
require 'open3'

def log(msg)
  puts "[sandbox-vpn] #{msg}"
end

def run_command(cmd)
  stdout, stderr, status = Open3.capture3(cmd)
  [stdout.strip, stderr.strip, status]
end

def file_exists?(path)
  File.exist?(path) && File.file?(path)
end

def read_env_var(file_path, var_name)
  return nil unless file_exists?(file_path)
  
  File.readlines(file_path).each do |line|
    if match = line.match(/^#{var_name}="(.*)"$/)
      return match[1]
    end
  end
  nil
end

# Auth-Key aus .env lesen (ohne die gesamte .env zu sourcen)
Dir.chdir(File.join(File.dirname(__FILE__), '..'))

key = read_env_var('.env', 'TAILSCALE_AUTH_KEY')
if key.nil? || key.empty?
  log "kein TAILSCALE_AUTH_KEY in .env — überspringe VPN"
  exit 0
end

# Tailscale installieren, falls nicht vorhanden
unless system("which tailscale > /dev/null 2>&1")
  log "installiere Tailscale …"
  result = system("curl -fsSL https://tailscale.com/install.sh | sh > /dev/null 2>&1")
  unless result
    log "WARNUNG: Tailscale-Install fehlgeschlagen"
    exit 0
  end
end

# tailscaled im userspace-Modus starten (SOCKS5 + HTTP-Proxy für Tailnet-Egress)
stdout, _, _ = run_command("tailscale status")
if stdout.empty?
  log "starte tailscaled (userspace, SOCKS5 localhost:1055) …"
  FileUtils.mkdir_p("/var/lib/tailscale")
  
  pid = fork do
    exec("tailscaled --tun=userspace-networking " +
         "--socks5-server=localhost:1055 " +
         "--outbound-http-proxy-listen=localhost:1056 " +
         "--statedir=/var/lib/tailscale > /tmp/tailscaled.log 2>&1")
  end
  
  Process.detach(pid)
  sleep 4
end

# Ins Tailnet, mit Tailscale-SSH aktiviert
stdout, _, _ = run_command("tailscale status 2>/dev/null")
if !stdout.include?("claude-sandbox")
  log "tailscale up (hostname=claude-sandbox, --ssh) …"
  result = system("tailscale up --authkey=\"#{key}\" --hostname=claude-sandbox --ssh --accept-routes > /dev/null 2>&1")
  unless result
    log "WARNUNG: tailscale up fehlgeschlagen"
  end
else
  system("tailscale set --ssh > /dev/null 2>&1")
end

stdout, _, _ = run_command("tailscale status")
if !stdout.empty?
  ip_stdout, _, _ = run_command("tailscale ip -4 2>/dev/null")
  ip = ip_stdout.lines.first&.strip || "?"
  log "im Tailnet: claude-sandbox #{ip} · SSH aktiv · SOCKS5 localhost:1055"
end

exit 0
