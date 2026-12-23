<?php
// abstraction-provenance: {"artifact_sha256": "ae4e6fef96992137a705f91662d4b37bc70b8b3fe64a2f6ca147e3288ba24ec4", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "php"}
// test_extension.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

function check(bool $condition, string $message = 'Assertion failed'): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function readFileStrict(string $path): string
{
    $contents = file_get_contents($path);
    check($contents !== false, "Unable to read file: {$path}");
    return $contents;
}

function runProcess(array $command, ?string $stdin = null): void
{
    $descriptors = [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ];
    $process = proc_open($command, $descriptors, $pipes);
    check(is_resource($process), 'Unable to start process: ' . implode(' ', $command));

    if ($stdin !== null) {
        fwrite($pipes[0], $stdin);
    }
    fclose($pipes[0]);

    $stdout = stream_get_contents($pipes[1]);
    fclose($pipes[1]);
    $stderr = stream_get_contents($pipes[2]);
    fclose($pipes[2]);

    $status = proc_close($process);
    if ($stdout !== '') {
        echo $stdout;
    }
    if ($stderr !== '') {
        fwrite(STDERR, $stderr);
    }
    check($status === 0, 'Process failed with status ' . $status . ': ' . implode(' ', $command));
}

$root = dirname(__DIR__);
$extension = $root . DIRECTORY_SEPARATOR . 'browser-extension';
$manifest = json_decode(readFileStrict($extension . DIRECTORY_SEPARATOR . 'manifest.json'), true, 512, JSON_THROW_ON_ERROR);
$node = getenv('NODE_BINARY') ?: 'node';

check($manifest['manifest_version'] === 3);
check($manifest['version'] === '0.8.2');

foreach (['sidePanel', 'webRequest', 'tabCapture', 'offscreen'] as $permission) {
    check(in_array($permission, $manifest['permissions'], true), "Missing permission: {$permission}");
}
foreach (['http://127.0.0.1/*', 'http://localhost/*'] as $permission) {
    check(in_array($permission, $manifest['host_permissions'], true), "Missing host permission: {$permission}");
}
foreach (['cookies', 'webRequestBlocking', 'nativeMessaging'] as $permission) {
    check(!in_array($permission, $manifest['permissions'], true), "Unexpected permission: {$permission}");
}
check($manifest['content_scripts'][0]['js'][0] === 'vendor-mpegts.js');

$vendorPath = $extension . DIRECTORY_SEPARATOR . 'vendor-mpegts.js';
check(is_file($vendorPath));
check(is_file($extension . DIRECTORY_SEPARATOR . 'vendor-mpegts.LICENSE.txt'));
check(is_file($extension . DIRECTORY_SEPARATOR . 'vendor-mpegts.NOTICE.md'));
check(strtoupper(hash_file('sha256', $vendorPath)) === '0786F9AF6780822FF29240259A73B07ED7BC479BC44966E49418DD38213B8064');

$mobileBridge = readFileStrict($root . DIRECTORY_SEPARATOR . 'mobile-shared' . DIRECTORY_SEPARATOR . 'webview-bridge.js');
check(str_contains($mobileBridge, 'location.hostname !== "www.tiktok.com"'));
check(!str_contains($mobileBridge, 'document.cookie'));
check(str_contains($mobileBridge, 'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400'));
check(str_contains($mobileBridge, '"set-auto-reconnect"'));
check(str_contains($mobileBridge, '"set-limiter"'));

$manifestFiles = [
    $manifest['background']['service_worker'],
    $manifest['side_panel']['default_path'],
];
foreach ($manifest['content_scripts'] as $contentScript) {
    foreach ($contentScript['js'] as $script) {
        $manifestFiles[] = $script;
    }
}
foreach ($manifestFiles as $relative) {
    check(is_file($extension . DIRECTORY_SEPARATOR . $relative), "Missing manifest file: {$relative}");
}

