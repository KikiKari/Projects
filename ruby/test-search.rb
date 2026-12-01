#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "777e58c01a6719a8cd14e34501e6eee2c91be497e05c1ad96a5113d883609d9e", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "ruby"}
# test-search.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'net/http'
require 'uri'

abort 'PERPLEXITY_API_KEY is required' unless ENV['PERPLEXITY_API_KEY']

query = ARGV[0] || 'Perplexity API Platform'
max_results = (ENV['PERPLEXITY_MAX_RESULTS'] || '3').to_i
max_tokens_per_page = (ENV['PERPLEXITY_MAX_TOKENS_PER_PAGE'] || '256').to_i
out = "#{ENV['TMPDIR'] || '/tmp'}/perplexity-search-test.json"

payload = {
  query: query,
  max_results: max_results,
  max_tokens_per_page: max_tokens_per_page
}.to_json

uri = URI('https://api.perplexity.ai/search')
http = Net::HTTP.new(uri.host, uri.port)
http.use_ssl = true

request = Net::HTTP::Post.new(uri)
request['Authorization'] = "Bearer #{ENV['PERPLEXITY_API_KEY']}"
request['Content-Type'] = 'application/json'
request.body = payload

response = http.request(request)
File.write(out, response.body)

puts "search_http=#{response.code}"

data = JSON.parse(response.body)
result_array = data['results'] || data['data'] || []
first_result = result_array.first

output = {
  keys: data.keys,
  result_count: result_array.length,
  first: first_result
}

puts JSON.pretty_generate(output)
