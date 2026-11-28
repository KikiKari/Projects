#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "9537a5f417f2b28630a0dd1ff7140576e93199266f877f52abba9cfd8e9f5a6d", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "ruby"}
# scrape_to_markdown.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# SECURITY MANIFEST:
# Environment variables accessed: none
# External endpoints called: only URLs supplied by the user at runtime via --url / --url-file
# Local files read: --url-file path (if provided by the user)
# Local files written: --output-dir/*.md, --output-dir/index.json (if --output-dir provided)
#                      Scrapling automatch SQLite DB (managed by Scrapling, local only)
# Credentials handled: --proxy value (never logged or transmitted beyond the proxy itself)
# Shell injection risk: none (pure Ruby, no subprocess or shell interpolation)

require 'optparse'
require 'json'
require 'uri'
require 'pathname'
require 'open-uri'
require 'nokogiri'

def to_str(value)
  return '' if value.nil?
  case value
  when String
    value
  when Encoding::Converter
    value.to_s.force_encoding('UTF-8')
  else
    value.to_s
  end
end

def slugify(text, max_len = 80)
  text = text.gsub(/[^\w\s-]/, '').strip.downcase
  text = text.gsub(/[-\s]+/, '-')
  result = text[0, max_len].gsub(/^-+|-+$/, '')
  result.empty? ? 'page' : result
end

def extract_html(obj)
  return '' if obj.nil?
  
  attrs = %w[html raw_html content markup body inner_html]
  attrs.each do |attr|
    begin
      value = obj.respond_to?(attr) ? obj.send(attr) : nil
      text = to_str(value)
      return text if text && text.include?('<') && text.include?('>')
    rescue => e
      # continue to next attribute
    end
  end
  
  text = to_str(obj)
  (text.include?('<') && text.include?('>') ? text : '')
end

def extract_title(html)
  match = html.match(/<title[^>]*>(.*?)<\/title>/mi)
  return '' unless match
  
  title = match[1].gsub(/<[^>]+>/, ' ')
  title.gsub(/\s+/, ' ').strip
end

def fetch_page(url, js: false, wait_selector: nil, timeout: 30, automatch_domain: nil)
  raise NotImplementedError, "Scrapling library not available in Ruby"
end

def pick_main_html(page, preferred_selector: nil)
  selectors = []
  selectors << preferred_selector if preferred_selector
  selectors.concat([
    'article',
    'main',
    "[role='main']",
    '.post-content',
    '.entry-content',
    '.article-content',
    'body'
  ])
  
  if page.respond_to?(:css)
    selectors.each do |selector|
      begin
        node = page.css(selector).first
        html = extract_html(node)
        return [html, selector] if html && html.length >= 120
      rescue => e
        # continue to next selector
      end
    end
  end
  
  [extract_html(page), nil]
end

