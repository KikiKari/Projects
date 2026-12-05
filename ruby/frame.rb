#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "317efa9a8023094b82368659d8b4ad9e6d60fc1ea45db3fe0fad9310b11cfd68", "source_sha256": "b339455e9e618c836ccf2e3732e4fec9897f079730d8814eadb716e2459df453", "target_language": "ruby"}
# frame.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:skills/video-frames/scripts/frame.sh
# auch in: OpenClaw@gateway2:skills/video-frames/scripts/frame.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

require 'fileutils'

def usage
  $stderr.write <<~EOF
    Usage:
      frame.sh <video-file> [--time HH:MM:SS] [--index N] --out /path/to/frame.jpg

    Examples:
      frame.sh video.mp4 --out /tmp/frame.jpg
      frame.sh video.mp4 --time 00:00:10 --out /tmp/frame-10s.jpg
      frame.sh video.mp4 --index 0 --out /tmp/frame0.png
  EOF
  exit 2
end

if ARGV.empty? || ARGV[0] == "" || ARGV[0] == "-h" || ARGV[0] == "--help"
  usage
end

input = ARGV.shift

time = ""
index = ""
out = ""

def shift_args(n)
  exit 1 if ARGV.length < n
  ARGV.shift(n)
end

while ARGV.length > 0
  case ARGV[0]
  when "--time"
    time = ARGV[1] || ""
    shift_args(2)
  when "--index"
    index = ARGV[1] || ""
    shift_args(2)
  when "--out"
    out = ARGV[1] || ""
    shift_args(2)
  else
    $stderr.puts "Unknown arg: #{ARGV[0]}"
    usage
  end
end

unless File.file?(input)
  $stderr.puts "File not found: #{input}"
  exit 1
end

if out == ""
  $stderr.puts "Missing --out"
  usage
end

FileUtils.mkdir_p(File.dirname(out))

cmd = nil
if index != ""
  cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
         "-i", input,
         "-vf", "select=eq(n\\,#{index})",
         "-vframes", "1",
         out]
elsif time != ""
  cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
         "-ss", time,
         "-i", input,
         "-frames:v", "1",
         out]
else
  cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
         "-i", input,
         "-vf", "select=eq(n\\,0)",
         "-vframes", "1",
         out]
end

unless system(*cmd)
  status = $? ? $?.exitstatus : 127
  exit status
end

puts out
