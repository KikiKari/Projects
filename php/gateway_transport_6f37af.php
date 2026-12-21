<?php
// abstraction-provenance: {"artifact_sha256": "9c1c3b5722e7b5e2ee275ef4bfa4c065d0e69624ae982319fae9d2ece27aaad6", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "php"}
// gateway_transport.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
class TransportUnresolved extends RuntimeException
{
}

const FAILURE_REASONS = [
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
];

function failure_reason($status)
{
    $reason = is_array($status) ? ($status['reason'] ?? null) : null;
    return is_string($reason) && in_array($reason, FAILURE_REASONS, true)
        ? $reason
        : 'unspecified';
}

function safe_diagnostics($status)
{
    $raw = is_array($status) ? ($status['diagnostics'] ?? []) : [];
    if (!is_array($raw)) {
        return [];
    }

    $result = [];
    foreach (array_slice($raw, 0, 48) as $item) {
        if (!is_array($item)) {
            continue;
        }

        $model = $item['model'] ?? null;
        $provider = $item['provider'] ?? null;
        $reason = $item['reason'] ?? null;

        if (
            !is_string($model)
            || preg_match('/\A[A-Za-z0-9_.:\/-]{1,160}\z/D', $model) !== 1
            || !in_array($provider, ['openai', 'openrouter', 'ollama', 'docker'], true)
            || !in_array($reason, FAILURE_REASONS, true)
        ) {
            continue;
        }

        $detail = [
            'model' => $model,
            'provider' => $provider,
            'reason' => $reason,
        ];
        $code = $item['http_status'] ?? null;
        if (is_int($code) && $code >= 100 && $code <= 599) {
            $detail['http_status'] = $code;
        }
        $result[] = $detail;
    }

    return $result;
}

function log_diagnostics($node, $status)
{
    if (!in_array($node, ['node1', 'node2', 'node3', 'node4', 'node5', 'node6'], true)) {
        return;
    }

    foreach (safe_diagnostics($status) as $item) {
        error_log(sprintf(
            'provider_detail node=%s model=%s provider=%s reason=%s http=%s',
            $node,
            $item['model'],
            $item['provider'],
            $item['reason'],
            $item['http_status'] ?? 0
        ));
    }
}

function gateway_token()
{
    /** Use the local Gateway credential without changing its configuration. */
    $token = getenv('OPENCLAW_GATEWAY_TOKEN');
    $token = $token === false ? '' : trim($token);
    if ($token !== '') {
        return $token;
    }

    $configuredPath = getenv('OPENCLAW_CONFIG_PATH');
    $path = $configuredPath
        ? $configuredPath
        : rtrim(getenv('HOME') ?: '', DIRECTORY_SEPARATOR) . '/.openclaw/openclaw.json';

    try {
        $contents = @file_get_contents($path);
        if ($contents === false) {
            return '';
        }
        $config = json_decode($contents, true, 512, JSON_THROW_ON_ERROR);
        if (!is_array($config)) {
            return '';
        }
        $token = $config['gateway']['auth']['token'] ?? null;
    } catch (Throwable $error) {
        return '';
    }

    return is_string($token) && !str_starts_with($token, '${') ? trim($token) : '';
}

class GatewayTransport
{
    private array $state;
    private $save;
    private string $url;
    private string $token;
    private $timeout;
    private $interval;
    private $opener;
    private $clock;
    private $sleep;

