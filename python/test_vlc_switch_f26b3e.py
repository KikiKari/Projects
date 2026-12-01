#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "b158e8c8ea76724766271b66c901a3c7b497dc2d8c51d238d0de48b8226dd585", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "python"}
# test_vlc_switch.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import asyncio
from pathlib import Path

# Simulating JavaScript objects and behavior
class NativeObject:
    def __init__(self):
        self.muted = False
        self.paused = False
    
    def pause(self):
        self.paused = True
    
    def play(self):
        self.paused = False
        return asyncio.Future()  # Resolves immediately

class FallbackObject(NativeObject):
    def __init__(self):
        super().__init__()
        self.closest_called = False
        self.closest_result = None
    
    def closest(self, selector):
        self.closest_called = True
        return self.closest_result

class MockDocument:
    def __init__(self):
        self.listeners = {}
        self.documentElement = {}
    
    def querySelectorAll(self, selector):
        raise Exception('Must not globally suppress page media')
    
    def addEventListener(self, name, fn):
        self.listeners[name] = fn
    
    def removeEventListener(self, name):
        if name in self.listeners:
            del self.listeners[name]

class MockMutationObserver:
    def __init__(self, callback):
        self.callback = callback
        global changed_callback
        changed_callback = callback
    
    def observe(self):
        pass
    
    def disconnect(self):
        pass

def assert_equal(actual, expected, message=None):
    if actual != expected:
        raise AssertionError(f"Expected {expected}, got {actual}" + (f": {message}" if message else ""))

def assert_match(text, pattern):
    import re
    if not re.search(pattern, text):
        raise AssertionError(f"Text does not match pattern: {pattern}")

def assert_does_not_match(text, pattern):
    import re
    if re.search(pattern, text):
        raise AssertionError(f"Text matches pattern but should not: {pattern}")

# Global variables to simulate JavaScript environment
changed_callback = None
gain_value = 0.7

# Load content.js
script_dir = Path(__file__).parent
content_js_path = script_dir.parent / 'browser-extension' / 'content.js'
with open(content_js_path, 'r', encoding='utf-8') as f:
    source = f.read()

# Setup mock objects
listeners = {}
native = NativeObject()
fallback = FallbackObject()
media = [native, fallback]
unrelated_video = NativeObject()
speech_audio = NativeObject()

# Create surface object
surface = type('Surface', (), {
    'querySelectorAll': lambda selector: assert_equal(selector, 'video') or media
})()

fallback.closest_result = type('ClosestResult', (), {
    'parentElement': surface
})()

# Create audio pipeline mock
audio_pipeline = type('AudioPipeline', (), {
    'video': native,
    'outputGain': type('OutputGain', (), {'gain': gain_value})
})()

# Create document mock
document = MockDocument()

# Context for VM execution
context = {
    'audioPipeline': audio_pipeline,
    'document': document,
    'MutationObserver': MockMutationObserver
}

# Extract and execute relevant code from content.js
suppress_start = source.find('  function suppressNativeAudio(')
suppress_end = source.find('  async function playMediaFallback(')
suppress_code = source[suppress_start:suppress_end]

# Execute the code in our context
exec(suppress_code, context)

# Get the suppressNativeAudio function
suppress_native_audio = context['suppressNativeAudio']

# Run tests
release = suppress_native_audio(fallback)
assert_equal(native.muted, True)
assert_equal(native.paused, True)
assert_equal(audio_pipeline.outputGain.gain, 0)
assert_equal(fallback.muted, False)
assert_equal(fallback.paused, False)

native.paused = False
document.listeners['play']()
assert_equal(native.paused, True)

replacement = NativeObject()
replacement.muted = False
replacement.paused = False
media.append(replacement)

changed_callback()
assert_equal(replacement.muted, True)
assert_equal(replacement.paused, True)

release()
assert_equal(native.muted, False)
assert_equal(native.paused, False)
assert_equal(audio_pipeline.outputGain.gain, 0.7)
assert_equal(len(document.listeners), 0)
assert_equal(unrelated_video.paused, False)
assert_equal(speech_audio.paused, False)

audio_pipeline.video = unrelated_video
release_unrelated = suppress_native_audio(fallback)
assert_equal(audio_pipeline.outputGain.gain, 0.7, 'Unrelated audio pipeline must remain unchanged')
release_unrelated()

# Test normal live functionality
background_js_path = script_dir.parent / 'browser-extension' / 'background.js'
with open(background_js_path, 'r', encoding='utf-8') as f:
    background = f.read()

normal_start = background.find('async function openNormalLive(')
normal_end = background.find('chrome.sidePanel.setPanelBehavior')
normal = background[normal_start:normal_end]

assert_match(normal, r'await chrome\.tabs\.update\(tabId, \{ url: normalLiveUrl\(handle\) \}\)')
assert_does_not_match(normal, r'if \(reloading\)')

assert_match(source, r'if \(holder\?\.isConnected\) return holder\.querySelector\("video"\)')

print('PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused')

