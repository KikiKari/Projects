#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "282c92b99fcf1815eda121345c6f06d6608149b7e2d004e9d84856a90e8f5a58", "source_sha256": "502dcda47466a4ab74da59badbe4b12c4782ed031c43d5038f8bd8534373cd35", "target_language": "ruby"}
# model_usage.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/model-usage/scripts/model_usage.py
# auch in: OpenClaw@gateway2:skills/model-usage/scripts/model_usage.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'json'
require 'optparse'
require 'open3'
require 'date'

def eprint(msg)
  $stderr.puts(msg)
end

def run_codexbar_cost(provider)
  cmd = ['codexbar', 'cost', '--format', 'json', '--provider', provider]
  stdout, stderr, status = Open3.capture3(*cmd)
  unless status.success?
    raise "codexbar cost failed (exit #{status.exitstatus})."
  end
  payload = JSON.parse(stdout)
  unless payload.is_a?(Array)
    raise 'Expected codexbar cost JSON array.'
  end
  payload
rescue Errno::ENOENT
  raise 'codexbar not found on PATH. Install CodexBar CLI first.'
rescue JSON::ParserError => e
  raise "Failed to parse codexbar JSON output: #{e}"
end

def load_payload(input_path, provider)
  if input_path
    raw = if input_path == '-'
            $stdin.read
          else
            File.read(input_path, encoding: 'utf-8')
          end
    data = JSON.parse(raw)
  else
    data = run_codexbar_cost(provider)
  end

  if data.is_a?(Hash)
    return data
  end

  if data.is_a?(Array)
    entry = data.find { |e| e.is_a?(Hash) && e['provider'] == provider }
    return entry if entry
    raise "Provider '#{provider}' not found in codexbar payload."
  end

  raise 'Unsupported JSON input format.'
end

ModelCost = Struct.new(:model, :cost, keyword_init: true)

def parse_daily_entries(payload)
  daily = payload['daily']
  return [] unless daily.is_a?(Array)
  daily.select { |e| e.is_a?(Hash) }
end

def parse_date(value)
  Date.strptime(value, '%Y-%m-%d')
rescue ArgumentError
  nil
end

def filter_by_days(entries, days)
  return entries unless days
  cutoff = Date.today - (days - 1)
  entries.select do |entry|
    day = entry['date']
    next false unless day.is_a?(String)
    parsed = parse_date(day)
    parsed && parsed >= cutoff
  end
end

def aggregate_costs(entries)
  totals = Hash.new(0.0)
  entries.each do |entry|
    breakdowns = entry['modelBreakdowns']
    next unless breakdowns.is_a?(Array)
    breakdowns.each do |item|
      next unless item.is_a?(Hash)
      model = item['modelName']
      cost = item['cost']
      next unless model.is_a?(String) && cost.is_a?(Numeric)
      totals[model] += cost.to_f
    end
  end
  totals
end

def pick_current_model(entries)
  return [nil, nil] if entries.empty?
  sorted = entries.sort_by { |e| e['date'] || '' }
  sorted.reverse_each do |entry|
    breakdowns = entry['modelBreakdowns']
    if breakdowns.is_a?(Array) && !breakdowns.empty?
      scored = breakdowns.filter_map do |item|
        next unless item.is_a?(Hash)
        model = item['modelName']
        cost = item['cost']
        next unless model.is_a?(String) && cost.is_a?(Numeric)
        ModelCost.new(model: model, cost: cost.to_f)
      end
      if scored.any?
        scored.sort_by! { |m| -m.cost }
        return [scored.first.model, entry['date'].is_a?(String) ? entry['date'] : nil]
      end
    end
    models_used = entry['modelsUsed']
    if models_used.is_a?(Array) && !models_used.empty?
      last = models_used.last
      return [last, entry['date'].is_a?(String) ? entry['date'] : nil] if last.is_a?(String)
    end
  end
  [nil, nil]
end

def usd(value)
  return '—' if value.nil?
  format('$%.2f', value).gsub(/(\d)(?=(\d{3})+(?!\d))/, '\\1,')
end

def latest_day_cost(entries, model)
  return [nil, nil] if entries.empty?
  sorted = entries.sort_by { |e| e['date'] || '' }
  sorted.reverse_each do |entry|
    breakdowns = entry['modelBreakdowns']
    next unless breakdowns.is_a?(Array)
    breakdowns.each do |item|
      next unless item.is_a?(Hash)
      next unless item['modelName'] == model
      cost = item['cost'].is_a?(Numeric) ? item['cost'].to_f : nil
      day = entry['date'].is_a?(String) ? entry['date'] : nil
      return [day, cost]
    end
  end
  [nil, nil]
