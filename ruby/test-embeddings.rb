#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "4e53565a898915874c8b6e6e0f70c0a0983511723615639c674e82acc2fd179c", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "ruby"}
# test-embeddings.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'net/http'
require 'uri'
require 'tempfile'

# Ensure PERPLEXITY_API_KEY is set
ENV.fetch('PERPLEXITY_API_KEY') { raise "PERPLEXITY_API_KEY is required" }

# Create temporary file for output
out = Tempfile.new(['perplexity-embeddings-test', '.json'])
out.close

# Prepare payload
payload = {
  input: [
    "Scientists explore the universe driven by curiosity.",
    "Curiosity compels us to seek explanations, not just observations.",
    "Historical discoveries began with curious questions.",
    "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
    "Philosophy examines the nature of curiosity."
  ],
  model: "pplx-embed-v1-4b"
}.to_json

# Make HTTP request
uri = URI('https://api.perplexity.ai/v1/embeddings')
http = Net::HTTP.new(uri.host, uri.port)
http.use_ssl = true

request = Net::HTTP::Post.new(uri)
request['Authorization'] = "Bearer #{ENV['PERPLEXITY_API_KEY']}"
request['Content-Type'] = 'application/json'
request.body = payload

response = http.request(request)

# Write response to file
File.write(out.path, response.body)

# Output results
puts "embeddings_http=#{response.code}"

# Parse and process response
data = JSON.parse(File.read(out.path))
result = {
  keys: data.keys,
  model: data['model'] || nil,
  item_count: (data['data'] || []).length,
  first_dim: ((data['data'] || [])[0] || {})['embedding']&.length || 0,
  error: data['error'] || nil
}
puts result.to_json
