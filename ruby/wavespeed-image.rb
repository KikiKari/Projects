#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "75d6214af54d93079164e0e8bc1225ad977237e2fa20697e532510bbf72270e4", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "ruby"}
# wavespeed-image.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
# auch in: OpenClaw@gateway2:wavespeed-image.js
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# WaveSpeed Image Analysis Tool
# Nur auf ausdrücklichen Wunsch — kostenpflichtig ($0.14/Bild)

# Konfiguration
API_BASE = 'https://api.wavespeed.ai/v1'
MAX_IMAGES = 7
PRICE_PER_IMAGE = 0.14

# Token aus der Umgebung laden
BANANA_TOKEN = ENV['BANANA_TOKEN']

def show_usage
  puts <<~USAGE

    Usage: wavespeed-image <command> [options]

    Commands:
      analyze <image...>    Analyze one or more images

    Options:
      --prompt <text>       Analysis prompt (required)
      --dry-run             Show cost without executing
      -h, --help            Show this help

    Examples:
      wavespeed-image analyze photo.jpg --prompt "What's in this image?"
      wavespeed-image analyze img1.jpg img2.jpg --prompt "Compare these"

  USAGE
end

def show_cost_warning(image_count)
  total_cost = format('%.2f', image_count * PRICE_PER_IMAGE)
  puts <<~WARNING

    ╔════════════════════════════════════════════════════════════╗
    ║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║
    ╠════════════════════════════════════════════════════════════╣
    ║  Anzahl Bilder: #{image_count.to_s.ljust(44)}║
    ║  Preis pro Bild: $#{PRICE_PER_IMAGE.to_s.ljust(43)}║
    ║  Gesamtkosten: ~$#{total_cost.ljust(44)}║
    ╠════════════════════════════════════════════════════════════╣
    ║  Abrechnung über dein WaveSpeed Guthaben                   ║
    ║  https://wavespeed.ai/account/billing                      ║
    ╚════════════════════════════════════════════════════════════╝

  WARNING
end

def confirm_execution
  # Im OpenClaw-Kontext würde dies vom System übernommen werden
  # Für die CLI: explizites --confirm-Flag erforderlich
  ARGV.include?('--confirm')
end

def analyze_images(image_paths, prompt)
  puts "\n🖼️  Analysiere #{image_paths.length} Bilder..."
  puts "📝 Prompt: \"#{prompt}\""
  puts "\n⏳ Anfrage wird gesendet...\n"

  # Der eigentliche API-Aufruf ist noch nicht implementiert.
  # Bis dahin wird eine simulierte Antwort zurückgegeben.
  {
    success: true,
    results: image_paths.map do |img|
      {
        file: File.basename(img),
        analysis: "[Analyse-Ergebnis für #{File.basename(img)} würde hier stehen]"
      }
    end
  }
end

def main
  args = ARGV

  if args.empty? || args.include?('-h') || args.include?('--help')
    show_usage
    exit(0)
  end

  # Authentifizierung prüfen
  unless BANANA_TOKEN
    warn '❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env'
    exit(1)
  end

  command = args[0]

  if command == 'analyze'
    # Argumente parsen
    image_paths = []
    prompt = ''
    i = 1

    while i < args.length
      if args[i] == '--prompt'
        i += 1
        prompt = args[i] || ''
      elsif args[i] == '--dry-run'
        # überspringen
      elsif args[i] == '--confirm'
        # überspringen
      elsif !args[i].start_with?('--')
        image_paths << args[i]
      end
      i += 1
    end

    # Validieren
    if image_paths.empty?
      warn '❌ Fehler: Mindestens ein Bild-Pfad erforderlich'
      exit(1)
    end

    if image_paths.length > MAX_IMAGES
      warn "❌ Fehler: Maximum #{MAX_IMAGES} Bilder erlaubt"
      exit(1)
    end

    if prompt.empty?
      warn '❌ Fehler: --prompt erforderlich'
      exit(1)
    end

    # Prüfen, ob die Dateien existieren
    image_paths.each do |img|
      unless File.exist?(img)
        warn "❌ Fehler: Datei nicht gefunden: #{img}"
        exit(1)
      end
    end

    # Kostenhinweis anzeigen
    show_cost_warning(image_paths.length)

    # Dry-run
    if args.include?('--dry-run')
      puts "✅ Dry-run: Keine API-Anfrage gesendet\n"
      exit(0)
    end

    # Bestätigung prüfen
    unless confirm_execution
      puts "\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen"
      puts "   Befehl: wavespeed-image analyze #{image_paths.join(' ')} --prompt \"#{prompt}\" --confirm\n"
      exit(0)
    end

    # Ausführen
    result = analyze_images(image_paths, prompt)

    if result[:success]
      puts "✅ Analyse abgeschlossen\n"
      result[:results].each do |r|
        puts "📄 #{r[:file]}:"
        puts "   #{r[:analysis]}\n"
      end
    end

  else
    warn "❌ Unbekannter Befehl: #{command}"
    show_usage
    exit(1)
  end
end

begin
  main
rescue StandardError => e
  warn "❌ Fehler: #{e.message}"
  exit(1)
end
