#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "1cc1eb5187165324e77930d29f0ccb8f86ac16fcc496b7df4b67744cfc00322d", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "ruby"}
# verify-downloads.py — portiert nach ruby
# Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'net/http'
require 'optparse'
require 'uri'
require 'zlib'

class ZipArchive
  def initialize(data)
    @data = data.b
    @entries = {}
    parse_directory
  end

  def test
    @entries.each_value do |entry|
      read_entry(entry)
    end
    nil
  end

  def read(name)
    entry = @entries[name]
    raise KeyError, "missing ZIP entry: #{name}" unless entry

    read_entry(entry)
  end

  private

  def u16(offset)
    value = @data.byteslice(offset, 2)
    raise RuntimeError, 'Corrupt archive' unless value && value.bytesize == 2

    value.unpack1('v')
  end

  def u32(offset)
    value = @data.byteslice(offset, 4)
    raise RuntimeError, 'Corrupt archive' unless value && value.bytesize == 4

    value.unpack1('V')
  end

  def u64(offset)
    value = @data.byteslice(offset, 8)
    raise RuntimeError, 'Corrupt archive' unless value && value.bytesize == 8

    value.unpack1('Q<')
  end

  def parse_directory
    eocd_signature = "PK\x05\x06".b
    search_start = [@data.bytesize - 65_557, 0].max
    eocd_offset = @data.rindex(eocd_signature, @data.bytesize - 1)
    raise RuntimeError, 'Corrupt archive' unless eocd_offset && eocd_offset >= search_start

    entries_count = u16(eocd_offset + 10)
    directory_size = u32(eocd_offset + 12)
    directory_offset = u32(eocd_offset + 16)

    if entries_count == 0xffff || directory_size == 0xffff_ffff || directory_offset == 0xffff_ffff
      locator_offset = eocd_offset - 20
      raise RuntimeError, 'Corrupt archive' if locator_offset.negative? || u32(locator_offset) != 0x07064b50

      zip64_offset = u64(locator_offset + 8)
      raise RuntimeError, 'Corrupt archive' unless u32(zip64_offset) == 0x06064b50

      entries_count = u64(zip64_offset + 32)
      directory_size = u64(zip64_offset + 40)
      directory_offset = u64(zip64_offset + 48)
    end

    offset = directory_offset
    directory_end = directory_offset + directory_size

    entries_count.times do
      raise RuntimeError, 'Corrupt archive' unless offset + 46 <= directory_end
      raise RuntimeError, 'Corrupt archive' unless u32(offset) == 0x02014b50

      flags = u16(offset + 8)
      method = u16(offset + 10)
      crc = u32(offset + 16)
      compressed_size = u32(offset + 20)
      uncompressed_size = u32(offset + 24)
      name_length = u16(offset + 28)
      extra_length = u16(offset + 30)
      comment_length = u16(offset + 32)
      local_offset = u32(offset + 42)

      name_start = offset + 46
      extra_start = name_start + name_length
      next_offset = extra_start + extra_length + comment_length
      raise RuntimeError, 'Corrupt archive' if next_offset > directory_end

      name_bytes = @data.byteslice(name_start, name_length)
      extra = @data.byteslice(extra_start, extra_length)
      raise RuntimeError, 'Corrupt archive' unless name_bytes && extra

      zip64_values = zip64_extra_values(extra)
      value_index = 0
      if uncompressed_size == 0xffff_ffff
        uncompressed_size = zip64_values.fetch(value_index)
        value_index += 1
      end
      if compressed_size == 0xffff_ffff
        compressed_size = zip64_values.fetch(value_index)
        value_index += 1
      end
      if local_offset == 0xffff_ffff
        local_offset = zip64_values.fetch(value_index)
      end

      name = if (flags & 0x0800) != 0
               name_bytes.force_encoding(Encoding::UTF_8)
             else
               name_bytes.force_encoding(Encoding::IBM437).encode(Encoding::UTF_8)
             end

      @entries[name] = {
        flags: flags,
        method: method,
        crc: crc,
        compressed_size: compressed_size,
        uncompressed_size: uncompressed_size,
        local_offset: local_offset
      }
      offset = next_offset
    end
  end

  def zip64_extra_values(extra)
    offset = 0
    while offset + 4 <= extra.bytesize
      field_id = extra.byteslice(offset, 2).unpack1('v')
      length = extra.byteslice(offset + 2, 2).unpack1('v')
      field_start = offset + 4
      break if field_start + length > extra.bytesize

      if field_id == 0x0001
        field = extra.byteslice(field_start, length)
        return field.unpack('Q<*')
      end

      offset = field_start + length
    end
    []
  end

  def read_entry(entry)
    raise RuntimeError, 'Corrupt archive' if (entry[:flags] & 0x0001) != 0

    local_offset = entry[:local_offset]
    raise RuntimeError, 'Corrupt archive' unless u32(local_offset) == 0x04034b50

    name_length = u16(local_offset + 26)
    extra_length = u16(local_offset + 28)
    data_offset = local_offset + 30 + name_length + extra_length
    compressed = @data.byteslice(data_offset, entry[:compressed_size])
    raise RuntimeError, 'Corrupt archive' unless compressed && compressed.bytesize == entry[:compressed_size]

    contents = case entry[:method]
               when 0
                 compressed
               when 8
                 inflater = Zlib::Inflate.new(-Zlib::MAX_WBITS)
                 begin
                   inflater.inflate(compressed) + inflater.finish
                 ensure
                   inflater.close
                 end
               else
                 raise RuntimeError, 'Corrupt archive'
               end

    unless contents.bytesize == entry[:uncompressed_size] && Zlib.crc32(contents) == entry[:crc]
      raise RuntimeError, 'Corrupt archive'
    end

    contents
  end
