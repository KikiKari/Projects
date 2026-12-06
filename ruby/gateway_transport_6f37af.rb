#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "b109d4d92cefcfc28ab3a81d806377df3f3221425065d095338e1bf55e9abbe4", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "ruby"}
# gateway_transport.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'json'
require 'logger'
require 'uri'
require 'securerandom'
require 'net/http'
require 'time'

# Note: model_phases.can_retry_failed must be implemented or required
# For the purpose of this port, we assume it is available via a similar module.
require_relative 'model_phases'

class TransportUnresolved < RuntimeError; end

FAILURE_REASONS = Set.new([
  'provider_billing', 'provider_authentication', 'provider_permission',
  'provider_rate_limit', 'provider_invalid_request', 'provider_model_unavailable', 'provider_server_error',
  'provider_timeout', 'provider_transport', 'provider_invalid_response', 'provider_http_error',
  'provider_response_too_large', 'provider_invalid_json', 'provider_missing_fields',
  'provider_incomplete_finish', 'provider_empty_content', 'provider_usage_limit',
  'worker_failed', 'worker_input_or_system', 'worker_invalid_job', 'worker_node_mismatch',
  'worker_credential_missing', 'worker_invalid_settings', 'worker_response_too_large', 'worker_exit_nonzero',
  'worker_unavailable', 'worker_job_already_admitted', 'worker_capacity', 'node_process_restarted',
  'worker_invalid_response', 'source_correction_unsupported', 'source_correction_source_hash_mismatch',
  'source_correction_corrected_hash_mismatch', 'source_correction_rejected'
]).freeze

def failure_reason(status)
  reason = status.is_a?(Hash) ? status['reason'] : nil
  (reason.is_a?(String) && FAILURE_REASONS.include?(reason)) ? reason : 'unspecified'
end

def safe_diagnostics(status)
  raw = status.is_a?(Hash) ? status['diagnostics'] : []
  return [] unless raw.is_a?(Array)

  result = []
  raw[0...48].each do |item|
    next unless item.is_a?(Hash)

    model = item['model']
    provider = item['provider']
    reason = item['reason']

    next unless model.is_a?(String) && model.match?(/\A[A-Za-z0-9_.:\/-]{1,160}\z/) &&
                ['openai', 'openrouter', 'ollama', 'docker'].include?(provider) &&
                FAILURE_REASONS.include?(reason)

    detail = { 'model' => model, 'provider' => provider, 'reason' => reason }
    code = item['http_status']
    detail['http_status'] = code if code.is_a?(Integer) && code >= 100 && code <= 599
    result << detail
  end
  result
end

def log_diagnostics(node, status)
  return unless ['node1', 'node2', 'node3', 'node4', 'node5', 'node6'].include?(node)

  logger = Logger.new($stdout)
  logger.level = Logger::WARN
  # Using a custom formatter to mimic the Python logging style if needed, 
  # but standard Ruby logger is used here.
  safe_diagnostics(status).each do |item|
    logger.warn("provider_detail node=#{node} model=#{item['model']} provider=#{item['provider']} reason=#{item['reason']} http=#{item['http_status'] || 0}")
  end
end

def gateway_token
  """Use the local Gateway credential without changing its configuration."""
  token = ENV['OPENCLAW_GATEWAY_TOKEN']&.strip
  return token if token && !token.empty?

  config_path_env = ENV['OPENCLAW_CONFIG_PATH']
  path_str = config_path_env || File.join(Dir.home, '.openclaw', 'openclaw.json')
  path = Pathname.new(path_str)

  begin
    config = JSON.parse(path.read)
    token = config.dig('gateway', 'auth', 'token')
    return token.strip if token.is_a?(String) && !token.start_with?('${')
  rescue StandardError
    # Fallback to empty string on any error
  end
  ''
end

