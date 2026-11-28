#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "3b7b36cd8a5503f7476ee9394adb51f1ea45878f699d1e340348019a7654f075", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "ruby"}
# sync-local.ps1 — portiert nach ruby
# Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require 'open3'
require 'fileutils'

# SYNOPSIS
#   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.
#
# DESCRIPTION
#   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
#   der Diff, was nötig ist:
#     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
#     - package.json / package-lock.json  -> Frontend-Container neu starten
#                                            (Entrypoint installiert Dependencies nur
#                                            bei geändertem Lockfile-Hash nach)
#     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
#     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
#   Es wird nie „blind" der ganze Branch neu gebaut.
#
# EXAMPLE
#   ruby scripts/sync-local.rb                # Dauerbetrieb, 20-s-Intervall
#   ruby scripts/sync-local.rb --once         # genau ein Sync-Durchlauf
#   ruby scripts/sync-local.rb --branch main  # anderen Branch verfolgen

def parse_args
  branch = "claude/onboarding-persistent-sandbox-vjfmcx"
  interval_seconds = 20
  compose_file = "docker-compose.dev.yml"
  once = false

  i = 0
  while i < ARGV.length
    case ARGV[i]
    when '--branch'
      branch = ARGV[i + 1]
      i += 2
    when '--interval'
      interval_seconds = ARGV[i + 1].to_i
      i += 2
    when '--compose-file'
      compose_file = ARGV[i + 1]
      i += 2
    when '--once'
      once = true
      i += 1
    else
      i += 1
    end
  end

  {
    branch: branch,
    interval_seconds: interval_seconds,
    compose_file: compose_file,
    once: once
  }
end

def log(msg)
  puts "[#{Time.now.strftime('%H:%M:%S')}] #{msg}"
end

def invoke_compose(compose_args, compose_file)
  cmd = ["docker", "compose", "-f", compose_file] + compose_args
  stdout, stderr, status = Open3.capture3(*cmd)
  unless status.success?
    log "WARNUNG: docker compose #{compose_args.join(' ')} fehlgeschlagen (Exit #{status.exitstatus})"
  end
rescue => e
  log "Fehler beim Ausführen von docker compose: #{e.message}"
end

def run_git(cmd)
  stdout, stderr, status = Open3.capture3(*cmd)
  raise "Git command failed: #{stderr}" unless status.success?
  stdout.strip
end

def main
  args = parse_args
  repo_root = File.expand_path(File.join(File.dirname(__FILE__), '..'))
  Dir.chdir(repo_root)

  # Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
  current = run_git(['git', 'rev-parse', '--abbrev-ref', 'HEAD'])
  if current != args[:branch]
    log "Wechsle von '#{current}' auf '#{args[:branch]}' …"
    run_git(['git', 'fetch', 'origin', args[:branch]])
    begin
      run_git(['git', 'switch', args[:branch]])
    rescue
      run_git(['git', 'switch', '-c', args[:branch], '--track', "origin/#{args[:branch]}"])
    end
  end

  log "Sync aktiv: origin/#{args[:branch]} -> #{repo_root} (Intervall #{args[:interval_seconds]}s, Compose: #{args[:compose_file]})"

  loop do
    begin
      run_git(['git', 'fetch', 'origin', args[:branch], '--quiet'])

      local = run_git(['git', 'rev-parse', 'HEAD'])
      remote = run_git(['git', 'rev-parse', "origin/#{args[:branch]}"])

      if local != remote
        # Prüfen ob lokaler Commit Vorfahre des Remote ist
        _, _, status = Open3.capture3('git', 'merge-base', '--is-ancestor', local, remote)
        unless status.success?
          log "ACHTUNG: Lokaler Stand ist von origin/#{args[:branch]} abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen."
        else
          changed_output, = run_git(['git', 'diff', '--name-only', "#{local}..#{remote}"])
          changed = changed_output.empty? ? [] : changed_output.split("\n")

          run_git(['git', 'merge', '--ff-only', remote, '--quiet'])
          log "Aktualisiert #{local[0,7]} -> #{remote[0,7]} (#{changed.size} Datei(en))"

          frontend_deps = changed.select { |f| ['package.json', 'package-lock.json'].include?(f) }
          backend_image = changed.select { |f| f.start_with?('backend/') && (f.end_with?('Dockerfile') || f.match?(/^backend\/requirements.*\.txt$/)) }
          compose_changed = changed.include?(args[:compose_file])

          if compose_changed
            log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
            invoke_compose(['up', '-d'], args[:compose_file])
          end

          if backend_image.any?
            log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
            invoke_compose(['up', '-d', '--build', 'backend'], args[:compose_file])
          end

          if frontend_deps.any?
            log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
            invoke_compose(['restart', 'frontend'], args[:compose_file])
          end

          if !(compose_changed || backend_image.any? || frontend_deps.any?)
            log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
          end
        end
      end
    rescue => e
      log "Fehler beim Sync: #{e.message} — nächster Versuch in #{args[:interval_seconds]}s"
    end

    break if args[:once]
    sleep(args[:interval_seconds])
  end
end

main if __FILE__ == $0
