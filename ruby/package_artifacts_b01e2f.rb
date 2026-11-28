#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "578d0437d3376af21b8cb4cffb01499f9135aa093920f234f5e8c4cacc0e78ff", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "ruby"}
# package_artifacts.py — portiert nach ruby
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'fileutils'
require 'pathname'
require 'optparse'
require 'digest/sha2'
require 'zip'

ROOT = Pathname.new(__FILE__).realpath.parent.parent
PROJECT_ROOT = ROOT.parent
EXCLUDED_PARTS = Set.new(["__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"])

def add_tree(archive, source, prefix = "")
  source_path = Pathname.new(source)
  prefix_path = Pathname.new(prefix)
  
  source_path.glob("**/*").sort.each do |path|
    next unless path.file?
    next if (path.to_path.split(File::SEPARATOR) & EXCLUDED_PARTS.to_a).any?
    next if [".pyc", ".aar"].include?(path.extname)
    
    relative = path.relative_path_from(source_path)
    archive_path = (prefix_path + relative).to_path.gsub(File::SEPARATOR, "/")
    
    entry = Zip::Entry.new(archive, archive_path)
    entry.time = Time.new(1980, 1, 1, 0, 0, 0)
    entry.compression_method = Zip::CompressionMethod::DEFLATE
    
    # Set file permissions
    if path.basename.to_s == "gradlew"
      entry.fstype = 3  # Unix
      entry.external_file_attributes = (0100755 << 16)
    else
      entry.fstype = 3  # Unix
      entry.external_file_attributes = (0100644 << 16)
    end
    
    archive.get_output_stream(entry) do |io|
      io.write(path.read)
    end
  end
end

options = {}
OptionParser.new do |opts|
  opts.banner = "Usage: package_artifacts.rb [options]"
  opts.on("--output-dir DIR", "Output directory") do |v|
    options[:output_dir] = Pathname.new(v)
  end
  opts.on("--android-apk FILE", "Optional verified mockDebug or shazamDebug APK") do |v|
    options[:android_apk] = Pathname.new(v)
  end
  opts.on("--android-source DIR", "Verified Android source root") do |v|
    options[:android_source] = Pathname.new(v)
  end
  opts.on("--ios-source DIR", "Verified iOS source root") do |v|
    options[:ios_source] = Pathname.new(v)
  end
  opts.on("--native-shared-source DIR", "Shared native audio source root") do |v|
    options[:native_shared_source] = Pathname.new(v)
  end
end.parse!

# Set default values
options[:android_source] ||= PROJECT_ROOT / "mobile" / "android"
options[:ios_source] ||= PROJECT_ROOT / "mobile" / "ios"
options[:native_shared_source] ||= PROJECT_ROOT / "mobile" / "shared"

raise "--output-dir is required" unless options[:output_dir]

options[:output_dir].mkpath
output_dir = options[:output_dir].realpath

manifest = JSON.parse((ROOT / "browser-extension" / "manifest.json").read)
version = manifest["version"]
extension_zip = options[:output_dir] / "tiktok-live-companion-extension-#{version}.zip"
plugin_zip = options[:output_dir] / "tiktok-live-companion-plugin-#{version}.zip"
service_zip = options[:output_dir] / "tiktok-live-companion-service-#{version}.zip"
ios_source_zip = options[:output_dir] / "tiktok-live-companion-ios-#{version}-source.zip"
android_source_zip = options[:output_dir] / "tiktok-live-companion-android-#{version}-source.zip"
android_apk = options[:output_dir] / "tiktok-live-companion-android-#{version}.apk"
extension_dir = options[:output_dir] / "tiktok-live-companion-extension-#{version}"
checksum_file = options[:output_dir] / "tiktok-live-companion-#{version}-SHA256.txt"

resolved_extension_dir = extension_dir.realpath
raise "Refusing to package outside the requested output directory" if resolved_extension_dir.parent != output_dir

FileUtils.rm_rf(extension_dir) if extension_dir.exist?
FileUtils.cp_r(ROOT / "browser-extension", extension_dir)
FileUtils.cp_r(ROOT / "companion-service", extension_dir / "companion-service")

File.open(extension_dir / "Sprachdienst-reparieren.cmd", "w") do |f|
  f.write("@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n")
end

package_json_content = {
  "name" => "tiktok-live-companion-extension-package",
  "private" => true,
  "version" => version,
  "scripts" => {
    "setup" => "npm --prefix companion-service run setup --",
    "start" => "npm --prefix companion-service start",
    "test" => "npm --prefix companion-service test"
  }
}

File.open(extension_dir / "package.json", "w") do |f|
  f.write(JSON.pretty_generate(package_json_content) + "\n")
end

Zip::File.open(extension_zip.to_s, Zip::File::CREATE) do |archive|
  add_tree(archive, extension_dir.to_s)
end

Zip::File.open(plugin_zip.to_s, Zip::File::CREATE) do |archive|
  add_tree(archive, ROOT.to_s, "tiktok-live-companion")
end

Zip::File.open(service_zip.to_s, Zip::File::CREATE) do |archive|
  add_tree(archive, (ROOT / "companion-service").to_s)
end

ios_source = options[:ios_source].realpath
android_source = options[:android_source].realpath
raise "--ios-source and --android-source must point to existing source directories" unless ios_source.directory? && android_source.directory?

native_shared = options[:native_shared_source].realpath
raise "Shared native limiter source is required for both mobile source packages" unless (native_shared / "native" / "tlc_peak_limiter.h").file?

Zip::File.open(ios_source_zip.to_s, Zip::File::CREATE) do |archive|
  add_tree(archive, ios_source.to_s, "TikTokLiveCompanion-iOS")
  add_tree(archive, native_shared.to_s, "shared")
end

Zip::File.open(android_source_zip.to_s, Zip::File::CREATE) do |archive|
  add_tree(archive, android_source.to_s, "TikTokLiveCompanion-Android")
  add_tree(archive, native_shared.to_s, "shared")
end

if options[:android_apk]
  source_apk = options[:android_apk].realpath
  raise "--android-apk must point to an existing APK" unless source_apk.file? && source_apk.extname.downcase == ".apk"
  FileUtils.cp2(source_apk, android_apk) unless source_apk == android_apk.realpath
end

artifacts = [extension_zip, plugin_zip, service_zip, ios_source_zip, android_source_zip]
artifacts << android_apk if android_apk.exist?

checksums = []
artifacts.each do |artifact|
  digest = Digest::SHA256.file(artifact).hexdigest
  checksums << "#{digest}  #{artifact.basename}"
end

File.open(checksum_file, "w") do |f|
  f.write(checksums.join("\n") + "\n")
end

result = {
  "extension_dir" => extension_dir.realpath.to_s,
  "extension_zip" => extension_zip.realpath.to_s,
  "plugin_zip" => plugin_zip.realpath.to_s,
  "service_zip" => service_zip.realpath.to_s,
  "ios_source_zip" => ios_source_zip.realpath.to_s,
  "android_source_zip" => android_source_zip.realpath.to_s,
  "android_apk" => android_apk.exist? ? android_apk.realpath.to_s : nil,
  "checksum_file" => checksum_file.realpath.to_s,
  "version" => version
}

puts JSON.generate(result)
