#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8ce1809619f99c27f2e834406956a188ebee0862443fc05d77da3409af74689a", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "ruby"}
# test-agent.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

begin
  api_key = ENV['PERPLEXITY_API_KEY']
  abort 'PERPLEXITY_API_KEY is required' if api_key.nil? || api_key.empty?

  prompt = ARGV[0]
  if prompt.nil? || prompt.empty?
    prompt = 'Compare recent open-source LLMs in terms of performance, licensing, and practical use.'
  end

  tmpdir = ENV['TMPDIR']
  tmpdir = '/tmp' if tmpdir.nil? || tmpdir.empty?
  out = File.join(tmpdir, 'perplexity-agent-test.json')

  uri = URI.parse('https://api.perplexity.ai/v1/agent')
  payload = JSON.generate({ 'preset' => 'fast-search', 'input' => prompt })

  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = (uri.scheme == 'https')

  request = Net::HTTP::Post.new(uri.request_uri)
  request['Authorization'] = "Bearer #{api_key}"
  request['Content-Type'] = 'application/json'
  request.body = payload

  response = http.request(request)
  code = response.code

  File.binwrite(out, response.body.to_s)

  puts "agent_http=#{code}"

  data = JSON.parse(File.read(out))
  raise 'Expected JSON object' unless data.is_a?(Hash)

  keys = data.keys.sort

  id = data['id']
  id = nil if id.nil? || id == false

  status = data['status']
  status = nil if status.nil? || status == false

  output = data['output']
  output = [] if output.nil? || output == false
  output_count = case output
                 when Array, Hash, String
                   output.length
                 else
                   raise "Cannot compute length for #{output.class}"
                 end

  error = data['error']
  error = nil if error.nil? || error == false

  summary = {
    'keys' => keys,
    'id' => id,
    'status' => status,
    'output_count' => output_count,
    'error' => error
  }

  puts JSON.pretty_generate(summary)
rescue StandardError => e
  warn e.message
  exit 1
end
