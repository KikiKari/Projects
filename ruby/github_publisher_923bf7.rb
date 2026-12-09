#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "798176c9cdc104b023f99dcea5015dd2d1ec2c3afca11d10d2739267859e40a6", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "ruby"}
# github_publisher.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'base64'
require 'digest'
require 'json'
require 'net/http'
require 'net/https'
require 'open-uri'
require 'pathname'
require 'tempfile'
require 'uri'
require 'fileutils'

LANGUAGES = %w[perl5 powershell perl6 tcl javascript ruby python lua shell go java c cpp php fsharp css].freeze

def flush_observer_outbox(state, save)
  pending = state.setdefault("observer_commit_outbox", [])
  raise ArgumentError, "invalid observer outbox" unless pending.is_a?(Array)
  return true if pending.empty?

  module_path = Pathname.new(__dir__).realpath.parent.parent.parent.parent.join("work/abstractions-observer/observation_queue.rb")
  return false unless module_path.exist?

  begin
    load module_path.to_s
    while pending.any?
      AbstractionsObservationQueue.enqueue("KikiKari/OpenClaw", pending.shift, "gateway1-abstractions")
      save.call(state)
    end
    true
  rescue StandardError
    false
  end
end

def remember_publication(response, state, save)
  commit = response.is_a?(Hash) ? response["commit"] : nil
  sha = commit.is_a?(Hash) ? commit["sha"] : nil
  raise ArgumentError, "missing publication commit" unless sha.is_a?(String) && sha.match?(/\A[0-9a-f]{40}\z/)

  pending = state.setdefault("observer_commit_outbox", [])
  pending << sha unless pending.include?(sha)
  save.call(state)
  flush_observer_outbox(state, save)
end

def reconcile_uncertain(state, save, headers, opener)
  pending = state.setdefault("observer_uncertain_publications", {})
  raise ArgumentError, "invalid uncertain publications" unless pending.is_a?(Hash)

  base = "https://api.github.com/repos/KikiKari/OpenClaw/"
  pending.keys.each do |name|
    digest = pending[name]
    begin
      query = URI.encode_www_form({ sha: "gateway1-abstractions", path: name, per_page: 1 })
      url = URI(base + "commits?" + query)
      request = Net::HTTP::Get.new(url.path)
      headers.each { |k, v| request[k] = v }
      response = opener.call(url, request)
      commits = JSON.parse(response.body)

      next if commits.empty?

      sha = commits.dig(0, "sha") || ""
      next unless sha.match?(/\A[0-9a-f]{40}\z/)

      url = URI(base + "contents/" + URI.encode_www_form_component(name, Regexp.new("[^#{URI::PATTERN::UNRESERVED}]")) + "?ref=" + sha)
      request = Net::HTTP::Get.new(url.path)
      headers.each { |k, v| request[k] = v }
      response = opener.call(url, request)
      item = JSON.parse(response.body)

      next unless item["encoding"] == "base64"

      data = Base64.decode64(item["content"] || "")
      next unless Digest::SHA256.hexdigest(data) == digest

      remember_publication({ "commit" => { "sha" => sha } }, state, save)
      pending.delete(name)
      save.call(state)
    rescue StandardError
      next
    end
  end
end

def mark_uncertain(name, digest, state, save)
  markers = state.setdefault("observer_uncertain_publications", {})
  raise ArgumentError, "previous publication result remains unknown" if markers.key?(name) && markers[name] != digest
  markers[name] = digest
  save.call(state)
end

def clear_uncertain(name, state, save)
  state.setdefault("observer_uncertain_publications", {}).delete(name)
  save.call(state)
end

def synchronize_checkout(root, remote: "https://github.com/KikiKari/OpenClaw.git", branch: "gateway1-abstractions")
  root = Pathname.new(root).realpath
  Tempfile.create("abstractions-snapshot-") do |tmp|
    snapshot = Pathname.new(tmp.path).join("repo")
    system("git", "clone", "--quiet", "--depth=1", "--single-branch", "--branch", branch, "--", remote, snapshot.to_s, out: File::NULL, err: File::NULL) || raise(StandardError, "git clone failed")
    revision = `git -C #{snapshot} rev-parse HEAD`.strip
    counts = {}
    LANGUAGES.each do |language|
      source = snapshot.join(language)
      target = root.join(language)
      raise ArgumentError, "language directory is a symlink" if source.symlink? || target.symlink?
      raise ArgumentError, "invalid remote language directory" if source.exist? && !source.directory?

      target.mkpath
      known = target.children
                  .select { |p| p.file? && !p.symlink? }
                  .map { |p| Digest::SHA256.hexdigest(p.read_bytes) }
                  .to_set

      files = source.directory? ? source.children.select { |p| p.file? && !p.symlink? } : []
      raise ArgumentError, "invalid remote abstraction" if files.any? { |p| p.symlink? || !p.file? }

      counts[language] = files.length
      files.each do |item|
        data = item.read_bytes
        digest = Digest::SHA256.hexdigest(data)
        next if known.include?(digest)

        destination = target.join(item.basename)
        if destination.exist? || destination.symlink?
          destination = target.join("#{item.basename('.#{item.extname}')}__pool_#{digest}#{item.extname}")
        end

        begin
          destination.open("xb") { |f| f.write(data) }
        rescue Errno::EEXIST
          raise ArgumentError, "local abstraction conflict" if destination.symlink? || !destination.file? || destination.read_bytes != data
        end
        known.add(digest)
      end
    end
    [revision, counts]
  end
end

