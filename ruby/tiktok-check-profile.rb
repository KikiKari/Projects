#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2e29b28cdedf3f8173989c0ebc27fbf624cde0881517687df5a4781bdb74092b", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "ruby"}
# tiktok-check-profile.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#
# Erweiterter TikTok-LIVE-Status-Checker.
#
# Verwendet exakte Account-Selektoren und die direkte /@username/live-Seite, um
# live, restricted, offline, dependency_missing, technical_error oder
# overloaded zurueckzugeben. Ein zugaenglicher LIVE-Status erfordert eine
# erfolgreiche, erlaubte TikTok-CDN-FLV-Antwort; unabhaengige Sidebar-LIVE-
# Labels zaehlen nie.
#
# Browser-Ressourcen werden auf jedem Abschlusspfad geschlossen.

require 'json'
require 'time'
require 'tmpdir'
require 'uri'
require 'playwright'

# ---------------------------------------------------------------------------
# Ersatz fuer ./tiktok-common (Bordmittel)
# ---------------------------------------------------------------------------

# Normalisiert einen Benutzernamen (entfernt @, URLs, Pfade) und validiert ihn.
def normalize_username(raw)
  name = raw.to_s.strip
  name = name.sub(%r{\Ahttps?://(?:www\.)?tiktok\.com/@}i, '')
  name = name.sub(/\A@/, '')
  name = name.split('/').first.to_s
  name = name.split('?').first.to_s
  name = name.split('#').first.to_s

  raise ArgumentError, 'Username must not be empty' if name.empty?

  unless name.match?(/\A[A-Za-z0-9._]{1,24}\z/)
    raise ArgumentError, "Invalid TikTok username: #{raw}"
  end

  name
end

# Begrenzt die Anzahl paralleler Ladevorgaenge pro Schluessel (Fenster: 60s).
def enforce_load_limit(key, max_per_minute: 5)
  path = File.join(Dir.tmpdir, "tiktok-load-limit-#{key}.json")
  now = Time.now.to_f

  stamps =
    begin
      parsed = JSON.parse(File.read(path))
      parsed.is_a?(Array) ? parsed : []
    rescue StandardError
      []
    end

  stamps = stamps.select { |t| t.is_a?(Numeric) && (now - t) < 60 }

  if stamps.size >= max_per_minute
    sleep_time = 60 - (now - stamps.min)
    sleep(sleep_time) if sleep_time.positive?
    stamps = stamps.select { |t| (Time.now.to_f - t) < 60 }
  end

  stamps << Time.now.to_f
  File.write(path, JSON.generate(stamps))
  nil
rescue StandardError
  nil
end

# Liefert die Selektoren fuer den exakten /@username/live-Link.
def live_href_selectors(username)
  [
    %(a[href="/@#{username}/live"]),
    %(a[href^="/@#{username}/live?"]),
    %(a[href="https://www.tiktok.com/@#{username}/live"]),
    %(a[href^="https://www.tiktok.com/@#{username}/live?"])
  ]
end