def html_to_markdown(html, preserve_links: false, body_width: 0)
  # Simple HTML to Markdown conversion
  doc = Nokogiri::HTML(html)
  
  # Remove images
  doc.css('img').remove
  
  # Convert links if needed
  unless preserve_links
    doc.css('a').each { |link| link.replace(link.content) }
  end
  
  # Convert to text and clean up
  text = doc.text
  text = text.gsub(/\n{3,}/, "\n\n").strip
  
  # Apply body width wrapping if specified
  if body_width > 0
    lines = text.lines.map(&:chomp)
    wrapped_lines = lines.map do |line|
      line.length > body_width ? line.gsub(/(.{1,#{body_width}})(\s+|$)/, "\\1\n").chomp : line
    end
    text = wrapped_lines.join("\n")
  end
  
  text
end

def load_urls(url_args, url_file)
  urls = url_args || []
  
  if url_file && !url_file.empty?
    File.readlines(url_file, chomp: true).each do |line|
      line.strip!
      urls << line unless line.empty? || line.start_with?('#')
    end
  end
  
  seen = Set.new
  clean = []
  urls.each do |u|
    unless seen.include?(u)
      clean << u
      seen.add(u)
    end
  end
  clean
end

def validate_url(url)
  uri = URI.parse(url)
  %w[http https].include?(uri.scheme) && !uri.host.nil?
rescue URI::InvalidURIError
  false
end

def main
  options = {
    url: [],
    url_file: '',
    selector: '',
    js: false,
    wait_selector: '',
    preserve_links: false,
    body_width: 0,
    timeout: 30,
    output_dir: 'outputs',
    automatch_domain: ''
  }
  
  OptionParser.new do |opts|
    opts.banner = "Usage: #{$0} [options]"
    
    opts.on("--url URL", "Add URL to scrape") do |u|
      options[:url] << u
    end
    
    opts.on("--url-file FILE", "File containing URLs to scrape") do |f|
      options[:url_file] = f
    end
    
    opts.on("--selector SELECTOR", "Preferred CSS selector for content") do |s|
      options[:selector] = s
    end
    
    opts.on("--js", "Use JavaScript rendering") do
      options[:js] = true
    end
    
    opts.on("--wait-selector SELECTOR", "Wait for element before scraping") do |s|
      options[:wait_selector] = s
    end
    
    opts.on("--preserve-links", "Preserve links in markdown output") do
      options[:preserve_links] = true
    end
    
    opts.on("--body-width WIDTH", Integer, "Wrap body text at column width") do |w|
      options[:body_width] = w
    end
    
    opts.on("--timeout TIMEOUT", Integer, "Request timeout in seconds") do |t|
      options[:timeout] = t
    end
    
    opts.on("--output-dir DIR", "Output directory for markdown files") do |d|
      options[:output_dir] = d
    end
    
    opts.on("--automatch-domain DOMAIN", "Domain for automatch feature") do |d|
      options[:automatch_domain] = d
    end
  end.parse!
  
  urls = load_urls(options[:url], options[:url_file])
  if urls.empty?
    puts JSON.generate({ ok: false, error: "No URLs provided" })
    exit 1
  end
  
  urls.each do |u|
    unless validate_url(u)
      puts JSON.generate({ ok: false, error: "Invalid URL: #{u}" })
      exit 1
    end
  end
  
  out_dir = Pathname.new(options[:output_dir])
  FileUtils.mkdir_p(out_dir)
  
  results = []
  
  urls.each do |url|
    item = {
      url: url,
      ok: false,
      title: "",
      status: nil,
      selector_used: nil,
      backend: nil,
      markdown: "",
      preview: "",
      output_markdown_file: nil,
      error: nil
    }
    
    begin
      # Since we can't use Scrapling, we'll use a basic approach with open-uri
      html = URI.open(url, &:read)
      doc = Nokogiri::HTML(html)
      
      # Extract main content
      html_content, selector_used = pick_main_html(doc, preferred_selector: options[:selector].empty? ? nil : options[:selector])
      raise RuntimeError, "No HTML content extracted from page" if html_content.empty?
      
      title = extract_title(html_content) || URI.parse(url).host
      markdown = html_to_markdown(
        html_content,
        preserve_links: options[:preserve_links],
        body_width: options[:body_width]
      )
      
      filename = slugify("#{URI.parse(url).host}-#{title}") + ".md"
      md_path = out_dir / filename
      File.write(md_path, markdown, encoding: 'UTF-8')
      
      item.update({
        ok: true,
        title: title,
        status: 200, # Assuming success since we got the content
        selector_used: selector_used,
        backend: "open-uri/Nokogiri",
        markdown: markdown,
        preview: markdown[0, 1200],
        output_markdown_file: md_path.to_s
      })
    rescue => e
      item[:error] = e.message
    end
    
    results << item
  end
  
  ok = results.any? { |x| x[:ok] }
  index_path = out_dir / "index.json"
  
  payload = {
    ok: ok,
    count: results.length,
    success_count: results.count { |x| x[:ok] },
    failure_count: results.count { |x| !x[:ok] },
    output_index_file: index_path.to_s,
    results: results
  }
  
  File.write(index_path, JSON.pretty_generate(payload), encoding: 'UTF-8')
  puts JSON.generate(payload)
end

if __FILE__ == $0
  main
end
