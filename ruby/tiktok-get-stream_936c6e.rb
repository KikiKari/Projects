#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "878f2bec7477b05690de778a0185bd0152f668b95eb84923f40371ceedc0a324", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "ruby"}
# tiktok-get-stream.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Basic TikTok LIVE URL extractor.
#
# Accepts only observed HTTPS TikTok-CDN .flv responses with HTTP 2xx.
# Success writes one naked URL to stdout. Offline/no URL exits 1, dependency
# or technical failure exits 2, and preflight overload exits 75.

require 'json'
require 'time'
require 'playwright'
require_relative 'tiktok-common'

def iso_timestamp
  Time.now.utc.iso8601(3)
end

begin
  username = TikTokCommon.normalize_username(ARGV[0])
rescue StandardError => error
  warn 'Usage: ruby tiktok-get-stream.rb <username>'
  warn error.message
  exit 64
end

TikTokCommon.enforce_load_limit('playwright_network_basic')
json_output = ARGV.include?('--json')

if TikTokCommon.forced_offline('playwright_network_basic', username)
  exit 1
end

def get_stream_url(username, json_output)
  Playwright.create do |playwright|
    begin
      executable_path = playwright.chromium.executable_path
      unless File.executable?(executable_path)
        raise Errno::EACCES, executable_path
      end
    rescue StandardError => error
      warn JSON.generate(
        error: true,
        status: 'dependency_missing',
        method: 'playwright_network_basic',
        message: "Playwright Chromium unavailable: #{error.message}",
        timestamp: iso_timestamp
      )
      next 2
    end

    browser = playwright.chromium.launch(headless: true)
    context = browser.new_context(
      user_agent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    )
    page = context.new_page

    flv_urls = []
    max_collected_urls = 100

    # Monitor network traffic for FLV streams
    page.on('response') do |response|
      url = response.url
      status = response.status
      if flv_urls.length < max_collected_urls &&
         TikTokCommon.is_successful_stream_response(status, url)
        flv_urls << {
          url: url,
          status: status,
          timestamp: iso_timestamp
        }
      end
    end

    begin
      # Navigate to live page
      page.goto(
        "https://www.tiktok.com/@#{username}/live",
        wait_until: 'load',
        timeout: 60_000
      )

      # Wait for potential DSGVO/consent dialogs
      page.wait_for_timeout(3_000)

      # Accept cookies if present
      accept_button = page.query_selector('button[data-e2e="cookie-banner-accept"]')
      if accept_button
        accept_button.click
        page.wait_for_timeout(1_000)
      end

      # Wait for stream to load (5-10 seconds typically)
      page.wait_for_timeout(8_000)

      # Try to trigger video play if needed
      video = page.query_selector('video')
      if video
        begin
          video.evaluate('v => v.play()')
        rescue StandardError
          # Ignore playback errors, as in the original extractor.
        end
        page.wait_for_timeout(3_000)
      end

      if flv_urls.any?
        # Deduplicate URLs, keeping the last observed response for each URL.
        unique_urls = {}
        flv_urls.each { |item| unique_urls[item[:url]] = item }

        # Sort by quality indicator (if present in URL), preserving order on ties.
        sorted_urls = unique_urls.values.each_with_index.sort_by do |(item, index)|
          match = item[:url].match(/(\d+)p/)
          quality = match ? match[1].to_i : 0
          [-quality, index]
        end.map(&:first)

        result = {
          success: true,
          status: 'live',
          method: 'playwright',
          username: username,
          isLive: true,
          streamCount: sorted_urls.length,
          # Keep the full signed URL: TikTok stream URLs are unusable
          # without their query string.
          streams: sorted_urls.first(10).map do |item|
            item.merge(quality: TikTokCommon.quality_key_from_url(item[:url]))
          end,
          url: sorted_urls.first[:url],
          timestamp: iso_timestamp
        }

        puts(json_output ? JSON.generate(result) : result[:url])
        0
      else
        warn JSON.generate(
          success: false,
          status: 'offline',
          method: 'playwright',
          username: username,
          isLive: false,
          error: 'No stream URLs found - user may not be live',
          timestamp: iso_timestamp
        )
        1
      end
    rescue StandardError => error
      warn JSON.generate(
        error: true,
        status: 'technical_error',
        method: 'playwright',
        message: error.message,
        timestamp: iso_timestamp
      )
      2
    ensure
      browser.close
    end
  end
end

exit(get_stream_url(username, json_output))
