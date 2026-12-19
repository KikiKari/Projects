#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "b2c47b1a78ed82998d9b2dacd40a7ccce9a1766de8ee4b5a6760f799bb94bdd4", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "ruby"}
# tiktok-get-stream.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# -*- coding: UTF-8 -*-
# TikTok Stream URL Extractor
# Führt zuerst den profilgebundenen Status-Checker aus.
# Nur bei bestätigtem Live-Status werden FLV-Netzwerk-URLs erfasst.
# Offline wird keine Stream-URL ausgegeben.

require 'json'
require 'open3'
require 'optparse'
require 'time'
require 'tmpdir'
require 'fileutils'

# Prüfe, ob playwright installiert ist
begin
  require 'playwright'
rescue LoadError
  warn 'Please install playwright: gem install playwright'
  exit 1
end

raw_username = ARGV[0]
if raw_username.nil? || raw_username.empty?
  warn 'Usage: ruby tiktok-get-stream.rb <username>'
  exit 1
end

username = raw_username.sub(/^@+/, '')
if username.empty?
  warn 'Username must not be empty'
  exit 1
end

def reject_busy_node
  limit = ENV['TIKTOK_MAX_LOAD_PER_CPU']
  return unless limit

  begin
    limit = Float(limit)
  rescue ArgumentError
    return
  end

  return unless limit.is_a?(Numeric) && limit.finite? && limit > 0

  cpu_count = [1, Etc.nprocessors].max
  load_avg = File.read('/proc/loadavg').split.first.to_f
  normalized_load = load_avg / cpu_count

  if normalized_load > limit
    warn "NODE_BUSY normalizedLoad=#{normalized_load.round(2)} limit=#{limit}"
    exit 75
  end
end

reject_busy_node

def verify_live_status(username)
  checker_path = File.join(File.dirname(__FILE__), 'tiktok-check-profile.rb')
  return false unless File.exist?(checker_path)

  stdout_str, stderr_str, status = Open3.capture3(
    'ruby', checker_path, username,
    env: ENV.to_h,
    pgroup: true,
    chdir: File.dirname(__FILE__)
  )

  if status.success?
    begin
      result = JSON.parse(stdout_str)
      return result['isLive'] == true
    rescue JSON::ParserError
      # kein verwertbares JSON
    end
  else
    output = stdout_str + stderr_str
    begin
      result = JSON.parse(output)
      return result['isLive'] == true
    rescue JSON::ParserError
      # kein verwertbares JSON
    end
  end

  false
end

def get_stream_url(username)
  unless verify_live_status(username)
    puts JSON.pretty_generate({
      'username' => username,
      'isLive' => false,
      'error' => 'User is not currently live.',
      'timestamp' => Time.now.utc.iso8601
    })
    return false
  end

  Playwright.create do |playwright|
    browser = playwright.chromium.launch(headless: true)
    context = browser.new_context(
      user_agent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    )
    page = context.new_page

    flv_urls = []

    # Monitor network traffic for FLV streams
    page.on_request do |request|
      url = request.url
      if url.include?('.flv') || url.include?('pull-flv')
        flv_urls << {
          'url' => url,
          'type' => request.resource_type,
          'timestamp' => Time.now.utc.iso8601
        }
      end
    end

    begin
      # Navigate to live page
      page.goto("https://www.tiktok.com/@#{username}/live", wait_until: 'load', timeout: 60_000)

      # Wait for potential DSGVO/consent dialogs
      sleep(3)

      # Accept cookies if present
      accept_button = page.query_selector('button[data-e2e="cookie-banner-accept"]')
      if accept_button
        accept_button.click
        sleep(1)
      end

      # Wait for stream to load (5-10 seconds typically)
      sleep(8)
      # Additional wait to allow network requests for FLV URLs to be captured
      sleep(10)

      # Try to trigger video play if needed
      video = page.query_selector('video')
      if video
        begin
          video.evaluate_handle('v => v.play()')
          sleep(3)
        rescue => e
          # ignore
        end
      end

      if flv_urls.empty?
        puts JSON.pretty_generate({
          'username' => username,
          'isLive' => false,
          'error' => 'No stream URLs found - user may not be live',
          'timestamp' => Time.now.utc.iso8601
        })
        return false
      end

      # Deduplicate URLs
      unique_urls = flv_urls.uniq { |item| item['url'] }

      # Sort by quality indicator (if present in URL)
      suffix_ranks = [
        ['_origin.', 600], ['_uhd_60.', 550], ['_uhd.', 540],
        ['_hd_60.', 500], ['_hd.', 450], ['_sd.', 350], ['_ld.', 250]
      ]

      def get_quality(url, suffix_ranks)
        suffix_ranks.each do |suffix, rank|
          return rank if url.include?(suffix)
        end

        match = url.match(/(\d+)p/)
        match ? match[1].to_i : 0
      end

      unique_urls.sort_by! { |item| -get_quality(item['url'], suffix_ranks) }

      puts JSON.pretty_generate({
        'username' => username,
        'isLive' => true,
        'streamCount' => unique_urls.length,
        'streams' => unique_urls,
        'vlcCommand' => "vlc \"#{unique_urls.first['url']}\"",
        'timestamp' => Time.now.utc.iso8601
      })

      return true

    rescue => error
      puts JSON.pretty_generate({
        'error' => true,
        'message' => error.message,
        'timestamp' => Time.now.utc.iso8601
      })
      return false
    ensure
      browser.close
    end
  end
end

success = get_stream_url(username)
exit(success ? 0 : 1)
