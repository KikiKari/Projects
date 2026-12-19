#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c7fa05d8e4d39d54f1d8f9b44b147e78660fc1d63a24caefefa9c54fea2f87c3", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "ruby"}
# tiktok-check-profile.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# -*- coding: UTF-8 -*-
# TikTok Live Status Checker
# Prüft ausschließlich profilgebundene Live-Indikatoren.
# Der allgemeine TikTok-Navigationspunkt "LIVE" ist kein Statussignal.
# Unterstützt @handle-Normalisierung und optionalen Node-Lastschutz
# via TIKTOK_MAX_LOAD_PER_CPU (Exit-Code 75 bei NODE_BUSY).

require 'json'
require 'net/http'
require 'uri'
require 'optparse'
require 'time'
require 'fileutils'

# Prüft auf hohe Systemlast und beendet das Skript bei Überschreitung
def reject_busy_node
  limit = ENV['TIKTOK_MAX_LOAD_PER_CPU']
  return unless limit

  begin
    limit = Float(limit)
    return unless limit.finite? && limit > 0
  rescue ArgumentError, TypeError
    return
  end

  cpu_count = [1, Etc.nprocessors].max
  load_avg = File.read('/proc/loadavg').split.map(&:to_f).first
  normalized_load = load_avg / cpu_count

  if normalized_load > limit
    warn "NODE_BUSY normalizedLoad=#{normalized_load.round(2)} limit=#{limit}"
    exit 75
  end
end

# Hauptfunktion zur Prüfung des Live-Status
def check_live_status(username)
  require 'selenium-webdriver'
  require 'selenium/webdriver/remote/http/arty'

  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--headless')
  options.add_argument('--no-sandbox')
  options.add_argument('--disable-dev-shm-usage')
  options.add_argument('--disable-gpu')
  options.add_argument('--window-size=1920,1080')
  options.add_argument("user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")

  driver = Selenium::WebDriver.for(:chrome, options: options)
  wait = Selenium::WebDriver::Wait.new(timeout: 30)

  begin
    driver.get("https://www.tiktok.com/@#{username}")

    # Warte auf initialen Seitenaufbau
    sleep(2)

    # DSGVO-Banner schließen - mehrere Varianten probieren
    cookie_selectors = [
      'button:has-text("Verstanden")',
      '[data-e2e="cookie-banner-accept"]',
      'button:has-text("Accept")',
      'button:has-text("Akzeptieren")',
      'button:has-text("Alle akzeptieren")',
      'button:has-text("Allow all")',
      'button:has-text("Accept all")',
      'button.TUXButton:has-text("Accept")',
      '[data-testid="cookie-policy-banner-accept"]'
    ]

    cookie_selectors.each do |selector|
      begin
        btn = driver.find_element(css: selector)
        btn.click if btn
        sleep(0.5)
        break
      rescue Selenium::WebDriver::Error::NoSuchElementError
        next
      end
    end

    # Warte auf vollständiges Laden
    sleep(3)

    # Warte auf network idle
    begin
      wait.until { driver.execute_script('return document.readyState') == 'complete' }
    rescue Selenium::WebDriver::Error::TimeOutError
      # Ignorieren - Seite sollte trotzdem genug geladen sein
    end

    sleep(2)

    # Screenshot für Debugging (optional, nur wenn DEBUG=1)
    if ENV['DEBUG'] == '1'
      FileUtils.mkdir_p('/tmp')
      driver.save_screenshot("/tmp/tiktok-#{username}.png")
    end

    # Check for LIVE indicators
    # Method 1: data-e2e="live-icon"
    profile_scope = driver.find_element(css: '[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]')
    live_icon = profile_scope.find_elements(css: '[data-e2e="live-icon"]').first
    live_icon_visible = live_icon && live_icon.displayed?

    # Method 2: LIVE text/badge (scoped to profile header/avatar)
    live_badge_visible = false
    begin
      profile_badge = profile_scope.find_elements(xpath: './/*[contains(text(), "LIVE") or contains(text(), "live") or contains(text(), "Live")]').first
      live_badge_visible = profile_badge && profile_badge.displayed?
    rescue Selenium::WebDriver::Error::NoSuchElementError
      live_badge_visible = false
    end

    # Method 3: Roter Rahmen um Profilbild - mehrere Selektoren
    profile_selectors = [
      'img[data-e2e="avatar"]',
      'div[data-e2e="profile-avatar"] img',
      '[data-e2e="creator-page-header"] img[alt*="profile"]'
    ]

    has_live_border = false
    profile_selectors.each do |selector|
      begin
        profile_img = driver.find_element(css: selector)
        styles = driver.execute_script(<<~JS, profile_img)
          const el = arguments[0];
          const computed = window.getComputedStyle(el);
          const parent = el.parentElement;
          const parentComputed = parent ? window.getComputedStyle(parent) : null;
          return {
            borderColor: computed.borderColor,
            borderStyle: computed.borderStyle,
            borderWidth: computed.borderWidth,
            outlineColor: computed.outlineColor,
            boxShadow: computed.boxShadow,
            parentBorderColor: parentComputed ? parentComputed.borderColor : null,
            parentBorderStyle: parentComputed ? parentComputed.borderStyle : null,
            parentBorderWidth: parentComputed ? parentComputed.borderWidth : null
          };
        JS

        red_indicators = [
          styles['borderColor'],
          styles['outlineColor'],
          styles['parentBorderColor']
        ]

        red_indicators.each do |color|
          if color && (color.include?('255') || color.include?('red') || color.include?('rgb(254') || color.include?('fe2c55') || color.include?('#fe2c'))
            has_live_border = true
            break
          end
        end

        # Box-Shadow für Live-Indikator (TikTok nutzt oft Glow-Effekte)
        if styles['boxShadow'] && (styles['boxShadow'].include?('255') || styles['boxShadow'].include?('254'))
          has_live_border = true
        end

        break if has_live_border
      rescue Selenium::WebDriver::Error::NoSuchElementError
        next
      end
    end

    # Method 4: Check für Live-Link oder Live-Button
    live_link = driver.find_elements(css: "a[href*='/@#{username}/live']").first
    has_live_link = !live_link.nil?

    # Method 5: Check für pulsierenden roten Punkt (Live-Indikator)
    live_indicator = profile_scope.find_elements(css: '[class*="live-indicator"], div[class*="LiveBadge"]').first
    live_indicator_visible = live_indicator && live_indicator.displayed?

    is_live = live_icon_visible || live_badge_visible || has_live_border || has_live_link || live_indicator_visible

    result = {
      username: username,
      isLive: is_live,
      timestamp: Time.now.utc.iso8601,
      indicators: {
        liveIcon: live_icon_visible,
        liveBadge: live_badge_visible,
        liveBorder: has_live_border,
        liveLink: has_live_link,
        liveIndicator: live_indicator_visible
      }
    }

    puts JSON.pretty_generate(result)

    driver.quit
    return is_live

  rescue StandardError => e
    driver&.quit
    error_result = {
      error: true,
      message: e.message,
      stack: e.backtrace.join("\n"),
      timestamp: Time.now.utc.iso8601
    }
    warn JSON.pretty_generate(error_result)
    exit 1
  end
end

# Hauptprogramm
raw_username = ARGV[0]
if raw_username.nil?
  warn 'Usage: ruby tiktok-check-profile.rb <username>'
  exit 1
end

username = raw_username.sub(/^@+/, '')
if username.empty?
  warn 'Username must not be empty'
  exit 1
end

reject_busy_node

is_live = check_live_status(username)
exit is_live ? 0 : 1
