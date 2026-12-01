#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "b1a82d8438fa6b942de26ed8eccac98798246cf3ae10c4aa00574092b3a54e2d", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "javascript"}
// test-skill-contract.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/** Regression checks for /tiktok_live_mon routing and monitor actions. */

import { readFileSync } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, resolve } from 'path';
import { strict as assert } from 'assert';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const SKILL_PATH = resolve(__dirname, '../SKILL.md');
const DISPATCHER = (
    "/home/openclaw/.openclaw/workspace/tiktok-monitor/" +
    "tiktok_dispatch.py url @name --quality auto --json"
);
const CONTROLLER = (
    "/home/openclaw/.openclaw/workspace/tiktok-monitor/" +
    "tiktok-monitorctl.sh"
);

function normalizeText(text) {
    return text.replace(/\s+/g, ' ').trim();
}

let skillText;
let normalizedSkillText;

function setup() {
    skillText = readFileSync(SKILL_PATH, 'utf8');
    normalizedSkillText = normalizeText(skillText);
}

function runTests() {
    testBareHandleUsesDispatcherAsFirstToolCall();
    testSlashCommandBypassesTheModel();
    testNoPreliminaryPlaywrightOrDependencyProbe();
    testDirectExecWithoutShellWrapper();
    testSuccessJsonWinsOverTrailingDiagnostics();
    testRunningDispatcherIsPolledWithoutRestart();
    testMonitorActionsRemainControllerBacked();
    testOneShotResponseContractCoversAllStatuses();
    testInvalidCurrentInputIsNotTakenFromHistory();
    console.log('All tests passed!');
}

function testBareHandleUsesDispatcherAsFirstToolCall() {
    assert(normalizedSkillText.includes("dispatcher exec must be the first tool call"));
    assert(skillText.includes(DISPATCHER));
    assert(skillText.includes("A bare handle never starts a daemon"));
}

function testSlashCommandBypassesTheModel() {
    const expectedItems = [
        "command-dispatch: tool",
        "command-tool: tiktok_live_mon_command",
        "command-arg-mode: raw"
    ];
    
    expectedItems.forEach(expected => {
        assert(skillText.includes(expected), `Missing: ${expected}`);
    });
}

function testNoPreliminaryPlaywrightOrDependencyProbe() {
    const expectedItems = [
        "Before this dispatcher call, do not invoke or inspect",
        "`tiktok-check-profile.js`",
        "Do not attempt to install or repair browser dependencies",
        "failed preliminary tool call"
    ];
    
    expectedItems.forEach(expected => {
        assert(normalizedSkillText.includes(expected), `Missing: ${expected}`);
    });
}

function testDirectExecWithoutShellWrapper() {
    const expectedItems = [
        "Invoke that executable directly as the exec command",
        "Do not invoke `bash`",
        "`bash -lc`",
        "wrapper must not be attempted in the first place"
    ];
    
    expectedItems.forEach(expected => {
        assert(normalizedSkillText.includes(expected), `Missing: ${expected}`);
    });
}

function testSuccessJsonWinsOverTrailingDiagnostics() {
    const expectedItems = [
        "display the final stdout JSON before trailing stderr diagnostics",
        "regardless of its visual position",
        "the tool execution succeeded",
        "Never replace such a result with a generic tool-failure message",
        "`node_available`"
    ];
    
    expectedItems.forEach(expected => {
        assert(normalizedSkillText.includes(expected), `Missing: ${expected}`);
    });
}

function testRunningDispatcherIsPolledWithoutRestart() {
    const expectedItems = [
        "Start exactly one dispatcher exec per request",
        "do not rerun exec",
        'sessionId: "NAME"',
        "Continue polling that same name until completion"
    ];
    
    expectedItems.forEach(expected => {
        assert(skillText.includes(expected), `Missing: ${expected}`);
    });
}

function testMonitorActionsRemainControllerBacked() {
    const actions = ["start", "status", "stop"];
    
    actions.forEach(action => {
        assert(skillText.includes(`${CONTROLLER} ${action} @name`), `Missing controller action: ${action}`);
    });
    
    assert(skillText.includes("prevents duplicate active monitors"));
    assert(skillText.includes("Without the current word `start`"));
}

function testOneShotResponseContractCoversAllStatuses() {
    const legacy = (
        "@<handle> is currently " +
        "<OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\n" +
        "VLC/MPV: not available\n" +
        "Method: <method>"
    );
    
    assert(skillText.includes(legacy));
    assert(skillText.includes("@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"));
    
    const expectedItems = [
        "Stream-URLs:",
        "<label> (HLS):",
        "<label> (FLV):",
        "exactly one URL and nothing else",
        "No raw URL appears in plain text"
    ];
    
    const normalizedText = normalizeText(skillText);
    expectedItems.forEach(expected => {
        assert(normalizedText.includes(expected), `Missing: ${expected}`);
    });
    
    const statuses = [
        "live", "offline", "restricted", "overloaded",
        "dependency_missing", "technical_error"
    ];
    
    statuses.forEach(status => {
        assert(skillText.includes(status), `Missing status: ${status}`);
    });
}

function testInvalidCurrentInputIsNotTakenFromHistory() {
    assert(skillText.includes("Derive the action, handle, hours, and poll interval only"));
    assert(skillText.includes("Never take them from"));
}

// Run setup and tests
setup();
runTests();