end

def fetch_url(url, timeout: 30, redirects: 10)
  uri = URI.parse(url)

  loop do
    raise IOError, 'too many HTTP redirects' if redirects.negative?
    raise IOError, 'unsupported URL scheme' unless %w[http https].include?(uri.scheme)

    response = Net::HTTP.start(
      uri.host,
      uri.port,
      use_ssl: uri.scheme == 'https',
      open_timeout: timeout,
      read_timeout: timeout
    ) do |http|
      http.get(uri.request_uri)
    end

    case response
    when Net::HTTPRedirection
      location = response['location']
      raise IOError, 'redirect without a location' unless location

      uri = URI.join(uri.to_s, location)
      redirects -= 1
    else
      unless response.is_a?(Net::HTTPSuccess)
        raise IOError, "HTTP request failed: #{response.code} #{response.message}"
      end

      return response.body.b
    end
  end
end

options = {}
parser = OptionParser.new do |opts|
  opts.on('--base-url URL') { |value| options[:base_url] = value }
  opts.on('--report PATH') { |value| options[:report] = value }
end
parser.parse!

unless options[:base_url] && options[:report]
  warn parser
  exit 2
end

root = File.dirname(File.dirname(File.realpath(__FILE__)))
checksum_path = File.join(root, 'public/downloads/tiktok-live-companion-0.8.2-SHA256.txt')
results = []

File.read(checksum_path, encoding: 'UTF-8').each_line do |raw_line|
  line = raw_line.chomp
  parts = line.split('  ', 2)
  raise ArgumentError, 'invalid checksum line' unless parts.length == 2

  expected, name = parts
  url = options[:base_url].sub(%r{/+\z}, '') + '/downloads/' + name
  data = fetch_url(url)
  actual = Zlib::Digest::SHA256.hexdigest(data) if defined?(Zlib::Digest::SHA256)
  actual ||= require('digest').then { |digest| digest::SHA256.hexdigest(data) }

  committed_path = File.join(root, 'public/downloads', name)
  unless actual == expected && data == File.binread(committed_path)
    raise RuntimeError, 'HTTP artifact mismatch: ' + name
  end

  archive = ZipArchive.new(data)
  if archive.test
    raise RuntimeError, 'Corrupt archive: ' + name
  end

  if name.include?('-extension-')
    manifest = JSON.parse(archive.read('manifest.json'))
    raise RuntimeError, 'Wrong extension version' unless manifest['version'] == '0.8.2'

    %w[background.js content.js sidepanel.js sidepanel.html].each do |source|
      source_path = File.join(File.dirname(root), 'plugin-source/browser-extension', source)
      unless archive.read(source) == File.binread(source_path)
        raise RuntimeError, 'Extension source mismatch: ' + source
      end
    end
  end

  results << {
    'name' => name,
    'sha256' => actual,
    'bytes' => data.bytesize,
    'verified' => true
  }
end

report = JSON.pretty_generate(
  { 'base_url' => options[:base_url], 'artifacts' => results },
  indent: '  ',
  ascii_only: true
)
File.write(options[:report], report, encoding: 'UTF-8')
puts JSON.pretty_generate(results, indent: '  ', ascii_only: true)
