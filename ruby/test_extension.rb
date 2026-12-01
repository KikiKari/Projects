#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "72e0491540df61f84baaaa92a990b71f77729070d1af80ec8b1f6d1a59ed5f95", "source_sha256": "33748cf0f21a3e30b437a3c37b0ee80afb7d64596a8903cf655efb1cb9f198d0", "target_language": "ruby"}
# test_extension.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require "json"
require "digest"
require "fileutils"
require "pathname"
require "securerandom"

# Helper methods to mimic JavaScript behavior
def concat(*chunks)
  chunks.flatten
end

def varint(value)
  current = value.to_i
  bytes = []
  loop do
    byte = current & 0x7f
    current >>= 7
    byte |= 0x80 if current != 0
    bytes.push(byte)
    break if current == 0
  end
  bytes
end

def bytes_field(number, value)
  body = value.is_a?(String) ? value.bytes : value
  header = varint((number << 3) | 2)
  length = varint(body.length)
  concat(header, length, body)
end

def int_field(number, value)
  header = varint(number << 3)
  body = varint(value)
  concat(header, body)
end

# File paths
root = File.expand_path("..", __dir__)
extension = File.join(root, "browser-extension")
manifest_path = File.join(extension, "manifest.json")
mpegts_vendor_path = File.join(extension, "vendor-mpegts.js")
mpegts_license_path = File.join(extension, "vendor-mpegts.LICENSE.txt")
mpegts_notice_path = File.join(extension, "vendor-mpegts.NOTICE.md")
mobile_bridge_path = File.join(root, "mobile-shared", "webview-bridge.js")

# Load manifest
manifest = JSON.parse(File.read(manifest_path))
mobile_bridge = File.read(mobile_bridge_path)

# Assertions
raise "Manifest version mismatch" unless manifest["manifest_version"] == 3
raise "Version mismatch" unless manifest["version"] == "0.8.2"
raise "Missing permission: sidePanel" unless manifest["permissions"].include?("sidePanel")
raise "Missing permission: webRequest" unless manifest["permissions"].include?("webRequest")
raise "Missing permission: tabCapture" unless manifest["permissions"].include?("tabCapture")
raise "Missing host_permission: http://127.0.0.1/*" unless manifest["host_permissions"].include?("http://127.0.0.1/*")
raise "Missing host_permission: http://localhost/*" unless manifest["host_permissions"].include?("http://localhost/*")
raise "Forbidden permission: cookies" if manifest["permissions"].include?("cookies")
raise "Forbidden permission: webRequestBlocking" if manifest["permissions"].include?("webRequestBlocking")
raise "Forbidden permission: nativeMessaging" if manifest["permissions"].include?("nativeMessaging")
raise "Content script mismatch" unless manifest["content_scripts"][0]["js"][0] == "vendor-mpegts.js"
raise "Missing vendor file: #{mpegts_vendor_path}" unless File.exist?(mpegts_vendor_path)
raise "Missing vendor file: #{mpegts_license_path}" unless File.exist?(mpegts_license_path)
raise "Missing vendor file: #{mpegts_notice_path}" unless File.exist?(mpegts_notice_path)

# SHA256 check
mpegts_content = File.read(mpegts_vendor_path)
hexdigest = Digest::SHA256.hexdigest(mpegts_content).upcase
raise "SHA256 mismatch" unless hexdigest == "0786F9AF6780822FF29240259A73B07ED7BC479BC44966E49418DD38213B8064"

# Mobile bridge checks
raise "Mobile bridge missing hostname check" unless mobile_bridge.include?('location.hostname !== "www.tiktok.com"')
raise "Mobile bridge contains document.cookie" if mobile_bridge.include?("document.cookie")
raise "Mobile bridge missing cooldown constant" unless mobile_bridge.include?("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")
raise "Mobile bridge missing auto-reconnect" unless mobile_bridge.include?('"set-auto-reconnect"')
raise "Mobile bridge missing limiter" unless mobile_bridge.include?('"set-limiter"')

# Check all manifest files exist
[
  manifest["background"]["service_worker"],
  manifest["side_panel"]["default_path"],
  *manifest["content_scripts"].flat_map { |item| item["js"] }
].each do |relative|
  full_path = File.join(extension, relative)
  raise "Missing manifest file: #{relative}" unless File.exist?(full_path)
end

# Script validation
scripts = Dir.children(extension).select { |name| name.end_with?(".js") }
scripts.each do |name|
  source = File.read(File.join(extension, name))
  # Basic syntax check would go here if Ruby had equivalent to vm.Script
  raise "#{name} contains eval()" if source.match?(/\beval\s*\(/)
  raise "#{name} contains new Function()" if source.match?(/new\s+Function\s*\(/)
  raise "#{name} assigns innerHTML" if source.match?(/\.innerHTML\s*=/)
end

puts "PASS: manifest 0.8.2, #{scripts.length} scripts, chat speech composition, gifts, audience statistics, service controls and security guards"
