#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "065ed924b5018ea487474d5b44f66fc913c4ee817fd47928659515a330a2a62f", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "ruby"}
# tiktok-get-stream.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Enhanced TikTok LIVE URL extractor.
#
# Order: Playwright response interception, streamlink, then yt-dlp. Every
# result is schema-normalized and must be an allowed HTTPS TikTok-CDN FLV
# URL. Fallbacks use fixed argument arrays, bounded output, timeouts, and
# process-group cleanup.
#
# Exit 0 = URL, 1 = offline/restricted/no URL, 2 = dependency/technical
# failure, 75 = overloaded before Playwright startup.

require 'json'
require 'open3'
require 'pathname'
require 'time'
require 'timeout'
require 'playwright'
require_relative 'tiktok-common'

FALLBACK_TIMEOUT_MS = 45_000
FALLBACK_MAX_OUTPUT = 1024 * 1024

def log(message)
  warn(message)
end

def value_for(hash, key)
  hash[key] || hash[key.to_s]
end

def run_fallback(script_path, args)
  stdout = +''
  stderr = +''
  overflow = false
  timed_out = false

  begin
    Open3.popen3('bash', script_path, *args, pgroup: true) do |stdin, out, err, wait_thread|
      stdin.close

      readers = [[out, :stdout], [err, :stderr]].map do |io, channel|
        Thread.new do
          begin
            loop do
              chunk = io.read(16 * 1024)
              break unless chunk

              target = channel == :stdout ? stdout : stderr
              if target.bytesize + chunk.bytesize > FALLBACK_MAX_OUTPUT
                overflow = true
              elsif channel == :stdout
                stdout << chunk.force_encoding(Encoding::UTF_8).scrub
              else
                stderr << chunk.force_encoding(Encoding::UTF_8).scrub
              end
            end
          rescue IOError
            # The child may close a pipe during cleanup.
          end
        end
      end

      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + FALLBACK_TIMEOUT_MS / 1000.0
      until wait_thread.join(0.05)
        next if Process.clock_gettime(Process::CLOCK_MONOTONIC) < deadline

        timed_out = true
        begin
          Process.kill('TERM', -wait_thread.pid)
        rescue Errno::ESRCH
          # The process group has already exited.
        end

        term_deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 3
        until wait_thread.join(0.05) || Process.clock_gettime(Process::CLOCK_MONOTONIC) >= term_deadline
          # Wait briefly for graceful shutdown.
        end
        unless wait_thread.join(0)
          begin
            Process.kill('KILL', -wait_thread.pid)
          rescue Errno::ESRCH
            # The process group has already exited.
          end
        end
        break
      end

      wait_thread.join
      readers.each(&:join)
      status = wait_thread.value
      code = status.exitstatus || 2

      if overflow
        { code: 2, stdout: '', stderr: 'fallback output exceeded limit' }
      elsif timed_out
        { code: 2, stdout: stdout, stderr: "#{stderr}\nfallback timeout".strip }
      else
        { code: code, stdout: stdout.strip, stderr: stderr.strip }
      end
    end
  rescue StandardError => e
    { code: 2, stdout: stdout, stderr: "#{stderr}\n#{e.message}".strip }
  end
end

def parse_fallback_result(method, username, execution)
  [execution[:stdout], execution[:stderr]].each do |text|
    next if text.nil? || text.empty?

    begin
      value = JSON.parse(text)
      if value.is_a?(Hash) || value.is_a?(Array)
        return TikTokCommon.normalize_extractor_result(value, method, username)
      end
    rescue JSON::ParserError
      # Try the next output channel.
    end
  end

  TikTokCommon.normalize_extractor_result(
    {
      success: false,
      status: execution[:code] == 75 ? 'overloaded' : 'technical_error',
      method: method,
      username: username,
      message: execution[:stderr].empty? ? "fallback exited #{execution[:code]}" : execution[:stderr]
    },
    method,
    username
  )
end

