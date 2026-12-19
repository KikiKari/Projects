#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "e49d0472cb25736ab7d2b0cfb438782cbe6d92f6ba2dfd23ebe8e6f92dca8083", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "ruby"}
# tiktok-common.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Shared TikTok LIVE safety contract: handle normalization, per-CPU load
# preflight, exact account LIVE selectors, strict HTTPS TikTok-CDN FLV
# validation, and normalized extractor statuses.

require 'json'
require 'uri'
require 'socket'
require 'English'

DEFAULT_MAX_LOAD_PER_CPU = 1.5
USERNAME_PATTERN = /\A[A-Za-z0-9._]{1,24}\z/
FAILURE_STATUSES = %w[offline restricted overloaded dependency_missing technical_error].to_set

def normalize_username(raw)
  username = (raw || '').to_s.strip.sub(/\A@+/, '')
  unless USERNAME_PATTERN.match?(username)
    raise ArgumentError, 'Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores'
  end
  username
end

def load_state(env = ENV)
  cpu_count = [1, Etc.nprocessors].max
  observed = env['TIKTOK_TEST_LOAD_PER_CPU'].nil? ? Etc.loadavg.first / cpu_count : env['TIKTOK_TEST_LOAD_PER_CPU'].to_f
  maximum = env['TIKTOK_MAX_LOAD_PER_CPU'].nil? ? DEFAULT_MAX_LOAD_PER_CPU : env['TIKTOK_MAX_LOAD_PER_CPU'].to_f
  unless observed.finite? && maximum.finite? && maximum > 0
    raise ArgumentError, 'Invalid TikTok load configuration'
  end
  { overloaded: observed > maximum, load_per_cpu: observed, maximum: maximum }
end

def enforce_load_limit(method)
  state = load_state
  return state unless state[:overloaded]
  $stderr.puts JSON.generate({
    status: 'overloaded',
    method: method,
    load_per_cpu: state[:load_per_cpu].round(3),
    maximum: state[:maximum],
    message: 'Host is overloaded; retry on another node or later'
  })
  exit 75
end

def live_href_selectors(username)
  href = "/@#{username}/live"
  ["a[href=\"#{href}\"]", "a[href^=\"#{href}?\"]"]
end

