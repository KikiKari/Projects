#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c3a2c280949f284273f9b82b0c3f602677d2e25c7095382279c80bbabb8b8e59", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "ruby"}
# tavily_search.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
# auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

require "json"
require "net/http"
require "optparse"
require "uri"

def search(
  query,
  api_key,
  search_depth: "basic",
  topic: "general",
  max_results: 5,
  include_answer: true,
  include_raw_content: false,
  include_images: false,
  include_domains: nil,
  exclude_domains: nil
)
  unless api_key && !api_key.empty?
    return {
      "error" => "Tavily API key required. Get one at https://tavily.com",
      "setup_instructions" => "Set TAVILY_API_KEY environment variable or pass --api-key"
    }
  end

  begin
    # Build search parameters.
    search_params = {
      "api_key" => api_key,
      "query" => query,
      "search_depth" => search_depth,
      "topic" => topic,
      "max_results" => max_results,
      "include_answer" => include_answer,
      "include_raw_content" => include_raw_content,
      "include_images" => include_images
    }

    search_params["include_domains"] = include_domains if include_domains && !include_domains.empty?
    search_params["exclude_domains"] = exclude_domains if exclude_domains && !exclude_domains.empty?

    uri = URI("https://api.tavily.com/search")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = "application/json"
    request.body = JSON.generate(search_params)

    http_response = http.request(request)
    unless http_response.is_a?(Net::HTTPSuccess)
      raise "Tavily API request failed (#{http_response.code}): #{http_response.body}"
    end

    response = JSON.parse(http_response.body)

    {
      "success" => true,
      "query" => query,
      "answer" => response["answer"],
      "results" => response.fetch("results", []),
      "images" => response.fetch("images", []),
      "response_time" => response["response_time"],
      "usage" => response.fetch("usage", {})
    }
  rescue StandardError => e
    {
      "error" => e.message,
      "query" => query
    }
  end
end

def main
  options = {
    depth: "basic",
    topic: "general",
    max_results: 5,
    include_answer: true,
    include_raw_content: false,
    include_images: false
  }

  parser = OptionParser.new do |opts|
    opts.banner = "Usage: #{File.basename($PROGRAM_NAME)} QUERY [options]"
    opts.separator ""
    opts.separator "Tavily AI Search - Optimized search for LLMs"
    opts.separator ""
    opts.separator "Options:"

    opts.on("--api-key KEY", "Tavily API key (or set TAVILY_API_KEY env var)") do |value|
      options[:api_key] = value
    end

    opts.on("--depth DEPTH", %w[basic advanced], "Search depth: 'basic' (fast) or 'advanced' (comprehensive)") do |value|
      options[:depth] = value
    end

    opts.on("--topic TOPIC", %w[general news], "Search topic: 'general' or 'news' (current events)") do |value|
      options[:topic] = value
    end

    opts.on("--max-results N", Integer, "Maximum number of results (1-10)") do |value|
      options[:max_results] = value
    end

    opts.on("--no-answer", "Exclude AI-generated answer summary") do
      options[:include_answer] = false
    end

    opts.on("--raw-content", "Include raw HTML content of sources") do
      options[:include_raw_content] = true
    end

    opts.on("--images", "Include relevant images in results") do
      options[:include_images] = true
    end

    opts.on("--include-domains DOMAINS", Array, "List of domains to specifically include") do |value|
      options[:include_domains] = value
    end

    opts.on("--exclude-domains DOMAINS", Array, "List of domains to exclude") do |value|
      options[:exclude_domains] = value
    end

    opts.on("--json", "Output raw JSON response") do
      options[:json] = true
    end

    opts.on("-h", "--help", "Show this help message") do
      puts opts
      puts
      puts "Examples:"
      puts "  # Basic search"
      puts "  #{File.basename($PROGRAM_NAME)} \"What is quantum computing?\""
      puts
      puts "  # Advanced search with more results"
      puts "  #{File.basename($PROGRAM_NAME)} \"Climate change solutions\" --depth advanced --max-results 10"
      puts
      puts "  # News-focused search"
      puts "  #{File.basename($PROGRAM_NAME)} \"AI developments\" --topic news"
      puts
      puts "  # Domain filtering"
      puts "  #{File.basename($PROGRAM_NAME)} \"Python tutorials\" --include-domains python.org --exclude-domains w3schools.com"
      puts
      puts "  # Include images in results"
      puts "  #{File.basename($PROGRAM_NAME)} \"Eiffel Tower\" --images"
      puts
      puts "Environment Variables:"
      puts "  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)"
      exit 0
    end
  end

  # Convert domain lists into comma-separated values for OptionParser's Array option.
  argv = ARGV.dup
  normalized_argv = []
  index = 0
  while index < argv.length
    if %w[--include-domains --exclude-domains].include?(argv[index])
      flag = argv[index]
      index += 1
      domains = []
      while index < argv.length && !argv[index].start_with?("--")
        domains << argv[index]
        index += 1
      end
      if domains.empty?
        warn "Option #{flag} requires at least one domain"
        warn parser
        exit 2
      end
      normalized_argv << "#{flag}=#{domains.join(",")}"
    else
      normalized_argv << argv[index]
      index += 1
    end
  end

  begin
    parser.parse!(normalized_argv)
  rescue OptionParser::ParseError => e
    warn e.message
    warn parser
    exit 2
  end

  unless normalized_argv.length == 1
    warn(normalized_argv.empty? ? "missing query" : "unexpected arguments: #{normalized_argv.drop(1).join(" ")}")
    warn parser
    exit 2
  end

  query = normalized_argv[0]
  api_key = options[:api_key] || ENV["TAVILY_API_KEY"]

  result = search(
    query,
    api_key,
    search_depth: options[:depth],
    topic: options[:topic],
    max_results: options[:max_results],
    include_answer: options[:include_answer],
    include_raw_content: options[:include_raw_content],
    include_images: options[:include_images],
    include_domains: options[:include_domains],
    exclude_domains: options[:exclude_domains]
  )

  if options[:json]
    puts JSON.pretty_generate(result)
  else
    if result.key?("error")
      warn "Error: #{result["error"]}"
      warn "\nTo install: #{result["install_command"]}" if result.key?("install_command")
      warn "\nSetup: #{result["setup_instructions"]}" if result.key?("setup_instructions")
      exit 1
    end

    puts "Query: #{result["query"]}"
    puts "Response time: #{result.fetch("response_time", "N/A")}s"
    usage = result.fetch("usage", {})
    puts "Credits used: #{usage.fetch("credits", "N/A")}\n"

    if result["answer"]
      puts "=== AI ANSWER ==="
      puts result["answer"]
      puts
    end

    if result["results"] && !result["results"].empty?
      puts "=== RESULTS ==="
      result["results"].each_with_index do |item, index|
        puts "\n#{index + 1}. #{item.fetch("title", "No title")}"
        puts "   URL: #{item.fetch("url", "N/A")}"
        puts "   Score: #{format("%.3f", item.fetch("score", "N/A"))}"

        if item["content"] && !item["content"].empty?
          content = item["content"]
          content = "#{content[0, 200]}..." if content.length > 200
          puts "   #{content}"
        end
      end
    end

    if result["images"] && !result["images"].empty?
      puts "\n=== IMAGES (#{result["images"].length}) ==="
      result["images"].first(5).each do |image_url|
        puts "   #{image_url}"
      end
    end
  end
end

main if $PROGRAM_NAME == __FILE__