    public function __construct(
        array &$state,
        callable $save,
        string $url,
        string $token,
        $timeout = 3900,
        $interval = 3,
        ?callable $opener = null,
        ?callable $clock = null,
        ?callable $sleep = null
    ) {
        $parsed = parse_url($url);
        if (
            !is_array($parsed)
            || !in_array($parsed['scheme'] ?? null, ['http', 'https'], true)
            || empty($parsed['host'])
        ) {
            throw new InvalidArgumentException('invalid Gateway URL');
        }

        $hostname = strtolower(trim($parsed['host'], '[]'));
        if (
            $parsed['scheme'] === 'http'
            && !in_array($hostname, ['127.0.0.1', 'localhost', '::1'], true)
        ) {
            throw new InvalidArgumentException('unencrypted Gateway must use loopback');
        }

        if (trim($token) === '' || $timeout <= 0 || $interval <= 0) {
            throw new InvalidArgumentException('Gateway token and positive timeouts required');
        }

        $this->state =& $state;
        $this->save = $save;
        $this->url = $url;
        $this->token = trim($token);
        $this->timeout = $timeout;
        $this->interval = $interval;
        $this->opener = $opener;
        $this->clock = $clock ?? static fn() => hrtime(true) / 1_000_000_000;
        $this->sleep = $sleep ?? static fn($seconds) => usleep((int) ($seconds * 1_000_000));
    }

    private function saveState()
    {
        call_user_func($this->save, $this->state);
    }

    private function request($node, array $request, $deviceId = null)
    {
        $payload = json_encode(
            ['node' => $node, 'device_id' => $deviceId, 'request' => $request],
            JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR
        );
        $headers = [
            'Authorization' => 'Bearer ' . $this->token,
            'Content-Type' => 'application/json',
        ];
        $timeout = $node === 'node4' ? 150 : 40;

        try {
            if ($this->opener !== null) {
                $raw = call_user_func($this->opener, $this->url, $payload, $headers, $timeout);
                if (is_object($raw) && method_exists($raw, 'read')) {
                    $raw = $raw->read(4000001);
                }
                if (!is_string($raw)) {
                    throw new RuntimeException('invalid response body');
                }
                $raw = substr($raw, 0, 4000001);
            } else {
                $headerLines = [];
                foreach ($headers as $name => $value) {
                    $headerLines[] = $name . ': ' . $value;
                }
                $context = stream_context_create([
                    'http' => [
                        'method' => 'POST',
                        'header' => implode("\r\n", $headerLines),
                        'content' => $payload,
                        'timeout' => $timeout,
                        'ignore_errors' => true,
                    ],
                ]);
                $stream = @fopen($this->url, 'rb', false, $context);
                if ($stream === false) {
                    throw new RuntimeException('Gateway request failed');
                }

                $raw = stream_get_contents($stream, 4000001);
                fclose($stream);
                if ($raw === false) {
                    throw new RuntimeException('Gateway request failed');
                }

                global $http_response_header;
                $statusCode = null;
                if (isset($http_response_header) && is_array($http_response_header)) {
                    foreach ($http_response_header as $line) {
                        if (preg_match('/\AHTTP\/\S+\s+(\d{3})/', $line, $matches)) {
                            $statusCode = (int) $matches[1];
                        }
                    }
                }
                if ($statusCode !== null && ($statusCode < 200 || $statusCode >= 300)) {
                    throw new RuntimeException('Gateway returned an HTTP error');
                }
            }

            if (strlen($raw) > 4000000) {
                throw new RuntimeException('response too large');
            }

            $data = json_decode($raw, true, 512, JSON_THROW_ON_ERROR);
            if (
                !is_array($data)
                || !str_starts_with(ltrim($raw), '{')
                || !array_key_exists('result', $data)
            ) {
                throw new RuntimeException('invalid gateway response');
            }

            if ($deviceId !== null && ($data['device_id'] ?? null) !== $deviceId) {
                throw new RuntimeException('gateway device identity mismatch');
            }

            return $data['result'];
        } catch (Throwable $error) {
            throw new TransportUnresolved('Gateway request failed', 0, $error);
        }
    }

    public function available()
    {
        $result = $this->request('node1', ['operation' => 'availability']);
        if (!is_array($result)) {
            throw new TransportUnresolved('invalid node availability');
        }
        return $result;
    }