async def exercise_switch():
    global changed_callback, gain_value
    
    # Load sidepanel.js
    panel_js_path = script_dir.parent / 'browser-extension' / 'sidepanel.js'
    with open(panel_js_path, 'r', encoding='utf-8') as f:
        panel = f.read()
    
    click_start = panel.find('  elements["player-vlc-frame"].addEventListener("click"')
    click_end = panel.find('  elements["player-volume"].addEventListener', click_start)
    
    click_handler = None
    starts = 0
    
    def button_add_event_listener(event, fn):
        nonlocal click_handler
        click_handler = fn
    
    button = type('Button', (), {
        'addEventListener': button_add_event_listener
    })()
    
    panel_context = {
        'elements': {'player-vlc-frame': button},
        'installVlcIfNeeded': lambda: exec('raise Exception("Internal replacement must not wait for desktop installation")'),
        'runPlayer': lambda action, target: (
            assert_equal(action, 'play-vlc-source'),
            assert_equal(target, button),
            globals().update({'starts': starts + 1})
        )
    }
    
    # Execute panel code
    panel_code = panel[click_start:click_end]
    exec(panel_code, panel_context)
    
    await click_handler()
    assert_equal(starts, 1, 'VLC click dispatches internal player immediately')
    
    # Test primary video selection
    large_native = type('LargeNative', (), {
        'closest': lambda: None,
        'getBoundingClientRect': lambda: type('Rect', (), {'width': 1000, 'height': 1000})()
    })()
    
    small_replacement = type('SmallReplacement', (), {
        'closest': lambda: {},
        'getBoundingClientRect': lambda: type('Rect', (), {'width': 100, 'height': 100})()
    })()
    
    selection_context = {
        'activeMediaFallbackItem': {},
        'mediaFallbackRunning': False,
        'document': type('SelectionDocument', (), {
            'querySelector': lambda selector: small_replacement,
            'querySelectorAll': lambda selector: [large_native, small_replacement]
        })()
    }
    
    selection_start = source.find('  function primaryVideo(')
    selection_end = source.find('  function playerToggleControl(')
    selection_code = source[selection_start:selection_end]
    
    exec(selection_code, selection_context)
    
    assert_equal(selection_context['primaryVideo'](), small_replacement, 'Active replacement wins regardless of video size')
    
    selection_context['activeMediaFallbackItem'] = None
    selection_context['mediaFallbackRunning'] = True
    assert_equal(selection_context['primaryVideo'](), small_replacement, 'Starting replacement owns player controls')
    
    selection_context['mediaFallbackRunning'] = False
    assert_equal(selection_context['primaryVideo'](), large_native, 'Inactive replacement excluded from native selection')
    
    # Test navigation
    navigated = 0
    
    async def tabs_get(tab_id):
        return {'url': 'https://www.tiktok.com/@test/live'}
    
    async def tabs_update(tab_id, update_props):
        nonlocal navigated
        navigated += 1
    
    ctx = {
        'chrome': type('Chrome', (), {
            'tabs': type('Tabs', (), {
                'get': tabs_get,
                'update': tabs_update
            })()
        })(),
        'getState': lambda: {},
        'pageHandle': lambda: 'test',
        'cancelEmbedSession': lambda: None,
        'cancelRecoveryForModeChange': lambda: None,
        'closeEmbedChatSource': lambda: None,
        'armLiveTab': lambda: None,
        'normalLiveUrl': lambda: 'https://www.tiktok.com/@test/live'
    }
    
    exec(normal, ctx)
    await ctx['openNormalLive'](1)
    assert_equal(navigated, 1, 'Normal must navigate even from the same LIVE URL')
    
    # Test media fallback
    released = 0
    removed = 0
    created = 0
    
    video = type('Video', (), {
        'pause': lambda: None,
        'removeAttribute': lambda attr: None,
        'load': lambda: None
    })()
    
    player_context = {
        'mediaFallbackRunning': False,
        'mediaFallbackPageUrl': 'live',
        'location': type('Location', (), {'href': 'live'})(),
        'attemptedMediaFallbackUrls': set(),
        'activeMediaFallbackItem': None,
        'releaseNativeAudio': None,
        'mediaFallbackCandidates': lambda x: x,
        'mediaFallbackKey': lambda x: x['url'],
        'ensureMediaFallbackVideo': lambda: globals().update({'created': created + 1}) or video,
        'suppressNativeAudio': lambda: lambda: globals().update({'released': released + 1}),
        'setMediaFallbackStatus': lambda status: None,
        'destroyMediaFallbackPlayer': lambda: None,
        'tryMediaUrl': lambda url: {'ok': False, 'reason': 'test failure'},
        'getPlayerState': lambda: {},
        'document': type('PlayerDocument', (), {
            'getElementById': lambda id: type('Element', (), {'remove': lambda: globals().update({'removed': removed + 1})})()
        })()
    }
    
    player_start = source.find('  async function playMediaFallback(')
    player_end = source.find('  async function configureLimiter(')
    player_code = source[player_start:player_end]
    
    exec(player_code, player_context)
    
    # Test with no sources
    await player_context['playMediaFallback']([])
    assert_equal(created, 0, 'No sources must not cover the native player')
    
    # Test with failing source
    result = await player_context['playMediaFallback']([{'url': 'test', 'quality': 'test'}])
    assert_equal(result['activated'], False)
    assert_equal(released, 1, 'Failed startup restores native audio')
    assert_equal(removed, 1, 'Failed startup removes replacement')
    assert_equal(player_context['mediaFallbackRunning'], False)
    
    print('PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay')

# Run the async test
try:
    asyncio.run(exercise_switch())
except Exception as e:
    print(f"Error: {e}")
    sys.exit(1)
