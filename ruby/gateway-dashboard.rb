#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8e8458b36cc30d9b91780b0ce2d52d35f6457c21137aa70c3e1e75ad573008c2", "source_sha256": "ea0eb33b2baa2fe609d171d70b4b6f712df52229f647c3ac02833fc01d629d35", "target_language": "ruby"}
# gateway-dashboard.html — portiert nach ruby
# Quelle: html, OpenClaw@main:examples/gateway-dashboard.html
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Erzeugt das Gateway-Dashboard als HTML-Datei.
# Aufruf: ruby gateway-dashboard.rb [ausgabedatei]
# Ohne Argument wird "gateway-dashboard.html" geschrieben.

VOID_ELEMENTS = %w[meta link br hr img input source area base col embed param track wbr].freeze

SCRIPT = <<~'JS'
  const GATEWAY_URL = window.OPENCLAW_URL || "http://localhost:8080";

  async function pollStatus() {
    try {
      const res = await fetch(`${GATEWAY_URL}/health`);
      const ok = res.ok;
      document.getElementById("cluster-status").textContent = ok ? "Online" : "Degraded";
      document.getElementById("cluster-status").className = `badge ${ok ? "ok" : "warn"}`;
      document.querySelectorAll(".status-dot").forEach(d => d.className = `status-dot ${ok ? "green" : "red"}`);
    } catch {
      document.getElementById("cluster-status").textContent = "Offline";
      document.getElementById("cluster-status").className = "badge error";
    }
  }

  pollStatus();
  setInterval(pollStatus, 5000);
JS

def esc(value)
  value.to_s
       .gsub("&", "&amp;")
       .gsub("<", "&lt;")
       .gsub(">", "&gt;")
       .gsub('"', "&quot;")
end

def render_attrs(attrs)
  return "" if attrs.nil? || attrs.empty?

  attrs.map { |key, value| value.nil? ? " #{key}" : " #{key}=\"#{esc(value)}\"" }.join
end

# Knoten des Dokumentbaums: Name, Attribute, Kinder (String, Array oder nil).
def el(name, attrs = {}, children = nil, raw: false, inline: false)
  { name: name, attrs: attrs, children: children, raw: raw, inline: inline }
end

def render(node, depth = 0)
  pad = "  " * depth
  name = node[:name]
  opening = "<#{name}#{render_attrs(node[:attrs])}>"

  return "#{pad}#{opening}\n" if VOID_ELEMENTS.include?(name)

  children = node[:children]

  if children.nil?
    "#{pad}#{opening}</#{name}>\n"
  elsif node[:raw]
    body = children.to_s.each_line.map do |line|
      line.chomp.empty? ? "\n" : "#{"  " * (depth + 1)}#{line}"
    end.join
    "#{pad}#{opening}\n#{body}#{pad}</#{name}>\n"
  elsif children.is_a?(String)
    "#{pad}#{opening}#{esc(children)}</#{name}>\n"
  elsif node[:inline]
    inner = children.map { |child| render(child, 0).strip }.join
    "#{pad}#{opening}#{inner}</#{name}>\n"
  else
    inner = children.map { |child| render(child, depth + 1) }.join
    "#{pad}#{opening}\n#{inner}#{pad}</#{name}>\n"
  end
end

def build_document
  gateways = [
    { id: "gw1", title: "Gateway 1", endpoint: "gateway1.openclaw.internal" },
    { id: "gw2", title: "Gateway 2", endpoint: "gateway2.openclaw.internal" }
  ]

  cards = gateways.map do |gw|
    el("div", { "class" => "card", "id" => gw[:id] }, [
         el("h2", {}, gw[:title]),
         el("p", { "class" => "endpoint" }, gw[:endpoint]),
         el("div", { "class" => "status-dot" })
       ])
  end

  header = el("header", {}, [
               el("h1", {}, "OpenClaw Cluster"),
               el("span", { "id" => "cluster-status", "class" => "badge" }, "Checking...")
             ])

  grid = el("section", { "class" => "grid" }, cards)

  metrics = el("section", { "class" => "metrics" }, [
                el("h2", {}, "Node Metrics"),
                el("table", {}, [
                     el("thead", {}, [
                          el("tr", {}, %w[Node Latency Requests Status].map { |h| el("th", {}, h) },
                             inline: true)
                        ]),
                     el("tbody", { "id" => "metrics-body" }, [
                          el("tr", {}, [
                               el("td", { "colspan" => "4" }, "Loading...")
                             ], inline: true)
                        ])
                   ])
              ])

  main = el("main", {}, [grid, metrics])

  head = el("head", {}, [
             el("meta", { "charset" => "UTF-8" }),
             el("meta", { "name" => "viewport", "content" => "width=device-width, initial-scale=1.0" }),
             el("title", {}, "OpenClaw — Gateway Dashboard"),
             el("link", { "rel" => "stylesheet", "href" => "gateway-styles.css" })
           ])

  body = el("body", {}, [
             header,
             main,
             el("script", {}, SCRIPT, raw: true)
           ])

  el("html", { "lang" => "en" }, [head, body])
end

output_path = ARGV[0] || "gateway-dashboard.html"

document = +"<!DOCTYPE html>\n"
document << render(build_document)

File.open(output_path, "w:UTF-8") { |file| file.write(document) }
