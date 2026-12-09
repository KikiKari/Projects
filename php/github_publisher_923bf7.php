<?php
// abstraction-provenance: {"artifact_sha256": "f3ea85266cdf0aca9382d370c816bebead5b77cab6e23bacf1ded812200cc0d5", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "php"}
// github_publisher.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

const LANGUAGES = ['perl5', 'powershell', 'perl6', 'tcl', 'javascript', 'ruby', 'python', 'lua', 'shell', 'go', 'java', 'c', 'cpp', 'php', 'fsharp', 'css'];

/**
 * Replays commit receipts without exposing provider credentials or logs.
 */
function flush_observer_outbox(array &$state, callable $save): bool
{
    $pending = &$state['observer_commit_outbox'] ?? $state['observer_commit_outbox'] = [];
    if (!is_array($pending)) {
        throw new ValueError("invalid observer outbox");
    }
    if (empty($pending)) {
        return true;
    }

    $modulePath = Path::resolve(__DIR__, 3) . '/work/abstractions-observer/observation_queue.php';
    if (!file_exists($modulePath)) {
        return false;
    }

    try {
        // Simulate importing and executing the module
        // Since PHP doesn't have importlib, we simulate the behavior by including the file
        // and calling the enqueue function directly.
        require_once $modulePath;
        while (!empty($pending)) {
            abstractions_observation_queue_enqueue("KikiKari/OpenClaw", $pending[0], "gateway1-abstractions");
            array_shift($pending);
            $save($state);
        }
        return true;
    } catch (Throwable $e) {
        return false;
    }
}

/**
 * Remembers a publication and flushes the observer outbox.
 */
function remember_publication(array $response, array &$state, callable $save): bool
{
    $commit = $response['commit'] ?? null;
    $sha = null;
    if (is_array($commit)) {
        $sha = $commit['sha'] ?? null;
    }

    if (!is_string($sha) || !preg_match('/^[0-9a-f]{40}$/', $sha)) {
        throw new ValueError("missing publication commit");
    }

    $pending = &$state['observer_commit_outbox'] ?? $state['observer_commit_outbox'] = [];
    if (!in_array($sha, $pending, true)) {
        $pending[] = $sha;
        $save($state);
    }
    return flush_observer_outbox($state, $save);
}

/**
 * Recovers commit identity after an interrupted Contents API response.
 */
function reconcile_uncertain(array &$state, callable $save, array $headers, callable $opener): void
{
    $pending = &$state['observer_uncertain_publications'] ?? $state['observer_uncertain_publications'] = [];
    if (!is_array($pending)) {
        throw new ValueError("invalid uncertain publications");
    }

    $base = "https://api.github.com/repos/KikiKari/OpenClaw/";
    foreach ($pending as $name => $digest) {
        try {
            $query = http_build_query([
                'sha' => 'gateway1-abstractions',
                'path' => $name,
                'per_page' => 1
            ]);
            $url = $base . "commits?" . $query;
            $request = new HttpRequest($url, ['headers' => $headers]);
            $response = $opener($request, 60);
            $commits = json_decode($response->getBody(), true);

            if (empty($commits)) {
                continue;
            }

            $sha = $commits[0]['sha'] ?? '';
            if (!preg_match('/^[0-9a-f]{40}$/', $sha)) {
                continue;
            }

            $url = $base . "contents/" . rawurlencode($name) . "?ref=" . $sha;
            $request = new HttpRequest($url, ['headers' => $headers]);
            $response = $opener($request, 60);
            $item = json_decode($response->getBody(), true);

            if ($item['encoding'] ?? '' !== 'base64') {
                continue;
            }

            $data = base64_decode($item['content'] ?? '');
            if (hash('sha256', $data) !== $digest) {
                continue;
            }

            remember_publication(['commit' => ['sha' => $sha]], $state, $save);
            unset($pending[$name]);
            $save($state);
        } catch (Throwable $e) {
            continue;
        }
    }
}

/**
 * Marks a publication as uncertain.
 */
function mark_uncertain(string $name, string $digest, array &$state, callable $save): void
{
    $markers = &$state['observer_uncertain_publications'] ?? $state['observer_uncertain_publications'] = [];
    if (isset($markers[$name]) && $markers[$name] !== $digest) {
        throw new ValueError("previous publication result remains unknown");
    }
    $markers[$name] = $digest;
    $save($state);
}

/**
 * Clears an uncertain publication.
 */
function clear_uncertain(string $name, array &$state, callable $save): void
{
    $state['observer_uncertain_publications'] ??= [];
    unset($state['observer_uncertain_publications'][$name]);
    $save($state);
}

/**
 * Reconciles a remote snapshot into the checkout without changing its Git history.
 */
