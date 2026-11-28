#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "6ddc409e5be63f2cf90ce5cfb63ae37b702b8d5042bb3f30c0b6a9ef7052cf2a", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "ruby"}
# sandbox-setup.sh — portiert nach ruby
# Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
#   - Node-Dependencies (Frontend, npm)
#   - Python-Dependencies (Backend inkl. pytest)
#   - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
#     Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
# Idempotent: bereits Vorhandenes wird uebersprungen; der Container-Cache der
# Umgebung macht die apt-Installation zum Einmal-Aufwand.

require 'fileutils'
require 'open3'

SKIP_HEAVY = ARGV.include?("--skip-heavy")

Dir.chdir(File.dirname(__FILE__) + "/..")

def log(msg)
  puts "[sandbox-setup] #{msg}"
end

def run_command(cmd)
  stdout, stderr, status = Open3.capture3(cmd)
  [stdout.strip, stderr.strip, status]
end

def command_exists?(cmd)
  system("command -v #{cmd} > /dev/null 2>&1")
end

log "Node-Dependencies (npm install) …"
system("npm install --no-audit --no-fund") or begin
  log "FEHLER: npm install fehlgeschlagen"
  exit 1
end

log "Python-Dependencies (backend/requirements-dev.txt) …"
system("pip3 install --quiet -r backend/requirements-dev.txt") or begin
  log "FEHLER: pip install fehlgeschlagen"
  exit 1
end

def apt_install(pkg, bin_name)
  if command_exists?(bin_name)
    version_output, _, _ = run_command("#{bin_name} --version")
    version_line = version_output.lines.first&.strip || ""
    log "#{pkg} bereits vorhanden (#{version_line})"
    return
  end
  
  log "Installiere #{pkg} …"
  
  unless ENV['APT_UPDATED'] == '1'
    ENV['DEBIAN_FRONTEND'] = 'noninteractive'
    system("apt-get update -qq") and ENV['APT_UPDATED'] = '1'
  end
  
  ENV['DEBIAN_FRONTEND'] = 'noninteractive'
  result = system("apt-get install -y -qq #{pkg} > /dev/null 2>&1")
  unless result
    log "WARNUNG: #{pkg} konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt"
  end
end

apt_install('ffmpeg', 'ffmpeg')
apt_install('imagemagick', 'convert')

unless SKIP_HEAVY
  apt_install('gimp', 'gimp')
  apt_install('blender', 'blender')
end

# Visual QA: echtes Google Chrome (H.264/AAC-Codecs → Videos sichtbar; der
# Playwright-Bundle-Chromium hat keine proprietären Codecs), Xvfb (headed-Läufe
# für echte Web-Logins) und NSS-Tools, um die Proxy-CA in Chromes Trust-Store zu
# importieren. Ohne all das: Videos schwarz bzw. TLS-Fehler beim externen Surfen.
apt_install('xvfb', 'Xvfb')
apt_install('x11-utils', 'xdpyinfo')
apt_install('libnss3-tools', 'certutil')

unless command_exists?('google-chrome-stable')
  log "Installiere Google Chrome Stable …"
  tmp_deb = `mktemp --suffix=.deb`.strip
  if system("curl -fsSL -o \"#{tmp_deb}\" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb")
    ENV['DEBIAN_FRONTEND'] = 'noninteractive'
    result = system("apt-get install -y -qq \"#{tmp_deb}\" > /dev/null 2>&1")
    if result
      chrome_version, _, _ = run_command("google-chrome-stable --version 2>/dev/null")
      log "Chrome installiert: #{chrome_version}"
    else
      log "WARNUNG: Chrome-Installation fehlgeschlagen"
    end
  else
    log "WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)"
  end
  FileUtils.rm_f(tmp_deb)
end

