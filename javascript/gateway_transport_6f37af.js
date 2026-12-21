#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "32ee35f83d9ac5f136fe8030f5779360843594e3218f86c2aad7c433749fd41d", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "javascript"}
// gateway_transport.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

'use strict';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { performance } = require('node:perf_hooks');
const { randomUUID } = require('node:crypto');
const { can_retry_failed } = require('./model_phases');

class TransportUnresolved extends Error {
  constructor(message) {
    super(message);
    this.name = 'TransportUnresolved';
  }
}

const FAILURE_REASONS = new Set([
  'provider_billing',
  'provider_authentication',
  'provider_permission',
  'provider_rate_limit',
  'provider_invalid_request',
  'provider_model_unavailable',
  'provider_server_error',
  'provider_timeout',
  'provider_transport',
  'provider_invalid_response',
  'provider_http_error',
  'provider_response_too_large',
  'provider_invalid_json',
  'provider_missing_fields',
  'provider_incomplete_finish',
  'provider_empty_content',
  'provider_usage_limit',
  'worker_failed',
  'worker_input_or_system',
  'worker_invalid_job',
  'worker_node_mismatch',
  'worker_credential_missing',
  'worker_invalid_settings',
  'worker_response_too_large',
  'worker_exit_nonzero',
  'worker_unavailable',
  'worker_job_already_admitted',
  'worker_capacity',
  'node_process_restarted',
  'worker_invalid_response',
  'source_correction_unsupported',
  'source_correction_source_hash_mismatch',
  'source_correction_corrected_hash_mismatch',
  'source_correction_rejected',
]);

const isRecord = value => value !== null && typeof value === 'object' && !Array.isArray(value);

function failure_reason(status) {
  const reason = isRecord(status) ? status.reason : undefined;
  return typeof reason === 'string' && FAILURE_REASONS.has(reason)
    ? reason
    : 'unspecified';
}

function safe_diagnostics(status) {
  const raw = isRecord(status) ? status.diagnostics ?? [] : [];
  if (!Array.isArray(raw)) return [];

  const result = [];
  for (const item of raw.slice(0, 48)) {
    if (!isRecord(item)) continue;

    const { model, provider, reason } = item;
    if (
      typeof model !== 'string' ||
      !/^[A-Za-z0-9_.:/-]{1,160}$/.test(model) ||
      !['openai', 'openrouter', 'ollama', 'docker'].includes(provider) ||
      !FAILURE_REASONS.has(reason)
    ) {
      continue;
    }

    const detail = { model, provider, reason };
    const code = item.http_status;
    if (typeof code === 'number' && Number.isInteger(code) && code >= 100 && code <= 599) {
      detail.http_status = code;
    }
    result.push(detail);
  }
  return result;
}

function log_diagnostics(node, status) {
  if (!['node1', 'node2', 'node3', 'node4', 'node5', 'node6'].includes(node)) return;

  for (const item of safe_diagnostics(status)) {
    console.warn(
      'provider_detail node=%s model=%s provider=%s reason=%s http=%s',
      node,
      item.model,
      item.provider,
      item.reason,
      item.http_status ?? 0,
    );
  }
}

function gateway_token() {
  /** Use the local Gateway credential without changing its configuration. */
  const environmentToken = (process.env.OPENCLAW_GATEWAY_TOKEN || '').trim();
  if (environmentToken) return environmentToken;

  const configPath =
    process.env.OPENCLAW_CONFIG_PATH ||
    path.join(os.homedir(), '.openclaw', 'openclaw.json');

  try {
    const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
    if (!isRecord(config)) return '';
    const gateway = config.gateway;
    const auth = isRecord(gateway) ? gateway.auth : undefined;
    const token = isRecord(auth) ? auth.token : undefined;
    return typeof token === 'string' && !token.startsWith('${') ? token.trim() : '';
  } catch {
    return '';
  }
}

function defaultClock() {
  return performance.now() / 1000;
}

function defaultSleep(seconds) {
  return new Promise(resolve => setTimeout(resolve, seconds * 1000));
}

async function readResponseBytes(response, limit) {
  if (response.body && typeof response.body.getReader === 'function') {
    const reader = response.body.getReader();
    const chunks = [];
    let total = 0;

    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > limit) {
        try {
          await reader.cancel();
        } catch {
          // Ignore cancellation errors.
        }
        throw new Error('response too large');
      }
      chunks.push(Buffer.from(value));
    }
    return Buffer.concat(chunks, total);
  }

  if (typeof response.arrayBuffer === 'function') {
    const bytes = Buffer.from(await response.arrayBuffer());
    if (bytes.length > limit) throw new Error('response too large');
    return bytes;
  }

  throw new Error('invalid response body');
}

