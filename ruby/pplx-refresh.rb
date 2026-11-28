#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "d3e353092eb00963bd398ce7a27d550c8c8673b3cfece6491058c858985f160e", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "ruby"}
# pplx-refresh.sh — portiert nach ruby
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Refresh the codespace Perplexity session from a locally-exported cookie.
#
# Usage:
#   ./pplx-refresh.rb [cookie-file]
#
# cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
# __Secure-next-auth.session-token value (raw), or the whole Cookie header,
# or a JSON cookie export, into that file first.
#
# Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
#        -> trigger reinit -> verify authenticated.

require 'json'
require 'fileutils'

def die(msg)
  puts msg
  exit 1
end

here = File.dirname(__FILE__)
cfg = ENV['PERPLEXITY_CONFIG_DIR'] || File.join(Dir.home, '.perplexity-mcp')
profile = ENV['PERPLEXITY_PROFILE'] || 'codespace'
cookie_file = ARGV[0] || File.join(Dir.home, 'pplx-cookies.txt')

unless File.exist?(cookie_file) && !File.zero?(cookie_file)
  die "✗ Cookie file empty/missing: #{cookie_file}\n  Export __Secure-next-auth.session-token from your local browser\n  (DevTools → Application → Cookies → www.perplexity.ai) into that file."
end

# 1. ensure the extension daemon has a usable browser (idempotent)
system("bash", "#{here}/pplx-setup.sh") or die("✗ pplx-setup.sh failed")

# 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
lock = File.join(cfg, 'daemon.lock')
die("✗ no daemon.lock at #{lock} — is the extension running?") unless File.exist?(lock)

begin
  lock_data = JSON.parse(File.read(lock))
  pid = lock_data['pid']
rescue => e
  die("✗ Failed to parse daemon.lock: #{e.message}")
end

die("✗ daemon pid #{pid} not running") unless system("kill -0 #{pid} >/dev/null 2>&1")

pass = nil
File.open("/proc/#{pid}/environ", "rb") do |f|
  env_str = f.read.force_encoding('UTF-8').gsub("\0", "\n")
  pass = env_str.lines.find { |line| line.start_with?('PERPLEXITY_VAULT_PASSPHRASE=') }&.sub('PERPLEXITY_VAULT_PASSPHRASE=', '')
end

die("✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env") if pass.nil? || pass.empty?

# 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
dist = Dir.glob(File.join(Dir.home, '.npm/_npx', '**', 'perplexity-user-mcp/dist')).first

unless dist
  system('npx', '-y', 'perplexity-user-mcp', '--version', out: '/dev/null', err: '/dev/null')
  dist = Dir.glob(File.join(Dir.home, '.npm/_npx', '**', 'perplexity-user-mcp/dist')).first
end

# 4. inject
env_vars = {
  'PERPLEXITY_VAULT_PASSPHRASE' => pass,
  'PERPLEXITY_CONFIG_DIR' => cfg,
  'PERPLEXITY_PROFILE' => profile,
  'PPLX_DIST' => dist
}

cmd = ['node', "#{here}/pplx-inject.mjs", cookie_file]
result = system(env_vars, *cmd)
die("✗ injection failed") unless result

# 5. trigger daemon reinit
reinit_file = File.join(cfg, 'profiles', profile, '.reinit')
File.write(reinit_file, Time.now.to_i.to_s)
puts "→ reinit triggered, waiting for daemon..."

# 6. verify
stat_file = File.join(cfg, 'profiles', profile, 'daemon-status.json')
(1..20).each do |i|
  sleep 1.5
  begin
    status_data = JSON.parse(File.read(stat_file))
    auth = status_data['authenticated']
    tier = status_data['tier']
    if auth == true
      puts "✅ authenticated — tier: #{tier}"
      exit 0
    end
  rescue => e
    # ignore errors during polling
  end
end

puts "⚠️  not authenticated yet. Check: tail -20 #{cfg}/daemon.log"
exit 1