class GatewayTransport
  def initialize(state, save, url, token, timeout: 3900, interval: 3)
    uri = URI.parse(url)
    raise ArgumentError, 'invalid Gateway URL' unless ['http', 'https'].include?(uri.scheme) && uri.host
    if uri.scheme == 'http' && !['127.0.0.1', 'localhost', '::1'].include?(uri.host)
      raise ArgumentError, 'unencrypted Gateway must use loopback'
    end
    raise ArgumentError, 'Gateway token and positive timeouts required' if token.strip.empty? || timeout <= 0 || interval <= 0

    @state = state
    @save = save
    @url = url
    @token = token.strip
    @timeout = timeout
    @interval = interval
    @clock = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def call(job)
    raise ArgumentError, 'missing source identity' unless job['source_sha256'] && job['target_language'] && job['selected_device_id']

    key = "#{job['source_sha256']}:#{job['target_language']}"
    @state['auftraege'] ||= {}
    entries = @state['auftraege']
    entry = entries[key]

    # A terminal worker failure may advance to a *different* explicit
    # model phase after release. Unknown/in-flight attempts never do.
    next_phase = ModelPhases.can_retry_failed(entry, job['model_phase'])

    if entry.is_a?(Hash) && (entry['status'] == 'rejected' || next_phase)
      _release(entry['job'], entry)
      raise TransportUnresolved, 'previous attempt release is unresolved' unless entry['released']

      previous = entry
      original_job = job.merge('attempt_id' => SecureRandom.uuid)
      entry = {
        'job' => original_job,
        'status' => 'submitted',
        'previous_attempts' => (previous['previous_attempts'] || []) + [{
          'job_id' => previous['job']&.fetch('job_id', nil),
          'attempt_id' => previous['job']&.fetch('attempt_id', nil),
          'selected_node' => previous['job']&.fetch('selected_node', nil),
          'status' => previous['status'],
          'model_phase' => previous['job']&.fetch('model_phase', nil),
          'validation_error' => previous['validation_error'],
        }]
      }
      entries[key] = entry
      @save.call(@state)
      fresh = true
    else
      fresh = entry.nil?
    end

    if entry.nil?
      original_job = job.merge('attempt_id' => SecureRandom.uuid)
      entry = { 'job' => original_job, 'status' => 'submitted' }
      entries[key] = entry
      @save.call(@state)
    end

    original = entry['job']
    job.merge!(original)

    if entry['response']
      _release(original, entry)
      return entry['response']
    end

    raise TransportUnresolved, 'attempt requires reconciliation' if entry['status'] == 'failed'

    status = nil
    if fresh
      begin
        status = _request(original['selected_node'], { 'operation' => 'execute', 'job' => original }, original['selected_device_id'])
      rescue TransportUnresolved
        # The request may have been accepted. Query, never resend.
      end
    end

    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + @timeout

    loop do
      if status.nil?
        status = _request(original['selected_node'], {
          'operation' => 'status',
          'job_id' => original['job_id'],
          'attempt_id' => original['attempt_id']
        }, original['selected_device_id'])
      end

      raise TransportUnresolved, 'attempt is not known by the node' unless status.is_a?(Hash)

      %w[job_id attempt_id selected_node target_language].each do |k|
        raise TransportUnresolved, 'status identity mismatch' if status[k] != original[k]
      end

      state = status['status']

      if state == 'completed'
        response = status['response']
        if !response.is_a?(Hash) || response['status'] != 'ok' ||
           %w[job_id selected_node target_language].any? { |k| response[k] != original[k] } ||
           !response['code'].is_a?(String) || response['code'].strip.empty?
          raise TransportUnresolved, 'invalid translation result'
        end

        entry['response'] = response
        entry['status'] = 'completed'
        @save.call(@state)
        log_diagnostics(original['selected_node'], response)
        _release(original, entry)
        return response
      end

      if %w[failed unknown].include?(state)
        entry['status'] = state
        entry['failure_reason'] = failure_reason(status)
        entry['diagnostics'] = safe_diagnostics(status)
        entry['failed_at'] = Time.now.to_f if state == 'failed'
        @save.call(@state)
        log_diagnostics(original['selected_node'], status)
        _release(original, entry) if state == 'failed'
        raise TransportUnresolved, "worker_#{state}:#{entry['failure_reason']}"
      end

      if state != 'running' || Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
        raise TransportUnresolved, 'attempt is unresolved'
      end

      sleep @interval
      status = nil
    end
  end

  def available
    result = _request('node1', { 'operation' => 'availability' })
    raise TransportUnresolved, 'invalid node availability' unless result.is_a?(Hash)
    result
  end

  def release_pending
    (@state['auftraege'] || {}).each_value do |entry|
      if entry.is_a?(Hash) && %w[completed rejected failed].include?(entry['status']) && entry['job'].is_a?(Hash)
        _release(entry['job'], entry)
      end
    end
  end

  def reject(job, reason)
    key = "#{job['source_sha256']}:#{job['target_language']}"
    entry = @state.dig('auftraege', key)
    return unless entry.is_a?(Hash) && entry['status'] == 'completed'

    if entry.dig('job', 'attempt_id') != job['attempt_id']
      raise TransportUnresolved, 'rejected attempt identity mismatch'
    end

    entry['status'] = 'rejected'
    entry['validation_error'] = reason.to_s[0...500]
    @save.call(@state)
  end

  private

  def _request(node, request, device_id = nil)
    uri = URI.parse(@url)
    payload = JSON.generate({ 'node' => node, 'device_id' => device_id, 'request' => request })
    
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == 'https')
    
    # Set timeout based on node
    http.read_timeout = (node == 'node4' ? 150 : 40)
    http.open_timeout = 40

    req = Net::HTTP::Post.new(uri.path.empty? ? '/' : uri.path, {
      'Authorization' => "Bearer #{@token}",
      'Content-Type' => 'application/json'
    })
    req.body = payload

    begin
      response = http.request(req)
      raw = response.body
      
      # Check size limit (approx 4MB)
      if raw.bytesize > 4_000_000
        raise ArgumentError, 'response too large'
      end

      data = JSON.parse(raw)
      raise ArgumentError, 'invalid gateway response' unless data.is_a?(Hash) && data.key?('result')
      raise ArgumentError, 'gateway device identity mismatch' if device_id && data['device_id'] != device_id

      data['result']
    rescue StandardError => e
      raise TransportUnresolved, 'Gateway request failed'
    end
  end

  def _release(original, entry)
    return if entry['released']

    begin
      result = _request(original['selected_node'], {
        'operation' => 'release',
        'job_id' => original['job_id'],
        'attempt_id' => original['attempt_id']
      }, original['selected_device_id'])

      if result.is_a?(Hash) && result['status'] == 'released' &&
         %w[job_id attempt_id selected_node target_language].all? { |k| result[k] == original[k] }
        entry['released'] = true
        @save.call(@state)
      end
    rescue TransportUnresolved
      # Retry cleanup later; the result is durable in manager state.
    end
  end
end