# Proxy-CA in Chromes NSS-DB, damit externes HTTPS ohne Zertifikatsfehler läuft.
if command_exists?('certutil') && File.exist?('/root/.ccr/ca-bundle.crt')
  FileUtils.mkdir_p("#{ENV['HOME']}/.pki/nssdb")
  system("certutil -d sql:\"#{ENV['HOME']}/.pki/nssdb\" -N --empty-password 2>/dev/null")
  
  cert_list, _, _ = Open3.capture3("certutil -d sql:\"#{ENV['HOME']}/.pki/nssdb\" -L 2>/dev/null")
  unless cert_list.include?('ccr-proxy-ca')
    result = system("certutil -d sql:\"#{ENV['HOME']}/.pki/nssdb\" -A -t \"C,,\" -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>/dev/null")
    if result
      log "Proxy-CA in Chrome-NSS-Store importiert"
    end
  end
end

# Playwright-Node-Module ins Projekt verlinken (visual-qa.mjs / browser-session.mjs).
if Dir.exist?('node_modules') && !File.exist?('node_modules/playwright')
  if command_exists?('npm')
    result = system("npm install --no-audit --no-fund --no-save playwright > /dev/null 2>&1")
    if result
      log "Playwright (Node) installiert"
    else
      log "WARNUNG: Playwright-npm-Install fehlgeschlagen"
    end
  end
end

# Git-Push-Weg: Der Session-Git-Proxy (origin) ist read-only. Pushes laufen
# direkt zu github.com mit dem Nutzer-PAT (GH_ACCESS_TOKEN aus Umgebungs-Env
# oder .env, geliefert vom Credential-Helper — kein Secret in der Git-Config).
begin
  if system("git rev-parse --is-inside-work-tree > /dev/null 2>&1")
    current_dir = Dir.pwd
    system("git config credential.\"https://x-access-token@github.com\".helper \"!#{current_dir}/.claude/git-credential-pat.sh\"")
    system("git remote set-url --push origin \"https://x-access-token@github.com/KikiKari/Onboarding.git\"")
    log "Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)"
  end
rescue
end

# Docker-Daemon fuer Dev-Compose-Verifikation in der Sandbox.
# Docker-Hub-Blobs (cloudfront.docker.com) sind von der Netz-Policy blockiert —
# mirror.gcr.io liefert die Library-Images. Container brauchen zusaetzlich die
# Proxy-CA (siehe docker-compose.sandbox.yml).
if command_exists?('dockerd') && !system("docker info > /dev/null 2>&1")
  log "Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …"
  FileUtils.mkdir_p("/etc/docker")
  
  unless File.exist?("/etc/docker/daemon.json")
    File.write("/etc/docker/daemon.json", '{"registry-mirrors":["https://mirror.gcr.io"]}')
  end
  
  # Start docker daemon in background
  fork do
    exec("dockerd > /tmp/dockerd.log 2>&1")
  end
  
  # Wait for docker to start
  15.times do
    if system("docker info > /dev/null 2>&1")
      break
    end
    sleep 1
  end
  
  if system("docker info > /dev/null 2>&1")
    log "Docker-Daemon laeuft"
  else
    log "WARNUNG: Docker-Daemon nicht gestartet"
  end
end

log "Fertig. Versionen:"
node_version, _, _ = run_command("node --version")
puts "[sandbox-setup]   node #{node_version}"

python_version, _, _ = run_command("python3 --version")
puts "[sandbox-setup]   #{python_version}"

if command_exists?('ffmpeg')
  ffmpeg_version, _, _ = run_command("ffmpeg -version")
  puts "[sandbox-setup]   #{ffmpeg_version.lines.first&.strip}"
end

if command_exists?('convert')
  convert_version, _, _ = run_command("convert -version")
  puts "[sandbox-setup]   #{convert_version.lines.first&.strip}"
end

if command_exists?('gimp')
  gimp_version, _, _ = run_command("gimp --version")
  puts "[sandbox-setup]   #{gimp_version.lines.first&.strip}"
end

if command_exists?('blender')
  blender_version, _, _ = run_command("blender --version")
  puts "[sandbox-setup]   #{blender_version.lines.first&.strip}"
end

exit 0