$scripts = glob($extension . DIRECTORY_SEPARATOR . '*.js') ?: [];
foreach ($scripts as $scriptPath) {
    $name = basename($scriptPath);
    $source = readFileStrict($scriptPath);

    if ($name === 'peak-limiter-worklet.js') {
        runProcess([$node, '--check', '--input-type=module'], $source);
    } else {
        runProcess([$node, '-e', 'new (require("vm").Script)(require("fs").readFileSync(0, "utf8"), {filename: process.argv[1]})', $name], $source);
    }

    check(!preg_match('/\beval\s*\(/', $source), "{$name} contains eval()");
    check(!preg_match('/new\s+Function\s*\(/', $source), "{$name} contains new Function()");
    check(!preg_match('/\.innerHTML\s*=/', $source), "{$name} assigns innerHTML");
}

$background = readFileStrict($extension . DIRECTORY_SEPARATOR . 'background.js');
$content = readFileStrict($extension . DIRECTORY_SEPARATOR . 'content.js');
$hook = readFileStrict($extension . DIRECTORY_SEPARATOR . 'hook.js');
$sidepanel = readFileStrict($extension . DIRECTORY_SEPARATOR . 'sidepanel.js');
$protoMain = readFileStrict($extension . DIRECTORY_SEPARATOR . 'proto-main.js');
$panelHtml = readFileStrict($extension . DIRECTORY_SEPARATOR . 'sidepanel.html');
$panelCss = readFileStrict($extension . DIRECTORY_SEPARATOR . 'sidepanel.css');
$offscreen = readFileStrict($extension . DIRECTORY_SEPARATOR . 'offscreen.js');
$popupGuard = readFileStrict($extension . DIRECTORY_SEPARATOR . 'popup-guard.js');

$backgroundChecks = [
    'const MAX_CHAT = 500;',
    'case "TLC_CHAT_MESSAGE"',
    'case "TLC_GET_PLAYER_STATE"',
    'case "TLC_CLEAR_CHAT"',
    'case "TLC_REFRESH_PAGE_INFO"',
    'case "TLC_SCAN_RECOMMENDATIONS"',
    'case "TLC_CANCEL_RECOMMENDATION_SCAN"',
    'case "TLC_RECOMMENDATION_SCAN_PROGRESS"',
    'recommendationScan: emptyRecommendationScan()',
    'case "TLC_FORCE_PROFILE"',
    'case "TLC_OPEN_EMBED_LIVE"',
    'case "TLC_SET_MUTE"',
    'case "TLC_GIFT_MESSAGE"',
    'case "TLC_SET_AUTOSTART"',
    'case "TLC_SET_QUICK_RECOVER"',
    'case "TLC_QUICK_RECOVER"',
    'case "TLC_PLAYER_STATE_PUSH"',
    'case "TLC_GET_DEBUG_REPORT"',
    'function normalizePlayerState',
    'function openEmbedLive',
    'function ensureEmbedChatSource',
    'quickRecoverSeconds: 3',
    'function resetPageIdentityIfChanged',
    'function profileMatchesHandle',
    'universalCaptionApiKeyConfigured',
    'ensureOffscreenDocument',
    'SERVICE_INSTALL_KEY',
    'expectedProtocolHandler',
    'pairingConfigured',
    'auddTokenConfigured',
    'crypto.getRandomValues',
    'case "TLC_GET_CAPTION_RAW_EXPORT"',
    'schema: "tiktok-live-companion-caption-raw-v1"',
];
foreach ($backgroundChecks as $text) {
    check(str_contains($background, $text), "background.js missing: {$text}");
}
foreach (['vlcReplacement', 'speechAndChatSettings', 'rawJsonExportAvailable', 'jsonLinesExportAvailable', 'songRecognition', 'topChatters', 'playerQuickRecovery'] as $text) {
    check(str_contains($background, $text), "Debug component missing: {$text}");
}
check(!str_contains($background, 'const MAX_DEBUG'));
check(!str_contains($background, 'raw: state'));
check(!str_contains($background, 'reason: "throttled"'));

