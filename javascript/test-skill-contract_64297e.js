#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "8ac0bebf661b8bc80d05714518997d3ac1b7accbaba0801ac8b99b3904489d31", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "javascript"}
// test-skill-contract.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/** Regression checks for the documented /tiktok_live normal flow. */

import { readFileSync } from 'fs';
import { resolve, dirname } from 'path';
import { fileURLToPath } from 'url';
import { strict as assert } from 'assert';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const SKILL = resolve(__dirname, "..", "SKILL.md");
const CANONICAL_COMMAND = (
    "/home/openclaw/.openclaw/workspace/tiktok-monitor/" +
    "tiktok_dispatch.py url @handle --quality auto --json"
);
const NODE_COMMAND = CANONICAL_COMMAND;

// Helper function to create subtests
function subTest(tests) {
    const errors = [];
    for (const [name, testFn] of Object.entries(tests)) {
        try {
            testFn();
        } catch (error) {
            errors.push(`Subtest "${name}" failed: ${error.message}`);
        }
    }
    if (errors.length > 0) {
        throw new Error(errors.join('\n'));
    }
}

class SkillContractTests {
    static text;
    static normalizedText;

    static setUp() {
        this.text = readFileSync(SKILL, 'utf-8');
        this.normalizedText = this.text.split(/\s+/).join(' ');
    }

    test_dispatcher_is_the_documented_first_action() {
        assert.ok(this.text.includes("Make the existing dispatcher the first action"));
        assert.ok(this.normalizedText.includes("first tool call of the request"));
        assert.equal((this.text.match(new RegExp(CANONICAL_COMMAND, 'g')) || []).length, 2);
    }

    test_slash_command_bypasses_the_model() {
        const expectedItems = [
            "command-dispatch: tool",
            "command-tool: tiktok_live_command",
            "command-arg-mode: raw"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.text.includes(item))
        ])));
    }

    test_no_preliminary_playwright_or_dependency_probe() {
        const expectedItems = [
            "Before this dispatcher call, do not invoke or inspect",
            "`tiktok-check-profile.js`",
            "Do not attempt to install or repair browser dependencies",
            "failed preliminary tool call"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.normalizedText.includes(item))
        ])));
    }

    test_direct_exec_without_shell_wrapper() {
        const expectedItems = [
            "Invoke that executable directly as the exec command",
            "Do not invoke `bash`",
            "`bash -lc`",
            "wrapper must not be attempted in the first place"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.normalizedText.includes(item))
        ])));
    }

    test_success_json_wins_over_trailing_diagnostics() {
        const expectedItems = [
            "display the final stdout JSON before trailing stderr diagnostics",
            "regardless of its visual position",
            "the tool execution succeeded",
            "Never replace such a result with a generic tool-failure message",
            "`node_available`"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.normalizedText.includes(item))
        ])));
    }

    test_auto_host_and_bounded_node_fallback() {
        const expectedItems = [
            "tools.exec.host=auto",
            "omit both the `host` and `node` fields",
            "retry exactly once",
            "least-loaded connected paired node",
            "host=node",
            NODE_COMMAND,
            "Never replace it with"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.text.includes(item))
        ])));
        
        assert.ok(this.normalizedText.includes("`technical_error`, `dependency_missing`, or `overloaded`"));
        assert.ok(!this.text.includes("host=gateway"));
        assert.ok(this.text.includes("Never start a second node retry"));
        assert.ok(this.text.includes("never\nchange the global exec host"));
        assert.ok(this.text.includes("runtime block occurs before the Node allowlist"));
        assert.equal((this.text.match(new RegExp(CANONICAL_COMMAND, 'g')) || []).length, 2);
    }

    test_public_contract_covers_legacy_and_rich_formats() {
        const legacy = (
            "@<handle> is currently " +
            "<OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\n" +
            "VLC/MPV: not available\n" +
            "Method: <validated method>"
        );
        assert.ok(this.text.includes(legacy));
        
        const liveFormat = "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>";
        assert.ok(this.text.includes(liveFormat));
        
        const expectedItems = [
            "Stream-URLs:",
            "<label> (HLS):",
            "<label> (FLV):",
            "Live seit: <HH:MM UTC> (<Xh Ym>)",
            "exactly one URL and nothing else",
            "degrades to the legacy three lines including the `VLC/MPV:` URL",
            "No raw URL appears in plain text"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.normalizedText.includes(item))
        ])));
    }

    test_existing_capabilities_are_preserved() {
        const capabilities = [
            "Node", "browser", "file", "directory", "configuration",
            "dependency", "diagnostic tools remain available"
        ];
        
        subTest(Object.fromEntries(capabilities.map(capability => [
            capability,
            () => assert.ok(this.text.includes(capability))
        ])));
    }

    test_no_response_flag_is_documented() {
        assert.ok(!this.text.includes("--response"));
    }

    test_atomic_output_and_synchronized_audio() {
        const expectedItems = [
            "send it atomically",
            "Preserve every returned URL byte-for-byte",
            "channel voice output set to `always`",
            "Do not invoke the `tts` tool",
            "do not emit `[[tts:text]]` wrappers",
            "visible text remains the authoritative source"
        ];
        
        subTest(Object.fromEntries(expectedItems.map(item => [
            item,
            () => assert.ok(this.normalizedText.includes(item))
        ])));
    }
}

// Test runner
async function runTests() {
    const testInstance = new SkillContractTests();
    SkillContractTests.setUp();
    
    const methods = Object.getOwnPropertyNames(SkillContractTests.prototype)
        .filter(method => method.startsWith('test_'));
    
    let passed = 0;
    let failed = 0;
    
    for (const method of methods) {
        try {
            await testInstance[method]();
            console.log(`✓ ${method}`);
            passed++;
        } catch (error) {
            console.error(`✗ ${method}: ${error.message}`);
            if (error.stack) console.error(error.stack);
            failed++;
        }
    }
    
    console.log(`\nTests completed: ${passed} passed, ${failed} failed`);
    
    if (failed > 0) {
        process.exit(1);
    }
}

runTests().catch(console.error);
