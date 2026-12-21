<?php
// abstraction-provenance: {"artifact_sha256": "c4926c3f0d4fffb9abb8d1d0bb6b36f03a3593c0196e47813d54207f0323b612", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "php"}
// wait-for-text.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
// auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
function usage(): void
{
    echo <<<'USAGE'
Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help
USAGE;
    echo "\n";
}

function commandExists(string $name): bool
{
    $path = getenv('PATH') ?: '';
    foreach (explode(PATH_SEPARATOR, $path) as $directory) {
        $directory = $directory === '' ? '.' : $directory;
        if (is_file($directory . DIRECTORY_SEPARATOR . $name)
            && is_executable($directory . DIRECTORY_SEPARATOR . $name)) {
            return true;
        }
    }
    return false;
}

function capturePane(string $target, string $lines): string
{
    $process = @proc_open(
        ['tmux', 'capture-pane', '-p', '-J', '-t', $target, '-S', '-' . $lines],
        [
            0 => ['file', '/dev/null', 'r'],
            1 => ['pipe', 'w'],
            2 => ['file', '/dev/null', 'w'],
        ],
        $pipes
    );

    if (!is_resource($process)) {
        return '';
    }

    $output = stream_get_contents($pipes[1]);
    fclose($pipes[1]);
    proc_close($process);

    return rtrim($output === false ? '' : $output, "\n");
}

function matchesPattern(string $text, string $pattern, string $grepFlag): bool
{
    $process = @proc_open(
        ['grep', $grepFlag, '--', $pattern],
        [
            0 => ['pipe', 'r'],
            1 => ['file', '/dev/null', 'w'],
            2 => ['file', '/dev/null', 'w'],
        ],
        $pipes
    );

    if (!is_resource($process)) {
        return false;
    }

    $input = $text . "\n";
    $length = strlen($input);
    $written = 0;

    while ($written < $length) {
        $count = @fwrite($pipes[0], substr($input, $written));
        if ($count === false || $count === 0) {
            break;
        }
        $written += $count;
    }

    fclose($pipes[0]);
    return proc_close($process) === 0;
}

$target = '';
$pattern = '';
$grepFlag = '-E';
$timeout = '15';
$interval = '0.5';
$lines = '1000';

$args = $argv;
array_shift($args);

for ($i = 0, $count = count($args); $i < $count;) {
    $option = $args[$i];

    switch ($option) {
        case '-t':
        case '--target':
            $target = $args[$i + 1] ?? '';
            $i += 2;
            break;

        case '-p':
        case '--pattern':
            $pattern = $args[$i + 1] ?? '';
            $i += 2;
            break;

        case '-F':
        case '--fixed':
            $grepFlag = '-F';
            $i++;
            break;

        case '-T':
        case '--timeout':
            $timeout = $args[$i + 1] ?? '';
            $i += 2;
            break;

        case '-i':
        case '--interval':
            $interval = $args[$i + 1] ?? '';
            $i += 2;
            break;

        case '-l':
        case '--lines':
            $lines = $args[$i + 1] ?? '';
            $i += 2;
            break;

        case '-h':
        case '--help':
            usage();
            exit(0);

        default:
            fwrite(STDERR, "Unknown option: {$option}\n");
            usage();
            exit(1);
    }
}

if ($target === '' || $pattern === '') {
    fwrite(STDERR, "target and pattern are required\n");
    usage();
    exit(1);
}

if (!preg_match('/^[0-9]+$/D', $timeout)) {
    fwrite(STDERR, "timeout must be an integer number of seconds\n");
    exit(1);
}

if (!preg_match('/^[0-9]+$/D', $lines)) {
    fwrite(STDERR, "lines must be an integer\n");
    exit(1);
}

if (!commandExists('tmux')) {
    fwrite(STDERR, "tmux not found in PATH\n");
    exit(1);
}

$deadline = time() + (int) $timeout;

while (true) {
    $paneText = capturePane($target, $lines);

    if (matchesPattern($paneText, $pattern, $grepFlag)) {
        exit(0);
    }

    if (time() >= $deadline) {
        fwrite(STDERR, "Timed out after {$timeout}s waiting for pattern: {$pattern}\n");
        fwrite(STDERR, "Last {$lines} lines from {$target}:\n");
        fwrite(STDERR, $paneText . "\n");
        exit(1);
    }

    $process = @proc_open(
        ['sleep', $interval],
        [
            0 => ['file', '/dev/null', 'r'],
            1 => ['file', '/dev/null', 'w'],
            2 => ['file', 'php://stderr', 'w'],
        ],
        $pipes
    );

    if (!is_resource($process)) {
        exit(127);
    }

    $sleepStatus = proc_close($process);
    if ($sleepStatus !== 0) {
        exit($sleepStatus);
    }
}
