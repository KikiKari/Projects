# abstraction-provenance: {"artifact_sha256": "8b0c56142d15e51a26bcd51a017919fd8fafabef4a0c2e178d05bfa64202df69", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "ruby"}
# model_phases.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'time'

PHASE_MODELS = {
  "external" => [
    "openrouter/deepseek/deepseek-v4.1-flash-1017",
    "openrouter/z-ai/glm-5.3",
    "openrouter/qwen/qwen3-coder-next",
    "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
    "openai/gpt-6-luna"
  ],
  "hybrid" => [
    "ollama/gemma4:12b", "ollama/qwen3.5:9b",
    "openai/gpt-6-luna",
    "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
    "openrouter/auto-code"
  ],
  "local" => [
    "ollama/mimo-v2.6:9b", "ollama/qwen3.5:9b", "ollama/gemma4:12b",
    "ollama/qwen3.5:4b", "ollama/gemma4:e4b"
  ]
}.freeze

def models_for_phase(phase, override = nil)
  raise ArgumentError, "unknown translation phase" unless PHASE_MODELS.key?(phase)
  override ? [override] : PHASE_MODELS[phase].dup
end

def next_phase(node_state, cycle_end, now)
  # Return the next eligible phase for a node within a single cycle.
  #
  # The caller persists node_state and only records a phase after its pass has
  # finished. Unknown in-flight attempts are reconciled by the transport, not
  # by this scheduler.
  return nil if now >= cycle_end
  return "external" unless node_state["external_finished"]
  return "hybrid" unless node_state["hybrid_finished"]
  "local"
end

def finish_phase(node_state, phase)
  # Mark an external or hybrid pass complete, including terminal failure.
  case phase
  when "external"
    node_state["external_finished"] = true
  when "hybrid"
    raise ArgumentError, "external phase has not finished" unless node_state["external_finished"]
    node_state["hybrid_finished"] = true
  when "local"
    # nothing to do
  else
    raise ArgumentError, "unknown translation phase"
  end
end

def can_retry_failed(entry, phase, now = nil)
  return false unless entry.is_a?(Hash) && entry["status"] == "failed"
  job = entry["job"]
  return false unless job.is_a?(Hash)
  old = job["model_phase"]
  return true if (old == "external" && phase == "hybrid") || (old == "hybrid" && phase == "local")
  failed_at = entry["failed_at"]
  retryable_capacity = entry["failure_reason"] == "worker_capacity"
  return false unless old == phase && (phase == "local" || retryable_capacity)
  return false unless failed_at.is_a?(Numeric) && !failed_at.is_a?(TrueClass) && !failed_at.is_a?(FalseClass)
  current_time = now || Time.now.to_f
  (current_time - failed_at) >= 300
end

def run_gateway_cycle(state, nodes, local_nodes, run_pass, save, clock: Time.method(:now), sleep: method(:sleep), duration: 6 * 60 * 60, pending_collection: 'auftraege', priority: nil)
  # Run resumable per-node passes, then local passes within the cycle.
  #
  # A pass callback returns counters plus optional `node_nicht_verfuegbar`
  # and `zeitfenster_abgelaufen` flags. Completed translations and attempt
  # identities remain owned by the manager/transport, not this scheduler.
  raise ArgumentError, 'cycle duration must be positive' if duration <= 0
  now = clock.call
  cycle = state['modellzyklus']
  if !cycle.is_a?(Hash) || now >= (cycle['ende'] || 0)
    cycle = {
      'start' => now,
      'ende' => now + duration,
      'nodes' => nodes.uniq,
      'status' => {}
    }
    cycle['prioritaet'] = priority if priority
    state['modellzyklus'] = cycle
    save.call(state)
  end
  totals = { 'erzeugt' => 0, 'uebersprungen' => 0, 'verworfen' => 0, 'dateien' => 0 }
  unassigned = 0
  add = lambda do |result|
    totals.each_key do |key|
      totals[key] += result[key].to_i
    end
    unassigned += result['nicht_zugeordnet'].to_i
  end
  finish = lambda do
    unresolved = 0
    state[pending_collection].each_value do |entry|
      next unless entry.is_a?(Hash) && entry['job'].is_a?(Hash)
      job = entry['job']
      next unless job['model_cycle'] == cycle['start']
      next if entry['status'] == 'completed' && entry['accepted']
      unresolved += 1
    end
    unfinished_nodes = cycle['nodes'].count do |node|
      cycle['status'][node].nil? || !cycle['status'][node].values_at('external_finished', 'hybrid_finished').all?
    end
    totals['verworfen'] = unassigned + unresolved + unfinished_nodes
    totals
  end

  while clock.call < cycle['ende']
    %w[external hybrid].each do |phase|
      cycle['nodes'].each do |node|
        break if clock.call >= cycle['ende']
        node_state = cycle['status'].setdefault(node, {})
        next if node_state["#{phase}_finished"]
        next if phase == 'hybrid' && !node_state['external_finished']
        result = run_pass.call(node, phase, cycle['ende'])
        add.call(result)
        return finish.call if result['zeitfenster_abgelaufen']
        unless result['node_nicht_verfuegbar'] || result['gestartet'].to_i <= 0
          finish_phase(node_state, phase)
          save.call(state)
        end
      end
    end
    progress = 0
    failed = false
    cycle['nodes'].each do |node|
      break if clock.call >= cycle['ende']
      next unless local_nodes.include?(node) && cycle['status'][node]['hybrid_finished']
      result = run_pass.call(node, 'local', cycle['ende'])
      add.call(result)
      progress += result['erzeugt'].to_i
      failed = true if result['verworfen'].to_i > 0 || result['node_nicht_verfuegbar']
      return finish.call if result['zeitfenster_abgelaufen']
    end
    if progress == 0
      pending = state[pending_collection].any? do |entry|
        entry.is_a?(Hash) &&
          entry['status'] == 'failed' &&
          entry['job'].is_a?(Hash) &&
          %w[external hybrid local].include?(entry['job']['model_phase']) &&
          entry['failed_at'].is_a?(Numeric) &&
          !entry['failed_at'].is_a?(TrueClass) &&
          !entry['failed_at'].is_a?(FalseClass) &&
          entry['failed_at'] >= cycle['start']
      end
      # A missing node is retained as unfinished, but must not hold the
      # manager lock for hours when no runnable work remains.
      break unless failed || pending
      remaining = cycle['ende'] - clock.call
      break if remaining <= 0
      sleep.call([300, remaining].min)
    end
  end
  finish.call
end