function synchronize_checkout(string $root, string $remote = 'https://github.com/KikiKari/OpenClaw.git',
                              string $branch = 'gateway1-abstractions'): array
{
    $root = Path::resolve($root);
    $tmp = tempnam(sys_get_temp_dir(), 'abstractions-snapshot-');
    if ($tmp === false) {
        throw new RuntimeException("Failed to create temporary directory");
    }
    $tmpDir = dirname($tmp);
    unlink($tmp);
    $snapshot = $tmpDir . '/repo';

    $cmd = [
        'git', 'clone', '--quiet', '--depth=1', '--single-branch',
        '--branch', $branch, '--', $remote, $snapshot
    ];
    $descriptorspec = [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
    $process = proc_open(implode(' ', $cmd), $descriptorspec, $pipes, $tmpDir);
    if ($process === false) {
        throw new RuntimeException("Failed to execute git clone");
    }
    fclose($pipes[0]);
    fclose($pipes[1]);
    fclose($pipes[2]);
    $return = proc_close($process);
    if ($return !== 0) {
        throw new RuntimeException("Git clone failed");
    }

    $cmd = ['git', '-C', $snapshot, 'rev-parse', 'HEAD'];
    $revision = trim(shell_exec(implode(' ', $cmd)));
    if (empty($revision)) {
        throw new RuntimeException("Failed to get revision");
    }

    $counts = [];
    foreach (LANGUAGES as $language) {
        $source = Path::join($snapshot, $language);
        $target = Path::join($root, $language);

        if (is_link($source) || is_link($target)) {
            throw new ValueError("language directory is a symlink");
        }
        if (file_exists($source) && !is_dir($source)) {
            throw new ValueError("invalid remote language directory");
        }

        mkdir($target, 0755, true);
        $known = [];
        if (is_dir($target)) {
            foreach (new DirectoryIterator($target) as $file) {
                if ($file->isFile() && !$file->isLink()) {
                    $known[] = hash_file('sha256', $file->getPathname());
                }
            }
        }

        $files = [];
        if (is_dir($source)) {
            foreach (new DirectoryIterator($source) as $file) {
                if ($file->isFile() && !$file->isLink()) {
                    $files[] = $file->getPathname();
                }
            }
        }

        foreach ($files as $file) {
            if (is_link($file) || !is_file($file)) {
                throw new ValueError("invalid remote abstraction");
            }
        }

        $counts[$language] = count($files);
        foreach ($files as $file) {
            $data = file_get_contents($file);
            $digest = hash('sha256', $data);
            if (in_array($digest, $known, true)) {
                continue;
            }

            $destination = Path::join($target, basename($file));
            if (file_exists($destination) || is_link($destination)) {
                $stem = pathinfo($file, PATHINFO_FILENAME);
                $suffix = pathinfo($file, PATHINFO_EXTENSION);
                $destination = Path::join($target, $stem . '__pool_' . $digest . ($suffix ? '.' . $suffix : ''));
            }

            try {
                $fh = fopen($destination, 'xb');
                if ($fh === false) {
                    throw new RuntimeException("Failed to open file for writing");
                }
                fwrite($fh, $data);
                fclose($fh);
            } catch (Exception $e) {
                if (file_exists($destination) || is_link($destination)) {
                    if (is_link($destination) || !is_file($destination) || file_get_contents($destination) !== $data) {
                        throw new ValueError("local abstraction conflict");
                    }
                } else {
                    throw $e;
                }
            }
            $known[] = $digest;
        }
    }

    // Cleanup temp directory
    $iterator = new RecursiveDirectoryIterator($tmpDir, RecursiveDirectoryIterator::SKIP_DOTS);
    $files = new RecursiveIteratorIterator($iterator, RecursiveIteratorIterator::CHILD_FIRST);
    foreach ($files as $file) {
        if ($file->isFile()) {
            unlink($file->getPathname());
        } elseif ($file->isDir()) {
            rmdir($file->getPathname());
        }
    }
    rmdir($tmpDir);

    return [$revision, $counts];
}

/**
 * Updates the status counts in the STATUS.md file.
 */
function update_status_counts(string $path, string $revision, array $counts): void
{
    $text = file_get_contents($path);
    if ($text === false) {
        throw new RuntimeException("Failed to read STATUS.md");
    }

    $rows = [
        '## Bestand',
        '',
        "GitHub-Stand: `{$revision}`",
        '',
        '| Zielsprache | Dateien |',
        '|---|---:|'
    ];
    foreach (LANGUAGES as $language) {
        $rows[] = "| {$language} | {$counts[$language]} |";
    }
    $rows[] = "| **gesamt** | **" . array_sum($counts) . "** |";
    $rows[] = '';
    $rows[] = '';

    $pattern = '/(?ms)^## Bestand\n.*?(?=^## (?:Geladene )?Quellen\n)/';
    $replacement = implode("\n", $rows);
    $updated = preg_replace($pattern, $replacement, $text, 1, $count);
    if ($count !== 1) {
        throw new ValueError("status inventory section missing");
    }

    if (file_put_contents($path, $updated) === false) {
        throw new RuntimeException("Failed to write STATUS.md");
    }
}

/**
 * Queues an artifact for publication.
 */
function queue_artifact(string $root, string $path, array &$state): void
{
    $root = Path::resolve($root);
    $path = Path::resolve($path);

    if (is_link($path)) {
        throw new ValueError("artifact must not be a symlink");
    }

    $relative = Path::relative($path, $root);
    if ($relative !== 'STATUS.md' && (!empty($relative) && !in_array(explode(DIRECTORY_SEPARATOR, $relative)[0], LANGUAGES, true))) {
        throw new ValueError("artifact is outside a language directory");
    }

    $data = file_get_contents($path);
    if ($data === false) {
        throw new RuntimeException("Failed to read artifact");
    }

    $state['ausstehende_veroeffentlichungen'] ??= [];
    $state['ausstehende_veroeffentlichungen'][$relative] = hash('sha256', $data);
}

/**
 * Publishes pending artifacts to GitHub.
 */
function publish_pending(string $root, array &$state, callable $save, string $token,
                         callable $opener = null, callable $sync = null): bool
{
    flush_observer_outbox($state, $save);
    $pending = $state['ausstehende_veroeffentlichungen'] ?? [];
    if (!is_array($pending)) {
        throw new ValueError("invalid publication queue");
    }

    if (empty($pending) && $sync === null && empty($state['observer_uncertain_publications'])) {
        return true;
    }

    if (empty($token) || trim($token) === '') {
        return false;
    }

    $root = Path::resolve($root);
    $headers = [
        'Authorization: Bearer ' . trim($token),
        'Accept: application/vnd.github+json',
        'X-GitHub-Api-Version: 2022-11-28',
        'User-Agent: abstractions-manager'
    ];

    reconcile_uncertain($state, $save, $headers, $opener ?? 'default_opener');

    $success = true;
    $entries = $pending;
    uksort($entries, function ($a, $b) {
        return ($a === 'STATUS.md' ? -1 : ($b === 'STATUS.md' ? 1 : strcmp($a, $b)));
    });

    $synced = false;
    foreach ($entries as $name => $expected) {
        try {
            $path = Path::join($root, $name);
            if (is_link($path)) {
                throw new ValueError("invalid queued path");
            }

            $resolvedPath = Path::resolve($path);
            $relative = Path::relative($resolvedPath, $root);
            if ($relative !== $name) {
                throw new ValueError("invalid queued path");
            }

            $data = file_get_contents($path);
            if ($data === false) {
                throw new RuntimeException("Failed to read artifact");
            }

            if (hash('sha256', $data) !== $expected) {
                throw new ValueError("queued artifact changed");
            }

            if ($name === 'STATUS.md' && $sync !== null) {
                if (!$success) {
                    throw new ValueError("artifact publication incomplete");
                }
                [$revision, $counts] = $sync($root);
                $synced = true;
                update_status_counts($path, $revision, $counts);
                $data = file_get_contents($path);
                if ($data === false) {
                    throw new RuntimeException("Failed to read updated STATUS.md");
                }
                $expected = hash('sha256', $data);
                $pending[$name] = $expected;
                $save($state);
            }

            $endpoint = "https://api.github.com/repos/KikiKari/OpenClaw/contents/" . rawurlencode($name);
            $url = $endpoint . "?ref=gateway1-abstractions";
            $request = new HttpRequest($url, ['headers' => $headers]);
            try {
                $response = $opener($request, 60);
                $existing = json_decode($response->getBody(), true);
            } catch (Exception $e) {
                if ($e instanceof HttpRequestException && $e->getCode() === 404) {
                    $existing = null;
                } else {
                    throw $e;
                }
            }

            $same = function ($existing) use ($data): bool {
                return is_array($existing) &&
                    ($existing['encoding'] ?? '') === 'base64' &&
                    base64_decode($existing['content'] ?? '') === $data;
            };

            if ($name === 'STATUS.md' && $existing !== null && !$same($existing)) {
                $sha = $existing['sha'] ?? '';
                if (!is_string($sha) || $sha === '') {
                    throw new ValueError('missing remote status version');
                }

                $body = json_encode([
                    'message' => 'Update abstraction status',
                    'branch' => 'gateway1-abstractions',
                    'content' => base64_encode($data),
                    'sha' => $sha
                ]);

                $request = new HttpRequest($endpoint, [
                    'headers' => $headers,
                    'method' => 'PUT',
                    'body' => $body
                ]);
                mark_uncertain($name, $expected, $state, $save);
                $response = $opener($request, 60);
                $receipt = json_decode($response->getBody(), true);
                remember_publication($receipt, $state, $save);
                clear_uncertain($name, $state, save);
            } elseif ($existing !== null && !$same($existing)) {
                $pathInfo = pathinfo($name);
                $alternate = $pathInfo['dirname'] . '/' . $pathInfo['filename'] . '_' . substr($expected, 0, 12) . ($pathInfo['extension'] ? '.' . $pathInfo['extension'] : '');
                $url = "https://api.github.com/repos/KikiKari/OpenClaw/contents/" . rawurlencode($alternate) . "?ref=gateway1-abstractions";
                $request = new HttpRequest($url, ['headers' => $headers]);
                try {
                    $response = $opener($request, 60);
                    $existingAlternate = json_decode($response->getBody(), true);
                } catch (Exception $e) {
                    if ($e instanceof HttpRequestException && $e->getCode() === 404) {
                        $existingAlternate = null;
                    } else {
                        throw $e;
                    }
                }

                if ($existingAlternate !== null && !$same($existingAlternate)) {
                    throw new ValueError("remote artifact conflict");
                }
            }

            if ($existing === null) {
                $body = json_encode([
                    'message' => 'Publish script abstraction',
                    'branch' => 'gateway1-abstractions',
                    'content' => base64_encode($data)
                ]);

                $request = new HttpRequest($endpoint, [
                    'headers' => $headers,
                    'method' => 'PUT',
                    'body' => $body
                ]);
                mark_uncertain($name, $expected, $state, $save);
                $response = $opener($request, 60);
                $receipt = json_decode($response->getBody(), true);
                remember_publication($receipt, $state, $save);
                clear_uncertain($name, $state, $save);
            }

            unset($pending[$name]);
            $save($state);
        } catch (Throwable $e) {
            $success = false;
        }
    }

    if ($sync !== null && !$synced) {
        try {
            $sync($root);
        } catch (Throwable $e) {
            $success = false;
        }
    }

    return $success;
}

// Helper classes and functions

class Path
{
    public static function resolve(string $path, int $levels = 0): string
    {
        $path = realpath($path);
        if ($path === false) {
            throw new RuntimeException("Path does not exist: $path");
        }
        if ($levels > 0) {
            for ($i = 0; $i < $levels; $i++) {
                $path = dirname($path);
            }
        }
        return $path;
    }

    public static function join(string ...$parts): string
    {
        return implode(DIRECTORY_SEPARATOR, $parts);
    }

    public static function relative(string $path, string $base): string
    {
        $path = realpath($path);
        $base = realpath($base);
        if ($path === false || $base === false) {
            throw new RuntimeException("Invalid path or base");
        }

        $path = str_replace('\\', '/', $path);
        $base = str_replace('\\', '/', $base);

        if (strpos($path, $base . '/') !== 0 && $path !== $base) {
            throw new RuntimeException("Path is not relative to base");
        }

        $relative = substr($path, strlen($base));
        $relative = ltrim($relative, '/');
        return $relative ?: '.';
    }
}

class HttpRequestException extends RuntimeException
{
    public $code;

    public function __construct(string $message, int $code = 0, Throwable $previous = null)
    {
        parent::__construct($message, $code, $previous);
        $this->code = $code;
    }
}

class HttpRequest
{
    private $url;
    private $options;

    public function __construct(string $url, array $options = [])
    {
        $this->url = $url;
        $this->options = $options;
    }

    public function getOptions(): array
    {
        return $this->options;
    }

    public function getUrl(): string
    {
        return $this->url;
    }
}

function default_opener(HttpRequest $request, int $timeout = 60): string
{
    $url = $request->getUrl();
    $options = $request->getOptions();

    $headers = [];
    foreach ($options['headers'] ?? [] as $header) {
        $headers[] = $header;
    }

    $contextOptions = [
        'http' => [
            'method' => $options['method'] ?? 'GET',
            'header' => implode("\r\n", $headers),
            'timeout' => $timeout,
        ]
    ];

    if (isset($options['body'])) {
        $contextOptions['http']['content'] = $options['body'];
    }

    $context = stream_context_create($contextOptions);
    $result = file_get_contents($url, false, $context);

    if ($result === false) {
        $http_response_header = $http_response_header ?? [];
        $code = 0;
        foreach ($http_response_header as $header) {
            if (preg_match('/HTTP\/\d+\.\d+\s+(\d+)/', $header, $matches)) {
                $code = (int)$matches[1];
                break;
            }
        }
        throw new HttpRequestException("HTTP request failed", $code);
    }

    return $result;
}

// Simulated module function
function abstractions_observation_queue_enqueue(string $repo, string $sha, string $gateway): void
{
    // Placeholder for the actual implementation
    // In the original Python code, this would call a function from observation_queue.py
}
