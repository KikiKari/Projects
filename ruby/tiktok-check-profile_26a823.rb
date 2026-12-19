#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "d07a19a6af3db5ba77bfcdb2b678bbc04901cf6c928080030eda4aca756c2f25", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "ruby"}
# tiktok-check-profile.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# Basic TikTok LIVE profile checker.
#
# Scopes every signal to the requested account and ignores unrelated sidebar
# LIVE labels. This profile-only checker does not classify restricted LIVE;
# use the enhanced checker or dispatcher for that distinction.
#
# Exit 0 = account-specific LIVE, 1 = offline, 2 = dependency/technical
# failure, 75 = overloaded before Playwright startup.

require 'json'
require 'fileutils'
require 'net/http'
require 'uri'
require 'optparse'

# Load common utilities
require_relative 'tiktok-common'

username = nil
begin
  username = normalize_username(ARGV[0])
rescue => e
  $stderr.puts 'Usage: ruby tiktok-check-profile.rb <username>'
  $stderr.puts e.message
  exit(64)
end

enforce_load_limit('playwright_basic')

def check_live_status(username)
  begin
    playwright_path = Playwright::Chromium.executable_path
    unless File.executable?(playwright_path)
      raise "File not executable: #{playwright_path}"
    end
  rescue => e
    $stderr.puts JSON.pretty_generate({
      error: true,
      status: 'dependency_missing',
      method: 'playwright_basic',
      message: "Playwright Chromium unavailable: #{e.message}",
      timestamp: Time.now.iso8601
    })
    exit(2)
  end

  begin
    playwright = Playwright.create
    browser = playwright.chromium.launch(headless: true)
    context = browser.new_context(
      user_agent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      viewport: { width: 1920, height: 1080 }
    )
    page = context.new_page

    # Navigate to profile
    page.goto("https://www.tiktok.com/@#{username}", wait_until: 'domcontentloaded', timeout: 30_000)

    # Warte auf initialen Seitenaufbau
    sleep(2)

    # DSGVO-Banner schließen - mehrere Varianten probieren
    # Variante 1: "Verstanden" Button (deutsch)
    verstanden_button = page.query_selector('button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], button:has-text("Accept")')
    if verstanden_button
      verstanden_button.click
      sleep(1)
    end

    # Variante 2: Andere Cookie-Buttons
    cookie_selectors = [
      'button:has-text("Akzeptieren")',
      'button:has-text("Alle akzeptieren")',
      'button:has-text("Allow all")',
      'button:has-text("Accept all")',
      'button.TUXButton:has-text("Accept")',
      '[data-testid="cookie-policy-banner-accept"]'
    ]

    cookie_selectors.each do |selector|
      btn = page.query_selector(selector)
      if btn
        btn.click
        sleep(0.5)
        break
      end
    end

    # Warte auf vollständiges Laden ("Erneute Veröffentlichungen" Reiter)
    sleep(3)

    # Zusätzlich warte auf network idle für API-Calls
    begin
      page.wait_for_load_state('networkidle', timeout: 5000)
    rescue => e
      # Ignorieren - Seite sollte trotzdem genug geladen sein
    end

    # Nochmal warten für Live-Status-Prüfung durch TikTok
    sleep(2)

    # Screenshot für Debugging (optional, nur wenn DEBUG=1)
    if ENV['DEBUG'] == '1'
      page.screenshot(path: "/tmp/tiktok-#{username}.png")
    end

    # Account-scoped LIVE indicators only. Sidebar/recommendation labels
    # are outside the exact /@username/live link and never count.
    live_link_selectors = live_href_selectors(username)
    live_link = page.locator(live_link_selectors.join(', ')).first
    has_live_link = false
    begin
      has_live_link = live_link.visible?
    rescue
      has_live_link = false
    end

    live_icon_visible = false
    if has_live_link
      live_icon = live_link.locator('[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]').first
      begin
        live_icon_visible = live_icon.visible?
      rescue
        live_icon_visible = false
      end
    end

    # Method 2: exact LIVE text/badge inside the account link
    live_badge_visible = false
    if has_live_link
      live_badge = live_link.locator('text=/^LIVE$/i').first
      begin
        live_badge_visible = live_badge.visible?
      rescue
        live_badge_visible = false
      end
    end

    # Method 3: Live-Rahmen am Profilkopf/Avatar
    profile_selectors = [
      '[data-e2e="user-page"] img[data-e2e="avatar"]',
      '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
      'main header img[data-e2e="avatar"]',
      'main header [class*="avatar"] img'
    ]

    has_live_border = false
    profile_selectors.each do |selector|
      profile_img = page.query_selector(selector)
      if profile_img
        styles = profile_img.evaluate(%(
          () => {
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
          }
        ))
        # Prüfe auf rote/live-farbige Rahmen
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
      end
    end

    # Method 4 & 5: live indicator inside that account link
    live_indicator_visible = false
    if has_live_link
      live_indicator = live_link.locator('[class*="live-indicator"], div[class*="LiveBadge"]').first
      begin
        live_indicator_visible = live_indicator.visible?
      rescue
        live_indicator_visible = false
      end
    end

    is_live = has_live_link || has_live_border || live_icon_visible || live_indicator_visible || live_badge_visible

    result = {
      username: username,
      isLive: is_live,
      timestamp: Time.now.iso8601,
      indicators: {
        liveIcon: live_icon_visible,
        liveBadge: live_badge_visible,
        liveBorder: has_live_border,
        liveLink: has_live_link,
        liveIndicator: live_indicator_visible
      }
    }

    puts JSON.pretty_generate(result)

    is_live
  rescue => e
    $stderr.puts JSON.pretty_generate({
      error: true,
      status: 'technical_error',
      message: e.message,
      stack: e.backtrace.join("\n"),
      timestamp: Time.now.iso8601
    })
    nil
  ensure
    browser.close if defined?(browser)
    playwright&.stop if defined?(playwright)
  end
end

is_live = check_live_status(username)
exit(is_live.nil? ? 2 : (is_live ? 0 : 1))
