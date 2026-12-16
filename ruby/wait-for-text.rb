#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "93a341195bd89f255d15eb5b368ced10595596b605ae4d312e6c54547237da66", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "ruby"}
# wait-for-text.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

require 'optparse'
require 'open3'

def usage
  puts <<~USAGE
    Usage: wait-for-text.rb -t target -p pattern [options]

    Poll a tmux pane for text and exit when found.

    Options:
      -t, --target    tmux target (session:window.pane), required
      -p, --pattern   regex pattern to look for, required
      -F, --fixed     treat pattern as a fixed string (grep -F)
      -T, --timeout   seconds to wait (integer, default: 15)
      -i, --interval  poll interval in seconds (default: 0.5)
      -l, --lines     number of history lines to inspect (integer, default: 1000)
      -h, --help      show this help
  USAGE
end

options = {
  target: nil,
  pattern: nil,
  fixed: false,
  timeout: 15,
  interval: 0.5,
  lines: 1000
}

parser = OptionParser.new do |opts|
  opts.banner = "Usage: wait-for-text.rb -t target -p pattern [options]"

  opts.on('-t', '--target TARGET', 'tmux target (session:window.pane), required') do |v|
    options[:target] = v
  end

  opts.on('-p', '--pattern PATTERN', 'regex pattern to look for, required') do |v|
    options[:pattern] = v
  end

  opts.on('-F', '--fixed', 'treat pattern as a fixed string (grep -F)') do
    options[:fixed] = true
  end

  opts.on('-T', '--timeout TIMEOUT', Integer, 'seconds to wait (integer, default: 15)') do |v|
    options[:timeout] = v
  end

  opts.on('-i', '--interval INTERVAL', Float, 'poll interval in seconds (default: 0.5)') do |v|
    options[:interval] = v
  end

  opts.on('-l', '--lines LINES', Integer, 'number of history lines to inspect (integer, default: 1000)') do |v|
    options[:lines] = v
  end

  opts.on('-h', '--help', 'show this help') do
    usage
    exit 0
  end
end

begin
  parser.parse!
rescue OptionParser::InvalidOption => e
  warn "Error: #{e.message}"
  usage
  exit 1
end

if options[:target].nil? || options[:pattern].nil?
  warn "target and pattern are required"
  usage
  exit 1
end

if options[:timeout] < 0
  warn "timeout must be a non-negative integer number of seconds"
  exit 1
end

if options[:lines] < 0
  warn "lines must be a non-negative integer"
  exit 1
end

# Check if tmux is available
begin
  Open3.capture3("tmux", "--version")
rescue Errno::ENOENT
  warn "tmux not found in PATH"
  exit 1
end

grep_flag = options[:fixed] ? "-F" : "-E"
start_epoch = Time.now.to_i
deadline = start_epoch + options[:timeout]

loop do
  # Capture pane text with tmux
  cmd = [
    "tmux", "capture-pane", "-p", "-J", "-t", options[:target],
    "-S", "-#{options[:lines]}"
  ]
  
  stdout_str, stderr_str, status = Open3.capture3(*cmd)
  
  # If tmux command fails, stdout_str might be empty, but we continue anyway
  pane_text = stdout_str || ""

  # Check for pattern
  if options[:fixed]
    # Use fixed string matching
    found = pane_text.include?(options[:pattern])
  else
    # Use regex matching
    found = pane_text.match?(options[:pattern])
  end

  if found
    exit 0
  end

  now = Time.now.to_i
  if now >= deadline
    warn "Timed out after #{options[:timeout]}s waiting for pattern: #{options[:pattern]}"
    warn "Last #{options[:lines]} lines from #{options[:target]}:"
    warn pane_text
    exit 1
  end

  sleep options[:interval]
end