def playwright_preflight
  begin
    executable = Playwright.create { |playwright| playwright.chromium.executable_path }
    raise "executable not found: #{executable}" unless File.executable?(executable)

    { ok: true, executable: executable }
  rescue StandardError => e
    {
      ok: false,
      status: 'dependency_missing',
      error: "Playwright Chromium unavailable: #{e.message}"
    }
  end
end

def human_delay(minimum = 2000, maximum = 4000)
  rand(maximum - minimum + 1) + minimum
end

# Close DSGVO and login popups.
def handle_popups(page)
  closed = false

  # DSGVO
  dsgvo_selectors = [
    'button:has-text("Verstanden")', '[data-e2e="cookie-banner-accept"]',
    'button:has-text("Accept")', 'button:has-text("Akzeptieren")',
    'button:has-text("Alle akzeptieren")', 'button:has-text("Allow all")',
    'button:has-text("Accept all")', '[data-testid="cookie-policy-banner-accept"]'
  ]

  dsgvo_selectors.each do |selector|
    begin
      button = page.wait_for_selector(selector, state: 'visible', timeout: 3000)
      if button
        button.click
        page.wait_for_timeout(human_delay(1000, 2000))
        closed = true
        break
      end
    rescue StandardError
      # Continue to the next selector.
    end
  end

  # Login popup 1: "Bei TikTok anmelden" → X button.
  begin
    login_text = page.query_selector('text="Bei TikTok anmelden"')
    if login_text
      close_button = page.query_selector(
        'div[role="dialog"] [aria-label="Close"], ' \
        'div[role="dialog"] button[aria-label="Schließen"], ' \
        'div[role="dialog"] svg'
      )
      if close_button
        close_button.click
        page.wait_for_timeout(human_delay(1000, 2000))
        closed = true
      end
    end
  rescue StandardError
    # Popup is not present.
  end

  # Login popup 2: "Jetzt nicht" button.
  begin
    skip_button = page.query_selector('button:has-text("Jetzt nicht"), button:has-text("Not now")')
    if skip_button
      skip_button.click
      page.wait_for_timeout(human_delay(1000, 2000))
      closed = true
    end
  rescue StandardError
    # Popup is not present.
  end

  closed
end