    private function release(array $original, array &$entry)
    {
        if (!empty($entry['released'])) {
            return;
        }

        try {
            $result = $this->request(
                $original['selected_node'],
                [
                    'operation' => 'release',
                    'job_id' => $original['job_id'],
                    'attempt_id' => $original['attempt_id'],
                ],
                $original['selected_device_id']
            );
        } catch (TransportUnresolved $error) {
            return; // Retry cleanup later; the result is durable in manager state.
        }

        if (
            is_array($result)
            && ($result['status'] ?? null) === 'released'
            && $this->matchesIdentity($result, $original, ['job_id', 'attempt_id', 'selected_node', 'target_language'])
        ) {
            $entry['released'] = true;
            $this->saveState();
        }
    }

    public function release_pending()
    {
        if (!isset($this->state['auftraege']) || !is_array($this->state['auftraege'])) {
            return;
        }

        foreach ($this->state['auftraege'] as &$entry) {
            if (
                is_array($entry)
                && in_array($entry['status'] ?? null, ['completed', 'rejected', 'failed'], true)
                && is_array($entry['job'] ?? null)
            ) {
                $this->release($entry['job'], $entry);
            }
        }
        unset($entry);
    }

    public function reject(array $job, $reason)
    {
        /** Record a completed response rejected by validation, before retrying it. */
        $key = $job['source_sha256'] . ':' . $job['target_language'];
        if (!isset($this->state['auftraege'][$key]) || !is_array($this->state['auftraege'][$key])) {
            return;
        }

        $entry =& $this->state['auftraege'][$key];
        if (($entry['status'] ?? null) !== 'completed') {
            return;
        }
        if (($entry['job']['attempt_id'] ?? null) !== ($job['attempt_id'] ?? null)) {
            throw new TransportUnresolved('rejected attempt identity mismatch');
        }

        $entry['status'] = 'rejected';
        $entry['validation_error'] = substr((string) $reason, 0, 500);
        $this->saveState();
    }

    private function matchesIdentity(array $actual, array $original, array $keys)
    {
        foreach ($keys as $key) {
            if (($actual[$key] ?? null) !== ($original[$key] ?? null)) {
                return false;
            }
        }
        return true;
    }

