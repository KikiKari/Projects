<?php
// abstraction-provenance: {"artifact_sha256": "476ccd0bbd0588f4c36033c45eb102f827118273f156b0d07840a92274488a76", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "php"}
// tiktok-check-profile.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
$rawUsername = isset($argv[1]) ? $argv[1] : null;

if (!$rawUsername) {
    fwrite(STDERR, "Usage: php tiktok-check-profile.php <username>\n");
    exit(1);
}

$username = preg_replace('/^@+/', '', $rawUsername);

if ($username === '') {
    fwrite(STDERR, "Username must not be empty\n");
    exit(1);
}

function rejectBusyNode()
{
    $rawLimit = getenv('TIKTOK_MAX_LOAD_PER_CPU');
    $limit = ($rawLimit === false || trim($rawLimit) === '') ? 0.0 : (float) $rawLimit;

    if (!is_finite($limit) || $limit <= 0) {
        return;
    }

    $cpuCount = 1;
    $cpuInfo = @file_get_contents('/proc/cpuinfo');

    if ($cpuInfo !== false && preg_match_all('/^processor\s*:/m', $cpuInfo, $matches)) {
        $cpuCount = max(1, count($matches[0]));
    } else {
        $detected = @shell_exec('getconf _NPROCESSORS_ONLN 2>/dev/null');
        if (is_string($detected) && (int) trim($detected) > 0) {
            $cpuCount = (int) trim($detected);
        }
    }

    $loads = function_exists('sys_getloadavg') ? sys_getloadavg() : false;
    $normalizedLoad = ($loads !== false && isset($loads[0])) ? $loads[0] / $cpuCount : 0.0;

    if ($normalizedLoad > $limit) {
        fwrite(STDERR, sprintf("NODE_BUSY normalizedLoad=%.2f limit=%s\n", $normalizedLoad, number_format($limit, 2, '.', '')));
        exit(75);
    }
}

function timestampIso()
{
    $now = microtime(true);
    $seconds = (int) floor($now);
    $milliseconds = (int) floor(($now - $seconds) * 1000);

    return gmdate('Y-m-d\TH:i:s', $seconds) . sprintf('.%03dZ', $milliseconds);
}

function driverRequest($baseUrl, $method, $path, $payload = null)
{
    $headers = "Accept: application/json\r\n";

    $options = array(
        'http' => array(
            'method' => $method,
            'header' => $headers,
            'timeout' => 35,
            'ignore_errors' => true
        )
    );

    if ($payload !== null) {
        $options['http']['header'] .= "Content-Type: application/json; charset=utf-8\r\n";
        $options['http']['content'] = json_encode($payload);
    }

    $context = stream_context_create($options);
    $body = @file_get_contents($baseUrl . $path, false, $context);
    $status = 0;

    if (isset($http_response_header) && preg_match('/\s(\d{3})\s/', $http_response_header[0], $matches)) {
        $status = (int) $matches[1];
    }

    if ($body === false) {
        throw new RuntimeException('Unable to communicate with ChromeDriver');
    }

    $decoded = json_decode($body, true);

    if (!is_array($decoded)) {
        throw new RuntimeException('Invalid response from ChromeDriver');
    }

    if ($status >= 400 || (isset($decoded['value']['error']) && $decoded['value']['error'])) {
        $message = isset($decoded['value']['message']) ? $decoded['value']['message'] : 'ChromeDriver request failed';
        throw new RuntimeException($message);
    }

    return isset($decoded['value']) ? $decoded['value'] : null;
}

function waitForDriver($baseUrl, $process)
{
    $deadline = microtime(true) + 10;

    while (microtime(true) < $deadline) {
        if (is_resource($process) && proc_get_status($process)['running'] === false) {
            throw new RuntimeException('ChromeDriver could not be started');
        }

        $context = stream_context_create(array('http' => array('timeout' => 1, 'ignore_errors' => true)));
        $response = @file_get_contents($baseUrl . '/status', false, $context);

        if ($response !== false) {
            $decoded = json_decode($response, true);
            if (is_array($decoded) && !empty($decoded['value']['ready'])) {
                return;
            }
        }

        usleep(200000);
    }

    throw new RuntimeException('Timed out waiting for ChromeDriver');
}

function elementIsVisible($element)
{
    if (!$element) {
        return false;
    }

    return (bool) $element->isDisplayed();
}