$contentChecks = [
    'function isLivePage()',
    '^\\/@[^/]+\\/live',
    '^\\/embed\\/live',
    'function quickRecoverReason',
    'let quickRecoverArmed = false',
    'const POPUP_GUARD_GRACE_MS = 40;',
    'const QUICK_RECOVER_INTERVAL_MS = 40;',
    'const QUICK_RECOVER_CONFIRM_MS = 3000;',
    'function playMediaFallback',
    'attemptedMediaFallbackUrls',
    'globalThis.mpegts.createPlayer',
    'enableWorker: false',
    'function certifiedSvgBadge',
    'root.querySelectorAll("svg")',
    'function liveProBadgePresent',
    'function sponsoredContentBadgePresent',
    'function paidPartnershipBadgePresent',
    'function elementTextBundle',
    'function collectRecommendedSummary',
    'function collectProfileFromHover',
    'captureStream',
    'createMediaStreamSource',
    'audio-context-resume-deferred',
    'function quickRecoverReason',
    'function mediaRecoveryReason',
];
foreach ($contentChecks as $text) {
    check(str_contains($content, $text), "content.js missing: {$text}");
}
check(!str_contains($content, 'limiterMakeupCompensation'));
check(!str_contains($content, 'QUICK_RECOVER_LOCAL_PLAY_MS'));
check(!str_contains($content, 'video.volume > cap'));
check(!str_contains($content, 'Lautstärkedeckel'));
check(!str_contains($content, 'credentials: "include"'));

$sidepanelChecks = [
    'function activateSpeech',
    'function persistSpeechEnabled',
    'function booleanValue',
    'function renderRecommendations',
    'core.sortRecommendations',
    'function renderChatHistory',
    'slice(-500).reverse()',
    'function scheduleAutoChatRefresh',
    'function sherpaSpeechVoices',
    'function installSherpaVoices',
    'function hasGermanSpecialChars',
    'function audienceSelectActive',
    'DEFAULT_SERVICE_URL',
    '/v1/config/audd-token',
    '/v1/sherpa/install',
    '/v1/vlc/status',
    '/v1/vlc/install',
    'AudD API-Token Trail Plan (Songerkennung)',
    'Pairing-Code wurde nicht gespeichert',
    'function renderChatHistory',
];
foreach ($sidepanelChecks as $text) {
    check(str_contains($sidepanel, $text), "sidepanel.js missing: {$text}");
}
check(!str_contains($sidepanel, 'CURATED_VOICE_PATTERNS'));
check(!str_contains($sidepanel, 'BLOCKED_VOICE_NAMES'));
check(!str_contains($sidepanel, 'curatedSpeechVoices'));
check(!str_contains($sidepanel, 'await installVlcIfNeeded()'));

foreach ([
    'currentLiveHandle',
    '^\\/@([^/]+)\\/live',
    '^\\/embed\\/live',
] as $text) {
    check(str_contains($hook, $text), "hook.js missing: {$text}");
}
check(str_contains($protoMain, 'else if (!root[protoKey])'));
check(str_contains($popupGuard, 'keepwatching'));
check(str_contains($popupGuard, '^\\/embed\\/live'));
check(str_contains($offscreen, 'TLC_OFFSCREEN_SPEAK'));
check(str_contains($offscreen, 'TLC_OFFSCREEN_CANCEL'));