# Check whether the stream is restricted after popup handling.
def check_restrictions(page)
  restriction_texts = [
    'text="Bei TikTok anmelden"',
    'text=/Dieses LIVE enthält Themen/',
    'text="Melde dich an für das vollständige Erlebnis"',
    'text=/Melde dich an für das volle/',
    'text="Log in to TikTok"',
    'text=/mature content/',
    'text=/age-restricted/'
  ]

  restriction_texts.each do |selector|
    begin
      element = page.query_selector(selector)
      if element && element.visible?
        reason = selector.sub('text=', '').gsub(/[\/"]/, '')
        return { restricted: true, reason: reason }
      end
    rescue StandardError
      # Check the next selector.
    end
  end

  { restricted: false, reason: nil }
end

# Playwright-based FLV extraction.
def extract_with_playwright(username, quality_preference)
  preflight = playwright_preflight
  unless preflight[:ok]
    return {
      success: false,
      method: 'playwright',
      status: preflight[:status],
      error: preflight[:error]
    }
  end

  browser = nil

  begin
    Playwright.create do |playwright|
      browser = playwright.chromium.launch(
        headless: true,
        args: [
          '--no-sandbox',
          '--disable-setuid-sandbox',
          '--disable-gpu',
          '--disable-dev-shm-usage'
        ]
      )

      context = browser.new_context(
        user_agent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        viewport: { width: 1920, height: 1080 }
      )
      page = context.new_page

      # Collect FLV URLs via an event listener before navigating.
      collected_urls = []
      page.on('response') do |response|
        url = response.url
        status = response.status
        if collected_urls.length < 100 && TikTokCommon.is_successful_stream_response(status, url)
          collected_urls << {
            url: url,
            status: status,
            timestamp: Time.now.utc.iso8601(3)
          }
        end
      end

      # Navigate directly to /live.
      page.goto(
        "https://www.tiktok.com/@#{username}/live",
        wait_until: 'domcontentloaded',
        timeout: 30_000
      )

      # Close popups.
      handle_popups(page)

      # Wait for the page to load.
      page.wait_for_timeout(human_delay(3000, 5000))
      begin
        page.wait_for_load_state('networkidle', timeout: 10_000)
      rescue StandardError
        # It is okay if the page does not become idle.
      end

      # Check for restrictions.
      restrictions = check_restrictions(page)
      if restrictions[:restricted]
        log("Playwright: Stream restricted - #{restrictions[:reason]}")
        next({
          success: false,
          method: 'playwright',
          status: 'restricted',
          restricted: true,
          reason: restrictions[:reason]
        })
      end

      # Try to play the video if necessary.
      begin
        video = page.query_selector('video')
        video.evaluate('v => v.play()') if video
      rescue StandardError
        # It is okay if playback fails.
      end

      # Wait for FLV URLs (the stream needs time to load).
      page.wait_for_timeout(human_delay(8000, 12_000))

      # Close popups again in case they appeared after the delay.
      handle_popups(page)
      page.wait_for_timeout(human_delay(3000, 5000))

      # Check for restrictions again.
      restrictions2 = check_restrictions(page)
      if restrictions2[:restricted]
        log("Playwright: Stream became restricted after wait - #{restrictions2[:reason]}")
        next({
          success: false,
          method: 'playwright',
          status: 'restricted',
          restricted: true,
          reason: restrictions2[:reason]
        })
      end

      # Evaluate collected URLs.
      if collected_urls.empty?
        log('Playwright: No FLV URLs captured via network monitoring.')
        next({
          success: false,
          method: 'playwright',
          status: 'offline',
          restricted: false,
          reason: 'No FLV URLs found'
        })
      end

      # Deduplicate and sort by quality.
      unique_urls = {}
      collected_urls.each { |item| unique_urls[item[:url].split('?').first] = item }
      unique_urls = unique_urls.values

      # Apply the quality preference.
      quality_orders = {
        'original' => %w[_origin.flv _uhd_60.flv _hd_60.flv _hd.flv _sd.flv _ld.flv],
        '1080p60' => %w[_uhd_60.flv _hd_60.flv _hd.flv _sd.flv _ld.flv],
        '720p60' => %w[_hd_60.flv _hd.flv _sd.flv _ld.flv],
        '720p' => %w[_hd.flv _sd.flv _ld.flv],
        '540p' => %w[_sd.flv _ld.flv],
        '360p' => %w[_ld.flv],
        'auto' => %w[_origin.flv _uhd_60.flv _hd_60.flv _hd.flv _sd.flv _ld.flv]
      }

      best_url = nil
      quality_orders.fetch(quality_preference).each do |suffix|
        best_url = unique_urls.find { |item| item[:url].include?(suffix) }
        break if best_url
      end

      if !best_url && %w[auto original].include?(quality_preference)
        best_url = unique_urls.first
      end

      unless best_url
        next({
          success: false,
          method: 'playwright',
          status: 'quality_unavailable',
          reason: "Requested quality #{quality_preference} was not captured in this fresh browser session"
        })
      end

      next({
        success: true,
        status: 'live',
        method: 'playwright',
        username: username,
        url: best_url[:url],
        quality: quality_preference,
        allUrls: unique_urls.map do |item|
          {
            url: item[:url],
            quality: TikTokCommon.quality_key_from_url(item[:url])
          }
        end,
        allUrlsCount: unique_urls.length,
        timestamp: Time.now.utc.iso8601(3)
      })
    ensure
      browser.close if browser
    end
  rescue StandardError => e
    log("Playwright error: #{e.message}")
    {
      success: false,
      method: 'playwright',
      status: 'technical_error',
      error: e.message
    }
  end
end

# Streamlink fallback.
def try_streamlink(username, quality)
  script_path = File.join(__dir__, 'extraction-methods', 'extract-tiktok-streamlink.sh')
  execution = run_fallback(script_path, [username, quality, '--json'])
  parse_fallback_result('streamlink', username, execution)
end

# yt-dlp fallback.
def try_yt_dlp(username, quality)
  script_path = File.join(__dir__, 'extraction-methods', 'extract-tiktok-yt-dlp.sh')
  yt_formats = {
    'original' => 'hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld',
    '1080p60' => 'hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
    '720p60' => 'hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
    '720p' => 'hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld',
    '540p' => 'hls-sd/hls-ld/flv-sd/flv-ld',
    '360p' => 'hls-ld/flv-ld',
    'auto' => 'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld'
  }
  execution = run_fallback(script_path, [username, yt_formats.fetch(quality), '--json'])
  parse_fallback_result('yt-dlp', username, execution)
end

# Main function with fallback chain.
def get_stream_url(username, quality_preference = 'auto')
  timestamp = Time.now.utc.iso8601(3)

  # --- 1. Playwright ---
  log("[1/3] Trying Playwright for @#{username}...")
  pw_result = extract_with_playwright(username, quality_preference)
  if value_for(pw_result, :success)
    pw_result[:timestamp] = timestamp
    return pw_result
  end
  return pw_result if %w[restricted overloaded].include?(value_for(pw_result, :status))

  log("Playwright result: #{value_for(pw_result, :reason) || value_for(pw_result, :error) || 'failed'}")

  # --- 2. Streamlink (bounded fallback; output is normalized below) ---
  log("[2/3] Trying streamlink for @#{username} (quality: #{quality_preference})...")
  sl_result = try_streamlink(username, quality_preference)
  return sl_result if value_for(sl_result, :success)
  return sl_result if %w[restricted overloaded].include?(value_for(sl_result, :status))

  log("Streamlink result: #{value_for(sl_result, :message) || value_for(sl_result, :error) || 'failed'}")

  # --- 3. yt-dlp (final bounded fallback; output is normalized below) ---
  log("[3/3] Trying yt-dlp for @#{username}...")
  yt_result = try_yt_dlp(username, quality_preference)
  return yt_result if value_for(yt_result, :success)
  return yt_result if %w[restricted overloaded].include?(value_for(yt_result, :status))

  log("yt-dlp result: #{value_for(yt_result, :message) || value_for(yt_result, :error) || 'failed'}")

  # --- All methods failed ---
  status = TikTokCommon.classify_final_failure([pw_result, sl_result, yt_result])
  {
    success: false,
    status: status,
    username: username,
    message: 'All extraction methods failed (Playwright, streamlink, yt-dlp).',
    playwrightReason: value_for(pw_result, :reason) || value_for(pw_result, :error),
    streamlinkReason: value_for(sl_result, :message) || value_for(sl_result, :error),
    ytdlpReason: value_for(yt_result, :message) || value_for(yt_result, :error),
    timestamp: timestamp
  }
end

if ARGV.length < 1
  warn 'Usage: ruby tiktok-get-stream.rb <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]'
  exit 1
end

begin
  cli_username = TikTokCommon.normalize_username(ARGV[0])
rescue StandardError => e
  warn e.message
  exit 64
end

TikTokCommon.enforce_load_limit('playwright_streamlink_ytdlp')
exit 1 if TikTokCommon.forced_offline('playwright_streamlink_ytdlp', cli_username)

cli_quality = ARGV.drop(1).find { |argument| !argument.start_with?('--') } || 'auto'
cli_json = ARGV.include?('--json')

unless %w[original 1080p60 720p60 720p 540p 360p auto].include?(cli_quality)
  warn 'Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto'
  exit 64
end

begin
  result = get_stream_url(cli_username, cli_quality)
  if cli_json
    puts JSON.pretty_generate(result)
  elsif value_for(result, :success)
    puts value_for(result, :url)
  else
    warn value_for(result, :message)
  end
  exit TikTokCommon.exit_code_for_result(result)
rescue StandardError => e
  warn "Unhandled error: #{e.message}"
  exit 2
end