def is_allowed_stream_url(value)
  begin
    url = URI.parse(value)
    hostname = url.hostname.to_s.downcase
    url.scheme == 'https' &&
      url.path.downcase.include?('.flv') &&
      hostname.match?(/(^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com$/)
  rescue URI::InvalidURIError
    false
  end
end

def is_successful_stream_response(status, value)
  status.is_a?(Integer) &&
    status >= 200 &&
    status < 300 &&
    is_allowed_stream_url(value)
end

QUALITY_URL_PATTERN = /_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(?:flv|m3u8)/

def quality_key_from_url(value)
  begin
    url = URI.parse(value)
    match = url.path.downcase.match(QUALITY_URL_PATTERN)
    match&.[](1)
  rescue URI::InvalidURIError
    nil
  end
end

def normalize_extractor_result(value, method, username)
  technical_error = {
    success: false,
    status: 'technical_error',
    method: method,
    username: username,
    message: 'invalid extractor result'
  }
  return technical_error unless value.is_a?(Hash) && !value.is_a?(Array)
  return technical_error if value.empty?

  if value.fetch(:success, nil) == true
    return technical_error unless value.fetch(:status, nil) == 'live'
    return technical_error unless is_allowed_stream_url(value.fetch(:url, nil))
    return value.merge(success: true, status: 'live')
  end

  return technical_error unless value.fetch(:success, nil) == false

  result = value.merge(
    success: false,
    status: FAILURE_STATUSES.include?(value.fetch(:status, nil)) ? value[:status] : 'technical_error',
    method: value[:method].is_a?(String) ? value[:method] : method,
    username: value[:username].is_a?(String) ? value[:username] : username
  )
  result.delete(:url)
  result.delete(:streams)
  result.delete(:allUrls)
  result
end

def classify_final_failure(results)
  statuses = results
             .map { |result| result&.fetch(:status, nil) }
             .select { |status| FAILURE_STATUSES.include?(status) }
             .to_set
  return 'overloaded' if statuses.include?('overloaded')
  return 'restricted' if statuses.include?('restricted')
  return 'technical_error' if statuses.include?('technical_error')
  return 'offline' if statuses.include?('offline')
  return 'dependency_missing' if statuses.include?('dependency_missing')
  'technical_error'
end

def exit_code_for_result(result)
  return 0 if result&.fetch(:success, nil) == true && result.fetch(:status, nil) == 'live'
  return 75 if result&.fetch(:status, nil) == 'overloaded'
  return 1 if result&.fetch(:status, nil).in?(%w[offline restricted])
  2
end

def classify_direct_live_state(params)
  username = params.fetch(:username)
  current_path = params.fetch(:currentPath)
  title = params.fetch(:title, '')
  body_text = params.fetch(:bodyText, '')
  successful_stream_response = params.fetch(:successfulStreamResponse, false)

  expected_path = "/@#{username}/live"
  return { status: 'offline', reason: 'target live page redirected' } unless current_path == expected_path

  return { status: 'live', reason: 'successful TikTok CDN stream response' } if successful_stream_response

  normalized_body = body_text.to_s.gsub(/\s+/, ' ').downcase
  normalized_title = title.to_s.downcase
  account_live_title = normalized_title.include?("(#@{username.downcase}) is live")

  ended_markers = %w[
    live has ended
    das live ist beendet
    live wurde beendet
    dieses live ist beendet
    stream has ended
  ]
  return { status: 'offline', reason: 'target live page reports ended stream' } if ended_markers.any? { |marker| normalized_body.include?(marker) }

  restriction_markers = %w[
    dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten
    melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen
    bei tiktok anmelden
    melde dich an für das volle live-erlebnis
    melde dich an für das vollständige erlebnis
    this live may contain content that could be uncomfortable
    log in to tiktok
    log in for the full live experience
    mature content
    age-restricted
    viewer discretion
  ]
  if account_live_title && restriction_markers.any? { |marker| normalized_body.include?(marker) }
    return { status: 'restricted', reason: 'target live page requires authentication' }
  end
  return { status: 'restricted', reason: 'target is live but no accessible media response was available' } if account_live_title

  { status: 'offline', reason: 'no account-specific live signal' }
end

def forced_offline(method, username)
  return false unless ENV['TIKTOK_TEST_OFFLINE'] == '1'
  $stderr.puts JSON.generate({
    success: false,
    status: 'offline',
    method: method,
    username: username,
    message: 'forced offline test mode'
  })
  true
end

module TikTokCommon
  module_function

  def classify_direct_live_state(params)
    TikTokCommon.classify_direct_live_state(params)
  end

  def classify_final_failure(results)
    TikTokCommon.classify_final_failure(results)
  end

  def enforce_load_limit(method)
    TikTokCommon.enforce_load_limit(method)
  end

  def exit_code_for_result(result)
    TikTokCommon.exit_code_for_result(result)
  end

  def forced_offline(method, username)
    TikTokCommon.forced_offline(method, username)
  end

  def is_allowed_stream_url(value)
    TikTokCommon.is_allowed_stream_url(value)
  end

  def is_successful_stream_response(status, value)
    TikTokCommon.is_successful_stream_response(status, value)
  end

  def live_href_selectors(username)
    TikTokCommon.live_href_selectors(username)
  end

  def load_state(env = ENV)
    TikTokCommon.load_state(env)
  end

  def normalize_extractor_result(value, method, username)
    TikTokCommon.normalize_extractor_result(value, method, username)
  end

  def normalize_username(raw)
    TikTokCommon.normalize_username(raw)
  end

  def quality_key_from_url(value)
    TikTokCommon.quality_key_from_url(value)
  end
end

# Export public methods
module TikTokCommon
  module_function

  def classify_direct_live_state(params)
    TikTokCommon.classify_direct_live_state(params)
  end

  def classify_final_failure(results)
    TikTokCommon.classify_final_failure(results)
  end

  def enforce_load_limit(method)
    TikTokCommon.enforce_load_limit(method)
  end

  def exit_code_for_result(result)
    TikTokCommon.exit_code_for_result(result)
  end

  def forced_offline(method, username)
    TikTokCommon.forced_offline(method, username)
  end

  def is_allowed_stream_url(value)
    TikTokCommon.is_allowed_stream_url(value)
  end

  def is_successful_stream_response(status, value)
    TikTokCommon.is_successful_stream_response(status, value)
  end

  def live_href_selectors(username)
    TikTokCommon.live_href_selectors(username)
  end

  def load_state(env = ENV)
    TikTokCommon.load_state(env)
  end

  def normalize_extractor_result(value, method, username)
    TikTokCommon.normalize_extractor_result(value, method, username)
  end

  def normalize_username(raw)
    TikTokCommon.normalize_username(raw)
  end

  def quality_key_from_url(value)
    TikTokCommon.quality_key_from_url(value)
  end
end
