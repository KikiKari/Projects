#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "1e0b9c1d1700b243cadafe8c454039b51f7ca3695acf538709d6ea8570a851ab", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "ruby"}
# visual-qa.mjs — portiert nach ruby
# Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Visual-QA-Tool der Sandbox — rendert eine laufende Seite in echten Browsern
# bei mehreren Auflösungen und legt Screenshots ab, damit Claude das Ergebnis
# SELBST betrachten kann, bevor es weiterverwendet wird.
#
# Warum echtes Chrome: Der Playwright-Bundle-Chromium hat keine proprietären
# Codecs (H.264/AAC) → Videos bleiben schwarz. Google Chrome Stable
# (channel/executablePath) dekodiert die MP4-Hero-Videos korrekt.
#
# Nutzung:
#   xvfb-run -a ruby scripts/visual-qa.rb [URL] [--engines chrome,firefox,webkit]
#     [--out <dir>] [--click "<aria-name>"] [--wait <ms>] [--full]
#
# Auflösungen: Desktop 1920x1080 & 1366x768, Laptop 1440x900,
#              Tablet 1024x768, Mobile 390x844 (iPhone-Klasse).

require "fileutils"
require "json"
require "optparse"
require "shellwords"

# Playwright-Ruby-Bindings
require "playwright"

CHROME_PATHS = %w[
  /usr/bin/google-chrome-stable
  /usr/bin/google-chrome
].freeze

RESOLUTIONS = [
  { name: "desktop-1920", width: 1920, height: 1080 },
  { name: "desktop-1366", width: 1366, height: 768 },
  { name: "laptop-1440", width: 1440, height: 900 },
  { name: "tablet-1024", width: 1024, height: 768 },
  { name: "mobile-390", width: 390, height: 844 },
].freeze

def launch(engine, proxy: nil)
  case engine
  when "chrome"
    executable_path = CHROME_PATHS.first
    args = [
      "--autoplay-policy=no-user-gesture-required",
      "--no-sandbox",
    ]
    args << "--ssl-version-max=tls1.2" if proxy
    Playwright::Chromium.launch(
      executable_path: executable_path,
      proxy: proxy ? { server: proxy, bypass: "localhost,127.0.0.1,::1" } : nil,
      args: args
    )
  when "firefox"
    Playwright::Firefox.launch
  when "webkit"
    Playwright::WebKit.launch
  else
    raise "Unbekannte Engine: #{engine}"
  end
end

# Argumente parsen
options = {
  out: "/tmp/visual-qa",
  wait: 3500,
  click: nil,
  full: false,
  engines: "chrome"
}

ARGV.options do |opts|
  opts.on("--engines LIST", Array) { |v| options[:engines] = v.join(",") }
  opts.on("--out DIR") { |v| options[:out] = v }
  opts.on("--wait MS") { |v| options[:wait] = v.to_i }
  opts.on("--click NAME") { |v| options[:click] = v }
  opts.on("--full") { |v| options[:full] = true }
  opts.on("--help") { puts opts; exit }
  opts.parse!
end

URL = ARGV[0] || "http://localhost:3000"
OUT = options[:out]
WAIT = options[:wait]
CLICK = options[:click]
FULL = options[:full]
ENGINES = options[:engines].split(",").map(&:strip)

FileUtils.mkdir_p(OUT)

manifest = []

Playwright.create do |pw|
  ENGINES.each do |engine|
    browser = nil
    begin
      proxy = ENV["HTTPS_PROXY"] || ENV["https_proxy"]
      browser = launch(engine, proxy: proxy)
    rescue => e
      warn "[#{engine}] Start fehlgeschlagen: #{e.message}"
      next
    end

    RESOLUTIONS.each do |res|
      ctx = browser.new_context(
        viewport: { width: res[:width], height: res[:height] },
        device_scale_factor: 1
      )
      page = ctx.new_page
      begin
        page.goto(URL, wait_until: "networkidle", timeout: 60_000)
        page.wait_for_timeout(WAIT)

        if CLICK
          begin
            button = page.get_by_role("button", name: CLICK).first
            button.click(timeout: 8_000)
            page.wait_for_timeout(2_000)
          rescue => e
            warn "[#{engine}/#{res[:name]}] Klick '#{CLICK}' fehlgeschlagen: #{e.message}"
          end
        end

        file = File.join(OUT, "#{engine}-#{res[:name]}.png")
        page.screenshot(path: file, full_page: FULL)
        phase = page.locator("[data-pond-phase]").get_attribute("data-pond-phase") rescue nil
        manifest << { engine: engine, res: res[:name], file: file, phase: phase }
        puts "OK  #{engine.ljust(8)} #{res[:name].ljust(13)} phase=#{phase || "-"}  #{file}"
      rescue => e
        warn "ERR #{engine}/#{res[:name]}: #{e.message}"
      ensure
        ctx.close
      end
    end

    browser.close if browser
  end
end

puts "\n#{manifest.length} Screenshots in #{OUT}"
