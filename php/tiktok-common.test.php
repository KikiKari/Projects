<?php
// abstraction-provenance: {"artifact_sha256": "a706fcc0de0c4bc24441cbc02bd67fe7b7f73d10186e2b5cb31bc8eecd0f8d15", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "php"}
// tiktok-common.test.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

require_once __DIR__ . '/tiktok-common.php';

use PHPUnit\Framework\TestCase;

final class TikTokCommonTest extends TestCase
{
    public function testNormalizeUsername(): void
    {
        $this->assertEquals('example_creator', normalizeUsername('@example_creator'));
        $this->assertEquals('example_creator', normalizeUsername(' example_creator '));
        $this->expectException(Exception::class);
        normalizeUsername('example_creator;id');
    }

    public function testLiveHrefSelectors(): void
    {
        $this->assertEquals([
            'a[href="/@example_creator/live"]',
            'a[href^="/@example_creator/live?"]'
        ], liveHrefSelectors('example_creator'));
    }

    public function testLoadState(): void
    {
        $state = loadState([
            'TIKTOK_TEST_LOAD_PER_CPU' => '2',
            'TIKTOK_MAX_LOAD_PER_CPU' => '1.5'
        ]);
        $this->assertTrue($state['overloaded']);
    }

    public function testIsAllowedStreamUrl(): void
    {
        $this->assertTrue(isAllowedStreamUrl('https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'));
        $this->assertFalse(isAllowedStreamUrl('https://attacker.example/path/tiktokcdn/video.flv'));
        $this->assertFalse(isAllowedStreamUrl('http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv'));
    }

    public function testIsSuccessfulStreamResponse(): void
    {
        $allowedUrl = 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x';
        $this->assertTrue(isSuccessfulStreamResponse(200, $allowedUrl));
        $this->assertTrue(isSuccessfulStreamResponse(206, $allowedUrl));
        $this->assertFalse(isSuccessfulStreamResponse(404, $allowedUrl));
    }

    public function testNormalizeExtractorResult(): void
    {
        $this->assertEquals('technical_error', normalizeExtractorResult(
            ['success' => 'false', 'status' => 'offline'],
            'streamlink',
            'example_creator'
        )['status']);

        $this->assertEquals('technical_error', normalizeExtractorResult(
            ['success' => true, 'status' => 'live'],
            'streamlink',
            'example_creator'
        )['status']);

        $allowedUrl = 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x';
        $offlineResult = normalizeExtractorResult(
            ['success' => false, 'status' => 'offline', 'url' => $allowedUrl],
            'streamlink',
            'example_creator'
        );
        $this->assertEquals('offline', $offlineResult['status']);
        $this->assertNull($offlineResult['url']);

        $this->assertEquals('live', normalizeExtractorResult(
            ['success' => true, 'status' => 'live', 'url' => $allowedUrl],
            'streamlink',
            'example_creator'
        )['status']);
    }

    public function testClassifyFinalFailure(): void
    {
        $this->assertEquals('offline', classifyFinalFailure([
            ['status' => 'offline'],
            ['status' => 'dependency_missing']
        ]));
    }

    public function testExitCodeForResult(): void
    {
        $this->assertEquals(1, exitCodeForResult(['success' => false, 'status' => 'restricted']));
        $this->assertEquals(2, exitCodeForResult(['success' => false, 'status' => 'technical_error']));
    }

    public function testClassifyDirectLiveState(): void
    {
        $this->assertEquals('restricted', classifyDirectLiveState([
            'username' => 'example_creator',
            'currentPath' => '/@example_creator/live',
            'title' => 'Example (@example_creator) is LIVE - TikTok LIVE',
            'bodyText' => 'Dieses LIVE enthält Themen, die unangenehm sein könnten.',
            'successfulStreamResponse' => false
        ])['status']);

        $this->assertEquals('offline', classifyDirectLiveState([
            'username' => 'example_creator',
            'currentPath' => '/@example_creator/live',
            'title' => 'Example (@example_creator) is LIVE - TikTok LIVE',
            'bodyText' => 'LIVE has ended',
            'successfulStreamResponse' => false
        ])['status']);

        $this->assertEquals('live', classifyDirectLiveState([
            'username' => 'example_creator',
            'currentPath' => '/@example_creator/live',
            'title' => 'Example (@example_creator) is LIVE - TikTok LIVE',
            'bodyText' => 'Suggested LIVE creators',
            'successfulStreamResponse' => true
        ])['status']);
    }

    public function testLiveHrefSelectorsDOM(): void
    {
        $html = <<<HTML
            <aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
            <main><header><h1>example_creator</h1></header></main>
        HTML;

        $dom = new DOMDocument();
        $dom->loadHTML($html);

        $xpath = new DOMXPath($dom);
        $selectors = liveHrefSelectors('example_creator');

        $matched = false;
        foreach ($selectors as $selector) {
            // Convert CSS selector to XPath
            $cssToXpath = $this->cssToXPath($selector);
            $nodes = $xpath->query($cssToXpath);
            if ($nodes->length > 0) {
                $matched = true;
                break;
            }
        }

        $this->assertFalse($matched, 'sidebar LIVE for another account must not match');
    }

    private function cssToXPath(string $css): string
    {
        // Very basic CSS-to-XPath conversion for the specific selectors used
        $css = trim($css);
        if ($css === 'a[href="/@example_creator/live"]') {
            return '//a[@href="/@example_creator/live"]';
        }
        if ($css === 'a[href^="/@example_creator/live?"]') {
            return '//a[starts-with(@href, "/@example_creator/live?")]';
        }
        throw new InvalidArgumentException("Unsupported CSS selector: $css");
    }
}