function checkLiveStatus($username)
{
    $driverProcess = null;
    $sessionId = null;
    $baseUrl = null;

    try {
        $port = random_int(20000, 50000);
        $baseUrl = 'http://127.0.0.1:' . $port;
        $driverBinary = getenv('CHROMEDRIVER');
        if ($driverBinary === false || $driverBinary === '') {
            $driverBinary = 'chromedriver';
        }

        $command = escapeshellarg($driverBinary) . ' --port=' . $port . ' --allowed-ips=127.0.0.1 >/dev/null 2>&1';
        $driverProcess = proc_open($command, array(
            0 => array('file', '/dev/null', 'r'),
            1 => array('file', '/dev/null', 'w'),
            2 => array('file', '/dev/null', 'w')
        ), $pipes);

        if (!is_resource($driverProcess)) {
            throw new RuntimeException('Unable to start ChromeDriver');
        }

        waitForDriver($baseUrl, $driverProcess);

        $session = driverRequest($baseUrl, 'POST', '/session', array(
            'capabilities' => array(
                'alwaysMatch' => array(
                    'browserName' => 'chrome',
                    'goog:chromeOptions' => array(
                        'args' => array(
                            '--headless=new',
                            '--no-sandbox',
                            '--disable-dev-shm-usage',
                            '--window-size=1920,1080',
                            '--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
                        )
                    )
                )
            )
        ));

        if (is_array($session) && isset($session['sessionId'])) {
            $sessionId = $session['sessionId'];
        }

        if (!$sessionId) {
            throw new RuntimeException('ChromeDriver did not create a browser session');
        }

        driverRequest($baseUrl, 'POST', '/session/' . rawurlencode($sessionId) . '/goog/cdp/execute', array(
            'cmd' => 'Emulation.setDeviceMetricsOverride',
            'params' => array('width' => 1920, 'height' => 1080, 'deviceScaleFactor' => 1, 'mobile' => false)
        ));

        driverRequest($baseUrl, 'POST', '/session/' . rawurlencode($sessionId) . '/url', array(
            'url' => 'https://www.tiktok.com/@' . $username
        ));

        sleep(2);

        $firstCookieClick = <<<'JS'
const buttons = Array.from(document.querySelectorAll('button, [data-e2e="cookie-banner-accept"]'));
const found = buttons.find(el => {
  const text = (el.innerText || el.textContent || '').trim();
  return /^(Verstanden|Accept)$/i.test(text) || el.getAttribute('data-e2e') === 'cookie-banner-accept';
});
if (found) { found.click(); return true; }
return false;
JS;

        if (driverRequest($baseUrl, 'POST', '/session/' . rawurlencode($sessionId) . '/execute/sync', array(
            'script' => $firstCookieClick,
            'args' => array()
        ))) {
            sleep(1);
        }

        $cookieSelectors = array(
            array('selector' => 'button', 'text' => 'Akzeptieren'),
            array('selector' => 'button', 'text' => 'Alle akzeptieren'),
            array('selector' => 'button', 'text' => 'Allow all'),
            array('selector' => 'button', 'text' => 'Accept all'),
            array('selector' => 'button.TUXButton', 'text' => 'Accept'),
            array('selector' => '[data-testid="cookie-policy-banner-accept"]', 'text' => null)
        );

        foreach ($cookieSelectors as $cookieSelector) {
            $clicked = driverRequest($baseUrl, 'POST', '/session/' . rawurlencode($sessionId) . '/execute/sync', array(
                'script' => <<<'JS'
const selector = arguments[0];
const expected = arguments[1];
const elements = Array.from(document.querySelectorAll(selector));
const found = elements.find(el => expected === null || (el.innerText || el.textContent || '').trim().includes(expected));
if (found) { found.click(); return true; }
return false;
JS,
                'args' => array($cookieSelector['selector'], $cookieSelector['text'])
            ));

            if ($clicked) {
                usleep(500000);
                break;
            }
        }

        sleep(3);

        try {
            $deadline = microtime(true) + 5;
            while (microtime(true) < $deadline) {
                $state = driverRequest($baseUrl, 'POST', '/session/' . rawurlencode($sessionId) . '/execute/sync', array(
                    'script' => 'return document.readyState;',
                    'args' => array()
                ));

                if ($state === 'complete') {
                    break;
                }

                usleep(200000);
            }
        } catch (Throwable $ignored) {
        }

        sleep(2);

        if (getenv('DEBUG') === '1') {
            $screenshot = driverRequest($baseUrl, 'GET', '/session/' . rawurlencode($sessionId) . '/screenshot');
            if (is_string($screenshot)) {
                @file_put_contents('/tmp/tiktok-' . $username . '.png', base64_decode($screenshot));
            }
        }

        $indicators = driverRequest($baseUrl, 'POST', '/session/' . rawurlencode($sessionId) . '/execute/sync', array(
            'script' => <<<'JS'
const scopes = Array.from(document.querySelectorAll('[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]'));
const descendants = selector => scopes.flatMap(scope => Array.from(scope.querySelectorAll(selector)));
const visible = el => {
  if (!el) return false;
  const style = window.getComputedStyle(el);
  const rect = el.getBoundingClientRect();
  return style.display !== 'none' && style.visibility !== 'hidden' && rect.width > 0 && rect.height > 0;
};
const liveIcon = descendants('[data-e2e="live-icon"]').some(visible);
const liveBadge = descendants('*').some(el =>
  (el.innerText || el.textContent || '').trim() !== '' &&
  (el.innerText || el.textContent || '').trim().toUpperCase() === 'LIVE' &&
  visible(el)
);
const imageSelectors = [
  'img[data-e2e="avatar"]',
  'div[data-e2e="profile-avatar"] img',
  '[data-e2e="creator-page-header"] img[alt*="profile"]'
];
let liveBorder = false;
for (const selector of imageSelectors) {
  const image = document.querySelector(selector);
  if (!image) continue;
  const style = window.getComputedStyle(image);
  const parentStyle = image.parentElement ? window.getComputedStyle(image.parentElement) : null;
  const colors = [
    style.borderColor,
    style.outlineColor,
    parentStyle ? parentStyle.borderColor : null
  ];
  for (const color of colors) {
    if (color && (color.includes('255') || color.includes('red') || color.includes('rgb(254') || color.includes('fe2c55') || color.includes('#fe2c'))) {
      liveBorder = true;
      break;
    }
  }
  if (style.boxShadow && (style.boxShadow.includes('255') || style.boxShadow.includes('254'))) {
    liveBorder = true;
  }
  if (liveBorder) break;
}
const liveLink = document.querySelector(`a[href*="/@${arguments[0]}/live"]`) !== null;
const liveIndicator = descendants('[class*="live-indicator"], div[class*="LiveBadge"]').some(visible);
return { liveIcon, liveBadge, liveBorder, liveLink, liveIndicator };
JS,
            'args' => array($username)
        ));

        $liveIconVisible = !empty($indicators['liveIcon']);
        $liveBadgeVisible = !empty($indicators['liveBadge']);
        $hasLiveBorder = !empty($indicators['liveBorder']);
        $hasLiveLink = !empty($indicators['liveLink']);
        $liveIndicatorVisible = !empty($indicators['liveIndicator']);
        $isLive = $liveIconVisible || $liveBadgeVisible || $hasLiveBorder || $hasLiveLink || $liveIndicatorVisible;

        echo json_encode(array(
            'username' => $username,
            'isLive' => $isLive,
            'timestamp' => timestampIso(),
            'indicators' => array(
                'liveIcon' => $liveIconVisible,
                'liveBadge' => $liveBadgeVisible,
                'liveBorder' => $hasLiveBorder,
                'liveLink' => $hasLiveLink,
                'liveIndicator' => $liveIndicatorVisible
            )
        ), JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";

        driverRequest($baseUrl, 'DELETE', '/session/' . rawurlencode($sessionId));
        $sessionId = null;

        return $isLive;
    } catch (Throwable $error) {
        if ($sessionId && $baseUrl) {
            try {
                driverRequest($baseUrl, 'DELETE', '/session/' . rawurlencode($sessionId));
            } catch (Throwable $ignored) {
            }
        }

        $stack = $error->getTraceAsString();
        fwrite(STDERR, json_encode(array(
            'error' => true,
            'message' => $error->getMessage(),
            'stack' => $stack,
            'timestamp' => timestampIso()
        ), JSON_UNESCAPED_SLASHES) . "\n");

        exit(1);
    } finally {
        if (is_resource($driverProcess)) {
            proc_terminate($driverProcess);
            proc_close($driverProcess);
        }
    }
}

rejectBusyNode();

$isLive = checkLiveStatus($username);
exit($isLive ? 0 : 1);
