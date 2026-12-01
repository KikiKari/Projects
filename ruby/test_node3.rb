#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2d02c952bcdc68972040972dd4554727bf31b8094c5a55e54438a78e98522ae2", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "ruby"}
# test_node3.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
# auch in: OpenClaw@gateway2:scripts/test_node3.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Test Node 3 Connection
ENV['OPENCLAW_ALLOW_INSECURE_PRIVATE_WS'] = '1'
puts "Starting node connection test..."

# Execute the command with a 15 second timeout
begin
  result = Timeout.timeout(15) do
    system("/usr/local/bin/openclaw node run --host 152.53.145.65 --port 18789")
  end
rescue Timeout::Error
  puts "Command timed out after 15 seconds"
  exit 124 # Standard timeout exit code
end

puts "Exit code: #{$?.exitstatus}"