$htmlChecks = [
    'id="quick-recover-seconds"',
    'min="1" max="59"',
    'id="page-info-heading"',
    'id="top-chatters-heading"',
    'id="hook-heading"',
    'id="caption-heading"',
    'id="song-heading"',
    'id="chat-led"',
    'id="speech-led"',
    'id="speech-volume"',
    'id="hook-led"',
    'id="limiter-enabled"',
    'id="refresh-page-info"',
    'id="force-page-info"',
    'id="top-chatters"',
    'id="top-chatters-more"',
    'id="top-chatters-reset"',
    'id="recommendation-limit"',
    'min="1" max="300"',
    'id="scan-recommendations"',
    'id="cancel-recommendations"',
    'id="recommendation-progress"',
    'aria-live="polite"',
    'id="recommendation-modal"',
    'id="audience-modal"',
    'id="chat-history-modal"',
    'id="speech-settings-modal"',
    'id="speech-language"',
    'id="speech-voice"',
    'id="audd-token"',
    'id="pairing-code"',
    'id="universal-caption-api-key"',
    'id="export-caption-raw"',
    'id="sherpa-action" class="secondary">Sherpa</button>',
    'id="open-embed-live"',
    'id="open-normal-live"',
    'id="player-vlc-frame"',
    'id="debug-enabled"',
    'id="export-debug"',
    'id="toggle-hook"',
    'id="speak-names"',
    'id="shorten-names"',
    'id="recognize-song"',
    'id="hook-autostart"',
    'id="quick-recover"',
];
foreach ($htmlChecks as $text) {
    check(str_contains($panelHtml, $text), "sidepanel.html missing: {$text}");
}
check(strpos($panelHtml, 'id="page-info-heading"') > strpos($panelHtml, 'id="top-chatters-heading"'));
check(strpos($panelHtml, 'id="page-info-heading"') < strpos($panelHtml, 'id="hook-heading"'));
check(strpos($panelHtml, 'id="caption-heading"') > strpos($panelHtml, 'id="hook-heading"'));
check(strpos($panelHtml, 'id="song-heading"') > strpos($panelHtml, 'id="player-heading"'));
check(strpos($panelHtml, 'id="stats-heading"') < strpos($panelHtml, 'id="hook-heading"'));
check(strpos($panelHtml, 'id="recommendations-section"') < strpos($panelHtml, 'id="caption-heading"'));
check(strpos($panelHtml, 'id="speech-language"') > strpos($panelHtml, 'id="speech-settings-modal"'));
check(strpos($panelHtml, 'id="speech-voice"') > strpos($panelHtml, 'id="speech-settings-modal"'));

foreach ([
    "Lautstärke, Spitzenpegel und Schutzstärke werden als positive Werte von 0 bis 100 angezeigt.",
    "Nach einem Klick werden etwa 12 Sekunden Tab-Audio über den lokalen Dienst an AudD übertragen. Anbietergebühren können anfallen.",
    "Kein Untertitelschalter gefunden. TikTok stellt für diesen Stream derzeit keine native Untertitelfunktion bereit.",
    "Der Hook wird vor dem Player-Code gesetzt. Der aktuelle Tab wird danach neu geladen.",
    "Refresh leert nur die flüchtigen Daten dieses Tabs, aktiviert den Hook erneut und lädt TikTok ohne Seitencache. Cookies bleiben unverändert.",
    "Follows werden ab Hook-Start gezählt.",
    "Der WebSocket-Hook liefert die Werte nach dem Neuladen des Streams.",
    "dBFS ist ein digitaler Signalpegel",
    "Der Export entfernt Werte signierter URL-Parameter",
    "Bitte einen TikTok-Tab aktivieren.",
    "Das Seitenpanel arbeitet nur auf https://www.tiktok.com/.",
    "Hook vorgemerkt; Tab wird neu geladen.",
    "Hook dauerhaft vorgemerkt",
    "Untertitelschalter gefunden",
    "Untertitelschalter nicht gefunden",
    "Verfügbare Bildqualitäten",
    'id="quality-list"',
    'id="quality-count"',
    'id="quality-action-status"',
    'id="quick-recover-help"',
    'id="caption-export-privacy"',
    'id="debug-export-privacy"',
    '<p class="eyebrow">TikTok LIVE</p>',
    'Letzte Chatzeilen',
    'Untertitelstatus',
    '<h1>Companion</h1>',
] as $removedText) {
    check(!str_contains($panelHtml, $removedText), "sidepanel.html contains removed text: {$removedText}");
    check(!str_contains($sidepanel, $removedText), "sidepanel.js contains removed text: {$removedText}");
    check(!str_contains($content, $removedText), "content.js contains removed text: {$removedText}");
}