class GatewayTransport {
  constructor(
    state,
    save,
    url,
    token,
    {
      timeout = 3900,
      interval = 3,
      opener = null,
      clock = defaultClock,
      sleep = defaultSleep,
    } = {},
  ) {
    let parsed;
    try {
      parsed = new URL(url);
    } catch {
      throw new TypeError('invalid Gateway URL');
    }

    if (!['http:', 'https:'].includes(parsed.protocol) || !parsed.hostname) {
      throw new TypeError('invalid Gateway URL');
    }

    const hostname = parsed.hostname.toLowerCase();
    const isLoopback = ['127.0.0.1', 'localhost', '::1', '[::1]'].includes(hostname);
    if (parsed.protocol === 'http:' && !isLoopback) {
      throw new TypeError('unencrypted Gateway must use loopback');
    }

    if (typeof token !== 'string' || !token.trim() || timeout <= 0 || interval <= 0) {
      throw new TypeError('Gateway token and positive timeouts required');
    }

    this.state = state;
    this.save = save;
    this.url = url;
    this.token = token.trim();
    this.timeout = timeout;
    this.interval = interval;
    this.opener = opener;
    this.clock = clock;
    this.sleep = sleep;
  }

  async _request(node, request, device_id = null) {
    const payload = Buffer.from(
      JSON.stringify({ node, device_id, request }),
      'utf8',
    );
    const timeout = node === 'node4' ? 150 : 40;

    try {
      let result;
      if (this.opener) {
        result = await this.opener(this.url, {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${this.token}`,
            'Content-Type': 'application/json',
          },
          body: payload,
          timeout,
        });
      } else {
        result = await fetch(this.url, {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${this.token}`,
            'Content-Type': 'application/json',
          },
          body: payload,
          signal: AbortSignal.timeout(timeout * 1000),
        });
      }

      if (!result || result.ok === false) {
        throw new Error('Gateway HTTP request failed');
      }

      const raw = await readResponseBytes(result, 4_000_000);
      const text = new TextDecoder('utf-8', { fatal: true }).decode(raw);
      const data = JSON.parse(text);

      if (!isRecord(data) || !Object.hasOwn(data, 'result')) {
        throw new Error('invalid gateway response');
      }
      if (device_id !== null && data.device_id !== device_id) {
        throw new Error('gateway device identity mismatch');
      }
      return data.result;
    } catch (error) {
      if (error instanceof TransportUnresolved) throw error;
      throw new TransportUnresolved('Gateway request failed', { cause: error });
    }
  }

  async available() {
    const result = await this._request('node1', { operation: 'availability' });
    if (!isRecord(result)) {
      throw new TransportUnresolved('invalid node availability');
    }
    return result;
  }

  async _release(original, entry) {
    if (entry.released) return;

    let result;
    try {
      result = await this._request(
        original.selected_node,
        {
          operation: 'release',
          job_id: original.job_id,
          attempt_id: original.attempt_id,
        },
        original.selected_device_id,
      );
    } catch (error) {
      if (error instanceof TransportUnresolved) return;
      throw error;
    }

    if (
      isRecord(result) &&
      result.status === 'released' &&
      ['job_id', 'attempt_id', 'selected_node', 'target_language'].every(
        key => result[key] === original[key],
      )
    ) {
      entry.released = true;
      await this.save(this.state);
    }
  }

  async release_pending() {
    const entries = isRecord(this.state.auftraege) ? this.state.auftraege : {};
    for (const entry of Object.values(entries)) {
      if (
        isRecord(entry) &&
        ['completed', 'rejected', 'failed'].includes(entry.status) &&
        isRecord(entry.job)
      ) {
        await this._release(entry.job, entry);
      }
    }
  }

  async reject(job, reason) {
    /** Record a completed response rejected by validation, before retrying it. */
    const key = `${job.source_sha256}:${job.target_language}`;
    const entries = isRecord(this.state.auftraege) ? this.state.auftraege : {};
    const entry = entries[key];

    if (!isRecord(entry) || entry.status !== 'completed') return;
    if (!isRecord(entry.job) || entry.job.attempt_id !== job.attempt_id) {
      throw new TransportUnresolved('rejected attempt identity mismatch');
    }

    entry.status = 'rejected';
    entry.validation_error = String(reason).slice(0, 500);
    await this.save(this.state);
  }

  async call(job) {
    if (!job.source_sha256 || !job.target_language || !job.selected_device_id) {
      throw new TypeError('missing source identity');
    }

    const key = `${job.source_sha256}:${job.target_language}`;
    if (!isRecord(this.state.auftraege)) this.state.auftraege = {};
    const entries = this.state.auftraege;
    let entry = entries[key];

    // A terminal worker failure may advance to a different explicit
    // model phase after release. Unknown/in-flight attempts never do.
    const nextPhase = can_retry_failed(entry, job.model_phase);
    let fresh;

    if (isRecord(entry) && (entry.status === 'rejected' || nextPhase)) {
      await this._release(entry.job, entry);
      if (!entry.released) {
        throw new TransportUnresolved('previous attempt release is unresolved');
      }

      const previous = entry;
      const original = { ...job, attempt_id: randomUUID() };
      entry = {
        job: original,
        status: 'submitted',
        previous_attempts: (previous.previous_attempts || []).concat([{
          job_id: previous.job?.job_id,
          attempt_id: previous.job?.attempt_id,
          selected_node: previous.job?.selected_node,
          status: previous.status,
          model_phase: previous.job?.model_phase,
          validation_error: previous.validation_error,
        }]),
      };
      entries[key] = entry;
      await this.save(this.state);
      fresh = true;
    } else {
      fresh = entry === undefined;
    }

    if (entry === undefined) {
      const original = { ...job, attempt_id: randomUUID() };
      entry = { job: original, status: 'submitted' };
      entries[key] = entry;
      // If this write fails there must be no remote submission.
      await this.save(this.state);
    }

    const original = entry.job;
    // The dispatcher verifies the job object after transport returns.
    Object.assign(job, original);

    if (entry.response !== undefined && entry.response !== null) {
      await this._release(original, entry);
      return entry.response;
    }

    if (entry.status === 'failed') {
      throw new TransportUnresolved('attempt requires reconciliation');
    }

    let status = null;
    if (fresh) {
      try {
        status = await this._request(
          original.selected_node,
          { operation: 'execute', job: original },
          original.selected_device_id,
        );
      } catch (error) {
        if (!(error instanceof TransportUnresolved)) throw error;
        // The request may have been accepted. Query, never resend.
      }
    }

    const deadline = this.clock() + this.timeout;
    while (true) {
      if (status === null) {
        status = await this._request(
          original.selected_node,
          {
            operation: 'status',
            job_id: original.job_id,
            attempt_id: original.attempt_id,
          },
          original.selected_device_id,
        );
      }

      if (!isRecord(status)) {
        throw new TransportUnresolved('attempt is not known by the node');
      }
      if (
        ['job_id', 'attempt_id', 'selected_node', 'target_language'].some(
          key => status[key] !== original[key],
        )
      ) {
        throw new TransportUnresolved('status identity mismatch');
      }

      const state = status.status;
      if (state === 'completed') {
        const response = status.response;
        if (
          !isRecord(response) ||
          response.status !== 'ok' ||
          ['job_id', 'selected_node', 'target_language'].some(
            key => response[key] !== original[key],
          ) ||
          typeof response.code !== 'string' ||
          !response.code.trim()
        ) {
          throw new TransportUnresolved('invalid translation result');
        }

        entry.response = response;
        entry.status = 'completed';
        await this.save(this.state);
        log_diagnostics(original.selected_node, response);
        await this._release(original, entry);
        return response;
      }

      if (state === 'failed' || state === 'unknown') {
        entry.status = state;
        entry.failure_reason = failure_reason(status);
        entry.diagnostics = safe_diagnostics(status);
        if (state === 'failed') entry.failed_at = Date.now() / 1000;
        await this.save(this.state);
        log_diagnostics(original.selected_node, status);
        if (state === 'failed') await this._release(original, entry);
        throw new TransportUnresolved(`worker_${state}:${entry.failure_reason}`);
      }

      if (state !== 'running' || this.clock() >= deadline) {
        throw new TransportUnresolved('attempt is unresolved');
      }

      await this.sleep(this.interval);
      status = null;
    }
  }
}

module.exports = {
  FAILURE_REASONS,
  GatewayTransport,
  TransportUnresolved,
  failure_reason,
  gateway_token,
  log_diagnostics,
  safe_diagnostics,
};
