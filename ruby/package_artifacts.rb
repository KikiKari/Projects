#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "417277e64dad42ba404485471c1d1444f9c1d17a55907b8f7098b628f0f7bcff", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "ruby"}
# package_artifacts.py — portiert nach ruby
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'fileutils'
require 'pathname'
require 'digest'
require 'optparse'
require 'zip'

ROOT = File.expand_path(File.join(File.dirname(__FILE__), '..', '..'))
PROJECT_ROOT = File.expand_path(File.dirname(__FILE__))
EXCLUDED_PARTS = Set.new(["__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"])

def add_tree(archive, source, prefix = "")
  Dir.glob(File.join(source, "**", "*"), File::FNM_DOTMATCH).sort.each do |path|
    next unless File.file?(path)
    next if EXCLUDED_PARTS.any? { |part| path.include?(part) }
    next if File.extname(path) == ".pyc" || File.extname(path) == ".aar"

    relative_path = Pathname.new(path).relative_path_from(Pathname.new(source)).to_s
    archive_path = File.join(prefix, relative_path).gsub(File::SEPARATOR, '/')

    entry = Zip::Entry.new(archive, archive_path)
    entry.time = Time.new(1980, 1, 1)
    entry.gp_flags |= 0x08 # Use maximum compression
    entry.external_file_attributes = (File.basename(path) == "gradlew" ? 0100755 : 0100644) << 16

    archive.get_output_stream(entry) do |io|
      io.write(File.binread(path))
    end
  end
end

options = {}
OptionParser.new do |opts|
  opts.banner = "Usage: package_artifacts.rb [options]"
  opts.on("--output-dir DIR", "Output directory") do |dir|
    options[:output_dir] = dir
  end
  opts.on("--android-apk APK", "Optional verified mockDebug or shazamDebug APK") do |apk|
    options[:android_apk] = apk
  end
  opts.on("--android-source DIR", "Verified Android source root") do |dir|
    options[:android_source] = dir
  end
  opts.on("--ios-source DIR", "Verified iOS source root") do |dir|
    options[:ios_source] = dir
  end
  opts.on("--native-shared-source DIR", "Shared native audio source root") do |dir|
    options[:native_shared_source] = dir
  end
end.parse!

raise ArgumentError, "--output-dir is required" unless options[:output_dir]

output_dir = Pathname.new(options[:output_dir]).expand_path
output_dir.mkpath

manifest_path = File.join(ROOT, "browser-extension", "manifest.json")
manifest = JSON.parse(File.read(manifest_path, encoding: 'utf-8'))
version = manifest["version"]

extension_zip = File.join(output_dir, "tiktok-live-companion-extension-#{version}.zip")
plugin_zip = File.join(output_dir, "tiktok-live-companion-plugin-#{version}.zip")
service_zip = File.join(output_dir, "tiktok-live-companion-service-#{version}.zip")
ios_source_zip = File.join(output_dir, "tiktok-live-companion-ios-#{version}-source.zip")
android_source_zip = File.join(output_dir, "tiktok-live-companion-android-#{version}-source.zip")
android_apk = File.join(output_dir, "tiktok-live-companion-android-#{version}.apk")
extension_dir = File.join(output_dir, "tiktok-live-companion-extension-#{version}")
checksum_file = File.join(output_dir, "tiktok-live-companion-#{version}-SHA256.txt")

extension_dir_path = Pathname.new(extension_dir).expand_path
raise "Refusing to package outside the requested output directory" if extension_dir_path.parent != output_dir

FileUtils.rm_rf(extension_dir) if Dir.exist?(extension_dir)
FileUtils.cp_r(File.join(ROOT, "browser-extension"), extension_dir)
FileUtils.cp_r(File.join(ROOT, "companion-service"), File.join(extension_dir, "companion-service"))

File.write(
  File.join(extension_dir, "Sprachdienst-reparieren.cmd"),
  "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n"
)

package_json = {
  "name" => "tiktok-live-companion-extension-package",
  "private" => true,
  "version" => version,
  "scripts" => {
    "setup" => "npm --prefix companion-service run setup --",
    "start" => "npm --prefix companion-service start",
    "test" => "npm --prefix companion-service test"
  }
}
File.write(File.join(extension_dir, "package.json"), JSON.pretty_generate(package_json) + "\n")

Zip::File.open(extension_zip, Zip::File::CREATE) do |archive|
  add_tree(archive, extension_dir)
end

Zip::File.open(plugin_zip, Zip::File::CREATE) do |archive|
  add_tree(archive, ROOT, "tiktok-live-companion")
end

Zip::File.open(service_zip, Zip::File::CREATE) do |archive|
  add_tree(archive, File.join(ROOT, "companion-service"))
end

ios_source = Pathname.new(options[:ios_source] || File.join(PROJECT_ROOT, "mobile", "ios")).expand_path
android_source = Pathname.new(options[:android_source] || File.join(PROJECT_ROOT, "mobile", "android")).expand_path
raise "--ios-source and --android-source must point to existing source directories" unless ios_source.directory? && android_source.directory?

native_shared = Pathname.new(options[:native_shared_source] || File.join(PROJECT_ROOT, "mobile", "shared")).expand_path
raise "Shared native limiter source is required for both mobile source packages" unless (native_shared + "native" + "tlc_peak_limiter.h").file?

Zip::File.open(ios_source_zip, Zip::File::CREATE) do |archive|
  add_tree(archive, ios_source.to_s, "TikTokLiveCompanion-iOS")
  add_tree(archive, native_shared.to_s, "shared")
end

Zip::File.open(android_source_zip, Zip::File::CREATE) do |archive|
  add_tree(archive, android_source.to_s, "TikTokLiveCompanion-Android")
  add_tree(archive, native_shared.to_s, "shared")
end

if options[:android_apk]
  source_apk = Pathname.new(options[:android_apk]).expand_path
  raise "--android-apk must point to an existing APK" unless source_apk.file? && source_apk.extname.downcase == ".apk"
  
  unless source_apk.to_s == Pathname.new(android_apk).expand_path.to_s
    FileUtils.cp(source_apk, android_apk)
  end
end

artifacts = [extension_zip, plugin_zip, service_zip, ios_source_zip, android_source_zip]
artifacts << android_apk if File.exist?(android_apk)

checksums = []
artifacts.each do |artifact|
  digest = Digest::SHA256.file(artifact).hexdigest
  checksums << "#{digest}  #{File.basename(artifact)}"
end
File.write(checksum_file, checksums.join("\n") + "\n")

result = {
  "extension_dir" => extension_dir_path.to_s,
  "extension_zip" => Pathname.new(extension_zip).expand_path.to_s,
  "plugin_zip" => Pathname.new(plugin_zip).expand_path.to_s,
  "service_zip" => Pathname.new(service_zip).expand_path.to_s,
  "ios_source_zip" => Pathname.new(ios_source_zip).expand_path.to_s,
  "android_source_zip" => Pathname.new(android_source_zip).expand_path.to_s,
  "android_apk" => File.exist?(android_apk) ? Pathname.new(android_apk).expand_path.to_s : nil,
  "checksum_file" => Pathname.new(checksum_file).expand_path.to_s,
  "version" => version
}

puts JSON.generate(result)