$coreTests = <<<'JS'
"use strict";
const assert = require("node:assert/strict");
const path = require("node:path");
const core = require(path.join(process.argv[1], "content-core.js"));
assert.equal(core.classifyMediaUrl("https://evil.example/stream.flv"), null);
assert.equal(core.QUALITY_LABELS.auto, "Automatisch");
assert.equal(core.sanitizeChatText("Hallo 😊 Welt ❤️"), "Hallo Welt");
assert.equal(core.wordCount("Hallo 😊 schöne Welt"), 3);
assert.equal(core.teamSuffixCandidate("Miimii tmm"), "tmm");
assert.equal(core.teamSuffixCandidate("Ben"), "");
assert.equal(core.contentHasToken("@Honey tmm wo is mein Tee?", "tmm"), true);
assert.equal(core.stripTeamTag("@Honey tmm wo is mein Tee?", "tmm"), "@Honey wo is mein Tee?");
assert.equal(core.shortenNickname("Anja Schaarschmidt89"), "Anja");
assert.equal(core.shortenNickname("Team Kimm"), "Team Kimm");
assert.equal(core.spokenNickname("user572838499281727393816181"), "user572");
assert.equal(core.collapseLaughter("hahahahahahhhhahhhaaaa Gott du Plemmi"), "haha Gott du Plemmi");
assert.equal(core.resolveSpeechLanguage("auto", "de"), "de-DE");
assert.equal(core.limiterStrengthToDbfs(0), -4);
assert.equal(core.limiterStrengthToDbfs(100), -30);
assert.equal(core.limiterDbfsToStrength(-30), 100);
assert.equal(core.composeSpeechText({author:"Miimii tmm",content:"@Stivinho danke"},{teamTag:"tmm"}), "Miimii sagt zu Stivinho danke");
assert.equal(core.gameEventSpeech({rawText:"Jacky hat 1 Boosterhandschuh gesendet"}), "Booster wurde gesetzt");
assert.equal(core.streamIdentityChanged({handle:"demo",roomId:"1"},{handle:"demo",roomId:"2"}), true);
assert.equal(core.liveHandleFromUrl("https://www.tiktok.com/@Demo/live"), "demo");
assert.equal(core.liveHandleFromUrl("https://www.tiktok.com/@demo"), "");
assert.equal(core.parseCompactCount("3,231"), 3231);
assert.equal(core.parseCompactCount("3.2K"), 3200);
assert.equal(core.parseCompactCount("nicht verfügbar"), null);
const recommendations = core.dedupeRecommendations([
  {handle:"@Alpha",displayName:"",title:"Erster Stream",viewerCount:null,url:"https://www.tiktok.com/@alpha/live",position:1},
  {handle:"alpha",displayName:"Alpha Live",viewerCount:123,viewerLabel:"123",position:2},
  {handle:"Beta",displayName:"Beta",viewerCount:500,url:"https://www.tiktok.com/@beta/live",position:3},
  {handle:"gamma",displayName:"Gamma",viewerCount:null,url:"https://www.tiktok.com/@gamma/live",position:2}
]);
assert.equal(recommendations.length, 3);
assert.equal(recommendations[0].displayName, "Alpha Live");
assert.deepEqual(core.sortRecommendations(recommendations).map(item => item.handle), ["alpha","gamma","beta"]);
assert.equal(core.sameParticipant({name:"Anja Schaarschmidt89"},{nickname:"Anja Schaarschmidt89"}), true);
assert.deepEqual(core.sortParticipants([
  {name:"Zed",messageCount:2,wordCount:7},
  {name:"Ada",messageCount:3,wordCount:2},
  {name:"Ben",messageCount:2,wordCount:9}
]).map(item => item.name), ["Ada","Ben","Zed"]);
assert.equal(core.mediaRecoveryReason({paused:true,readyState:4}), "video-paused");
assert.equal(core.mediaRecoveryReason({paused:false,readyState:1}), "video-not-ready");
assert.equal(core.mediaRecoveryReason({paused:true,readyState:4},{userPaused:true}), "");
JS;
runProcess([$node, '-e', $coreTests, $extension]);

$testDirectory = __DIR__;
runProcess([$node, '--test', $testDirectory . DIRECTORY_SEPARATOR . 'test_background_runtime.cjs']);
runProcess([$node, $testDirectory . DIRECTORY_SEPARATOR . 'test_sidepanel_player_guard.cjs']);
runProcess([$node, $testDirectory . DIRECTORY_SEPARATOR . 'test_vlc_switch.cjs']);
foreach (['test_external_speech_filter.cjs', 'test_issue_controls.cjs', 'test_voice_groups.cjs'] as $testFile) {
    runProcess([$node, $testDirectory . DIRECTORY_SEPARATOR . $testFile]);
}

printf(
    "PASS: manifest 0.8.2, %d scripts, chat speech composition, gifts, audience statistics, service controls and security guards\n",
    count($scripts)
);