    public function __invoke(array &$job)
    {
        if (empty($job['source_sha256']) || empty($job['target_language']) || empty($job['selected_device_id'])) {
            throw new InvalidArgumentException('missing source identity');
        }

        $key = $job['source_sha256'] . ':' . $job['target_language'];
        if (!isset($this->state['auftraege']) || !is_array($this->state['auftraege'])) {
            $this->state['auftraege'] = [];
        }
        $entries =& $this->state['auftraege'];
        $entryExists = array_key_exists($key, $entries);
        $entry = $entryExists ? $entries[$key] : null;

        // A terminal worker failure may advance to a *different* explicit
        // model phase after release. Unknown/in-flight attempts never do.
        $nextPhase = can_retry_failed($entry, $job['model_phase'] ?? null);
        if (
            is_array($entry)
            && (($entry['status'] ?? null) === 'rejected' || $nextPhase)
        ) {
            $this->release($entry['job'], $entry);
            if (empty($entry['released'])) {
                throw new TransportUnresolved('previous attempt release is unresolved');
            }

            $previous = $entry;
            $original = array_merge($job, ['attempt_id' => $this->newAttemptId()]);
            $entry = [
                'job' => $original,
                'status' => 'submitted',
                'previous_attempts' => array_merge(
                    $previous['previous_attempts'] ?? [],
                    [[
                        'job_id' => $previous['job']['job_id'] ?? null,
                        'attempt_id' => $previous['job']['attempt_id'] ?? null,
                        'selected_node' => $previous['job']['selected_node'] ?? null,
                        'status' => $previous['status'] ?? null,
                        'model_phase' => $previous['job']['model_phase'] ?? null,
                        'validation_error' => $previous['validation_error'] ?? null,
                    ]]
                ),
            ];
            $entries[$key] = $entry;
            $this->saveState();
            $fresh = true;
        } else {
            $fresh = !$entryExists;
        }

        if ($entry === null) {
            $original = array_merge($job, ['attempt_id' => $this->newAttemptId()]);
            $entry = ['job' => $original, 'status' => 'submitted'];
            $entries[$key] = $entry;
            // If this write fails there must be no remote submission.
            $this->saveState();
        }

        $entry =& $entries[$key];
        $original = $entry['job'];

        // The dispatcher verifies the job object after transport returns.
        $job = array_merge($job, $original);

        if (isset($entry['response']) && $entry['response'] !== null) {
            $this->release($original, $entry);
            return $entry['response'];
        }
        if (($entry['status'] ?? null) === 'failed') {
            throw new TransportUnresolved('attempt requires reconciliation');
        }

        $status = null;
        if ($fresh) {
            try {
                $status = $this->request(
                    $original['selected_node'],
                    ['operation' => 'execute', 'job' => $original],
                    $original['selected_device_id']
                );
            } catch (TransportUnresolved $error) {
                // The request may have been accepted. Query, never resend.
            }
        }

        $deadline = call_user_func($this->clock) + $this->timeout;
        while (true) {
            if ($status === null) {
                $status = $this->request(
                    $original['selected_node'],
                    [
                        'operation' => 'status',
                        'job_id' => $original['job_id'],
                        'attempt_id' => $original['attempt_id'],
                    ],
                    $original['selected_device_id']
                );
            }

            if (!is_array($status)) {
                throw new TransportUnresolved('attempt is not known by the node');
            }

            if (!$this->matchesIdentity($status, $original, ['job_id', 'attempt_id', 'selected_node', 'target_language'])) {
                throw new TransportUnresolved('status identity mismatch');
            }

            $state = $status['status'] ?? null;
            if ($state === 'completed') {
                $response = $status['response'] ?? null;
                if (
                    !is_array($response)
                    || ($response['status'] ?? null) !== 'ok'
                    || !$this->matchesIdentity($response, $original, ['job_id', 'selected_node', 'target_language'])
                    || !isset($response['code'])
                    || !is_string($response['code'])
                    || trim($response['code']) === ''
                ) {
                    throw new TransportUnresolved('invalid translation result');
                }

                $entry['response'] = $response;
                $entry['status'] = 'completed';
                $this->saveState();
                log_diagnostics($original['selected_node'], $response);
                $this->release($original, $entry);
                return $response;
            }

            if ($state === 'failed' || $state === 'unknown') {
                $entry['status'] = $state;
                $entry['failure_reason'] = failure_reason($status);
                $entry['diagnostics'] = safe_diagnostics($status);
                if ($state === 'failed') {
                    $entry['failed_at'] = time();
                }
                $this->saveState();
                log_diagnostics($original['selected_node'], $status);
                if ($state === 'failed') {
                    $this->release($original, $entry);
                }
                throw new TransportUnresolved('worker_' . $state . ':' . $entry['failure_reason']);
            }

            if ($state !== 'running' || call_user_func($this->clock) >= $deadline) {
                throw new TransportUnresolved('attempt is unresolved');
            }

            call_user_func($this->sleep, $this->interval);
            $status = null;
        }
    }

    private function newAttemptId()
    {
        $bytes = random_bytes(16);
        $bytes[6] = chr((ord($bytes[6]) & 0x0f) | 0x40);
        $bytes[8] = chr((ord($bytes[8]) & 0x3f) | 0x80);
        $hex = bin2hex($bytes);

        return substr($hex, 0, 8) . '-'
            . substr($hex, 8, 4) . '-'
            . substr($hex, 12, 4) . '-'
            . substr($hex, 16, 4) . '-'
            . substr($hex, 20, 12);
    }
}