end

def render_text_current(provider, model, latest_date, total_cost, latest_cost, latest_cost_date, entry_count)
  lines = [
    "Provider: #{provider}",
    "Current model: #{model}"
  ]
  lines << "Latest model date: #{latest_date}" if latest_date
  lines << "Total cost (rows): #{usd(total_cost)}"
  lines << "Latest day cost: #{usd(latest_cost)} (#{latest_cost_date})" if latest_cost_date
  lines << "Daily rows: #{entry_count}"
  lines.join("\n")
end

def render_text_all(provider, totals)
  lines = [
    "Provider: #{provider}",
    "Models:"
  ]
  totals.sort_by { |_, c| -c }.each do |model, cost|
    lines << "- #{model}: #{usd(cost)}"
  end
  lines.join("\n")
end

def build_json_current(provider, model, latest_date, total_cost, latest_cost, latest_cost_date, entry_count)
  {
    provider: provider,
    mode: 'current',
    model: model,
    latestModelDate: latest_date,
    totalCostUSD: total_cost,
    latestDayCostUSD: latest_cost,
    latestDayCostDate: latest_cost_date,
    dailyRowCount: entry_count
  }
end

def build_json_all(provider, totals)
  {
    provider: provider,
    mode: 'all',
    models: totals.sort_by { |_, c| -c }.map { |model, cost| { model: model, totalCostUSD: cost } }
  }
end

def main
  options = {
    provider: 'codex',
    mode: 'current',
    model: nil,
    input: nil,
    days: nil,
    format: 'text',
    pretty: false
  }

  OptionParser.new do |opts|
    opts.banner = 'Usage: model_usage [options]'
    opts.on('--provider PROVIDER', ['codex', 'claude'], 'Provider (codex, claude)') { |v| options[:provider] = v }
    opts.on('--mode MODE', ['current', 'all'], 'Mode (current, all)') { |v| options[:mode] = v }
    opts.on('--model MODEL', 'Explicit model name') { |v| options[:model] = v }
    opts.on('--input PATH', 'Path to codexbar cost JSON (or - for stdin)') { |v| options[:input] = v }
    opts.on('--days N', Integer, 'Limit to last N days') { |v| options[:days] = v }
    opts.on('--format FORMAT', ['text', 'json'], 'Output format (text, json)') { |v| options[:format] = v }
    opts.on('--pretty', 'Pretty-print JSON output') { options[:pretty] = true }
    opts.on('-h', '--help', 'Show help') { puts opts; exit }
  end.parse!

  begin
    payload = load_payload(options[:input], options[:provider])
  rescue => e
    eprint(e.message)
    return 1
  end

  entries = parse_daily_entries(payload)
  entries = filter_by_days(entries, options[:days])

  if options[:mode] == 'current'
    model = options[:model]
    latest_date = nil
    unless model
      model, latest_date = pick_current_model(entries)
    end
    unless model
      eprint('No model data found in codexbar cost payload.')
      return 2
    end
    totals = aggregate_costs(entries)
    total_cost = totals[model]
    latest_cost_date, latest_cost = latest_day_cost(entries, model)

    if options[:format] == 'json'
      payload_out = build_json_current(
        provider: options[:provider],
        model: model,
        latest_date: latest_date,
        total_cost: total_cost,
        latest_cost: latest_cost,
        latest_cost_date: latest_cost_date,
        entry_count: entries.size
      )
      indent = options[:pretty] ? 2 : nil
      puts JSON.generate(payload_out, indent: indent)
    else
      puts render_text_current(
        provider: options[:provider],
        model: model,
        latest_date: latest_date,
        total_cost: total_cost,
        latest_cost: latest_cost,
        latest_cost_date: latest_cost_date,
        entry_count: entries.size
      )
    end
    return 0
  end

  totals = aggregate_costs(entries)
  if totals.empty?
    eprint('No model breakdowns found in codexbar cost payload.')
    return 2
  end

  if options[:format] == 'json'
    payload_out = build_json_all(provider: options[:provider], totals: totals)
    indent = options[:pretty] ? 2 : nil
    puts JSON.generate(payload_out, indent: indent)
  else
    puts render_text_all(provider: options[:provider], totals: totals)
  end
  0
end

exit(main)