def update_status_counts(path, revision, counts)
  text = File.read(path, encoding: "UTF-8")
  rows = [
    "## Bestand",
    "",
    "GitHub-Stand: `#{revision}`",
    "",
    "| Zielsprache | Dateien |",
    "|---|---:|"
  ]
  rows.concat(LANGUAGES.map { |lang| "| #{lang} | #{counts[lang]} |" })
  rows.concat([
    "| **gesamt** | **#{counts.values.sum}** |",
    "",
    ""
  ])

  updated, count = text.subn(/(?m)^## Bestand\n.*?(?=^## (?:Geladene )?Quellen\n)/m) do
    rows.join("\n")
  end

  raise ArgumentError, "status inventory section missing" unless count == 1
  File.write(path, updated, encoding: "UTF-8")
end

def queue_artifact(state, root, path)
  root = Pathname.new(root).realpath
  path = Pathname.new(path)
  raise ArgumentError, "artifact must not be a symlink" if path.symlink?

  relative = path.realpath.relative_path_from(root)
  if relative.to_s != 'STATUS.md' && (relative.to_s.split('/').first.nil? || !LANGUAGES.include?(relative.to_s.split('/').first))
    raise ArgumentError, "artifact is outside a language directory"
  end

  state.setdefault("ausstehende_veroeffentlichungen", {})[relative.to_s] = Digest::SHA256.hexdigest(path.read_bytes)
end

def publish_pending(root, state, save, token, opener: ->(url, request) { Net::HTTP.start(url.host, url.port, use_ssl: url.scheme == 'https') { |http| http.request(request) } }, sync: nil)
  flush_observer_outbox(state, save)
  pending = state.fetch("ausstehende_veroeffentlichungen", {})
  raise ArgumentError, "invalid publication queue" unless pending.is_a?(Hash)

  return true if pending.empty? && sync.nil? && state.fetch("observer_uncertain_publications", {}).empty?

  return false if token.nil? || token.strip.empty?

  root = Pathname.new(root).realpath
  headers = {
    "Authorization" => "Bearer #{token.strip}",
    "Accept" => "application/vnd.github+json",
    "X-GitHub-Api-Version" => "2022-11-28",
    "User-Agent" => "abstractions-manager"
  }

  reconcile_uncertain(state, save, headers, opener)

  success = true
  entries = pending.sort_by { |name, _| name == 'STATUS.md' ? 0 : 1 }
  synced = false

  entries.each do |name, expected|
    begin
      path = root.join(name)
      raise ArgumentError, "invalid queued path" if path.symlink? || path.realpath.relative_path_from(root).to_s != name

      data = path.read_bytes
      raise ArgumentError, "queued artifact changed" unless Digest::SHA256.hexdigest(data) == expected

      if name == 'STATUS.md' && sync
        raise ArgumentError, "artifact publication incomplete" unless success
        revision, counts = sync.call(root)
        synced = true
        update_status_counts(path, revision, counts)
        data = path.read_bytes
        expected = Digest::SHA256.hexdigest(data)
        pending[name] = expected
        save.call(state)
      end

      endpoint = "https://api.github.com/repos/KikiKari/OpenClaw/contents/" + URI.encode_www_form_component(name, Regexp.new("[^#{URI::PATTERN::UNRESERVED}]"))
      url = URI(endpoint + "?ref=gateway1-abstractions")
      request = Net::HTTP::Get.new(url.path)
      headers.each { |k, v| request[k] = v }
      response = opener.call(url, request)
      existing = JSON.parse(response.body)

      same = ->(existing) do
        existing.is_a?(Hash) &&
          existing["encoding"] == "base64" &&
          Base64.decode64(existing["content"] || "") == data
      end

      if name == 'STATUS.md' && existing && !same.call(existing)
        sha = existing["sha"]
        raise ArgumentError, "missing remote status version" unless sha.is_a?(String) && !sha.empty?

        body = {
          message: 'Update abstraction status',
          branch: 'gateway1-abstractions',
          content: Base64.encode64(data).gsub("\n", ''),
          sha: sha
        }.to_json
        request = Net::HTTP::Put.new(url.path)
        headers.each { |k, v| request[k] = v }
        request.body = body
        mark_uncertain(name, expected, state, save)
        response = opener.call(url, request)
        receipt = JSON.parse(response.body)
        remember_publication(receipt, state, save)
        clear_uncertain(name, state, save)
      elsif existing && !same.call(existing)
        candidate = Pathname.new(name)
        alternate = (candidate.dirname.join("#{candidate.basename('.#{candidate.extname}')}_#{expected[0,12]}#{candidate.extname}")).to_s
        url = URI("https://api.github.com/repos/KikiKari/OpenClaw/contents/" + URI.encode_www_form_component(alternate, Regexp.new("[^#{URI::PATTERN::UNRESERVED}]")) + "?ref=gateway1-abstractions")
        request = Net::HTTP::Get.new(url.path)
        headers.each { |k, v| request[k] = v }
        response = opener.call(url, request)
        existing = JSON.parse(response.body)
        raise ArgumentError, "remote artifact conflict" if existing && !same.call(existing)
      end

      if existing.nil?
        body = {
          message: 'Publish script abstraction',
          branch: 'gateway1-abstractions',
          content: Base64.encode64(data).gsub("\n", '')
        }.to_json
        url = URI(endpoint)
        request = Net::HTTP::Put.new(url.path)
        headers.each { |k, v| request[k] = v }
        request.body = body
        mark_uncertain(name, expected, state, save)
        response = opener.call(url, request)
        receipt = JSON.parse(response.body)
        remember_publication(receipt, state, save)
        clear_uncertain(name, state, save)
      end

      pending.delete(name)
      save.call(state)
    rescue StandardError
      success = false
    end
  end

  if sync && !synced
    begin
      sync.call(root)
    rescue StandardError
      success = false
    end
  end

  success
end
