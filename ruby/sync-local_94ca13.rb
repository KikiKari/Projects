#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "26b65391f1d47a21a83b4c599eec88a6a2775b5228e47b00417b2e5e0f46c2e4", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "ruby"}
# sync-local.sh — portiert nach ruby
# Quelle: shell, Onboarding@main:scripts/sync-local.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Ruby-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
# Nutzung: scripts/sync-local.rb [--branch <name>] [--interval <s>] [--once]

require 'optparse'
require 'open3'
require 'pathname'
require 'time'

class SyncLocal
  def initialize
    @branch = "claude/onboarding-persistent-sandbox-vjfmcx"
    @interval = 20
    @compose_file = "docker-compose.dev.yml"
    @once = false
    
    parse_options
    @start_dir = Pathname.new(__FILE__).dirname.parent.expand_path
  end
  
  def parse_options
    OptionParser.new do |opts|
      opts.banner = "Usage: #{$0} [options]"
      
      opts.on("--branch NAME", "Git branch name") do |name|
        @branch = name
      end
      
      opts.on("--interval SECONDS", Integer, "Sync interval in seconds") do |seconds|
        @interval = seconds
      end
      
      opts.on("--once", "Run only once") do
        @once = true
      end
    end.parse!
  end
  
  def log(message)
    time = Time.now.strftime("%H:%M:%S")
    puts "[#{time}] #{message}"
  end
  
  def compose(*args)
    cmd = ["docker", "compose", "-f", @compose_file, *args]
    stdout, stderr, status = Open3.capture3(*cmd)
    unless status.success?
      log "WARNUNG: docker compose #{args.join(' ')} fehlgeschlagen"
    end
    [stdout, stderr, status]
  end
  
  def run_command(cmd)
    stdout, stderr, status = Open3.capture3(cmd)
    raise "Command failed: #{cmd}" unless status.success?
    stdout.strip
  end
  
  def run
    Dir.chdir(@start_dir) do
      current = run_command("git rev-parse --abbrev-ref HEAD")
      if current != @branch
        log "Wechsle von '#{current}' auf '#{@branch}' …"
        run_command("git fetch origin #{@branch}")
        begin
          run_command("git switch #{@branch}")
        rescue
          run_command("git switch -c #{@branch} --track origin/#{@branch}")
        end
      end
      
      log "Sync aktiv: origin/#{@branch} -> #{Dir.pwd} (Intervall #{@interval}s, Compose: #{@compose_file})"
      
      loop do
        begin
          run_command("git fetch origin #{@branch} --quiet")
          
          local_rev = run_command("git rev-parse HEAD")
          remote_rev = run_command("git rev-parse origin/#{@branch}")
          
          if local_rev != remote_rev
            is_ancestor = system("git merge-base --is-ancestor #{local_rev} #{remote_rev}", out: File::NULL, err: File::NULL)
            
            unless is_ancestor
              log "ACHTUNG: Lokaler Stand von origin/#{@branch} abgewichen — kein automatischer Merge, bitte manuell auflösen."
            else
              changed_output = `git diff --name-only #{local_rev}..#{remote_rev}`
              changed = changed_output.split("\n")
              
              run_command("git merge --ff-only #{remote_rev} --quiet")
              log "Aktualisiert #{local_rev[0,7]} -> #{remote_rev[0,7]} (#{changed.length} Datei(en))"
              
              needs_none = true
              
              if changed.include?(@compose_file)
                log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
                compose("up", "-d")
                needs_none = false
              end
              
              if changed.any? { |f| f.match(%r{^backend/(Dockerfile|requirements.*\.txt)$}) }
                log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
                compose("up", "-d", "--build", "backend")
                needs_none = false
              end
              
              if changed.any? { |f| f.match(/^(package\.json|package-lock\.json)$/) }
                log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
                compose("restart", "frontend")
                needs_none = false
              end
              
              if needs_none
                log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
              end
            end
          end
        rescue => e
          log "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in #{@interval}s"
        end
        
        break if @once
        sleep @interval
      end
    end
  end
end

SyncLocal.new.run
