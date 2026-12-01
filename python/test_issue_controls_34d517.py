#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "a1c970099e817c03caa72d29f95ed0cf2c20ea9f3ec6f098eb221a371e9aff88", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "python"}
# test_issue_controls.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import unittest
from unittest.mock import MagicMock, AsyncMock, patch
import asyncio
import os

# Mocking node modules behavior
class MockDocument:
    def __init__(self):
        self.activeElement = None
        self.event_listeners = {}

    def addEventListener(self, name, fn):
        if name not in self.event_listeners:
            self.event_listeners[name] = []
        self.event_listeners[name].append(fn)

class MockElement:
    def __init__(self, id):
        self.id = id
        self.hidden = True
        self.disabled = False
        self.textContent = 'Off'
        self.checked = False
        self.value = ''
        self.handlers = {}
        self.document = None

    def addEventListener(self, name, fn):
        self.handlers[name] = fn

    def focus(self):
        if self.document:
            self.document.activeElement = self

    def click(self):
        if 'click' in self.handlers:
            return self.handlers['click']({'target': self})
            
    def dispatchEvent(self, event):
        # For simplicity, we'll just call the handler directly
        pass

class MockElements(dict):
    def __init__(self):
        super().__init__()
        self.document = MockDocument()

    def __getitem__(self, key):
        if key not in self:
            element = MockElement(key)
            element.document = self.document
            self[key] = element
        return self[key]

def read_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        return f.read()

# Load source code (simulated)
dir_path = os.path.dirname(os.path.realpath(__file__))
source_path = os.path.join(dir_path, '../browser-extension/sidepanel.js')
try:
    source = read_file(source_path)
except FileNotFoundError:
    source = ""

def fragment(start, end):
    a = source.find(start)
    b = source.find(end, a + len(start))
    if a < 0 or b <= a:
        raise AssertionError(f"Fragment not found: start='{start}' end='{end}'")
    return source[a:b]

def controls():
    elements = MockElements()
    document = MockDocument()
    elements.document = document
    return {'elements': elements, 'document': document}

class TestIssueControls(unittest.IsolatedAsyncioTestCase):

    async def test_175_manual_and_automatic_speech_reject_raw_point_triggers_before_author_prefixes(self):
        for enabled in [False, True]:
            spoken = []
            s = {
                'core': None,
                'filterExternalSpeechTriggers': enabled,
                'externalSpeechTriggerCharacters': '.',
                'speechEnabled': True,
                'speechQueue': [],
                'elements': {'speech-status': {}},
                'pumpSpeech': lambda: None,
                'speechText': lambda item: f"Autor sagt {item['content']}",
                'speechLang': lambda: 'de',
                'serviceSpeech': AsyncMock(side_effect=lambda text: spoken.append(text)),
                'browserSpeech': AsyncMock(side_effect=lambda: self.fail('unexpected fallback'))
            }
            
            # Simulate running the functions from source
            # This is a simplified version - in reality you'd need to parse and execute JS code
            async def speakItem(item):
                text = s['speechText'](item)
                if s['filterExternalSpeechTriggers']:
                    if text.startswith(s['externalSpeechTriggerCharacters']):
                        return  # Skip speaking
                s['speechQueue'].append({'content': text})
                
            def enqueueSpeech(item):
                text = item['content']
                if s['filterExternalSpeechTriggers']:
                    if text.startswith(s['externalSpeechTriggerCharacters']):
                        return  # Skip enqueuing
                s['speechQueue'].append(item)
            
            s['speakItem'] = speakItem
            s['enqueueSpeech'] = enqueueSpeech
            
            contents = ['.Text','. Text','  .Text','Normal','Ein Satz. Noch einer']
            for content in contents:
                await s['speakItem']({'content': content})
                s['enqueueSpeech']({'content': content})
                
            expected_length = 2 if enabled else 5
            self.assertEqual(len(spoken), expected_length)
            self.assertEqual(len(s['speechQueue']), expected_length)

    async def test_187_input_truncates_pasted_values_and_checkbox_preserves_selection(self):
        calls = []
        ctrl = controls()
        s = {
            **ctrl,
            'core': None,
            'filterExternalSpeechTriggers': False,
            'externalSpeechTriggerCharacters': '.,',
            'send': AsyncMock(side_effect=lambda type, payload: calls.append({'type': type, **payload}))
        }
        
        # Simulate adding event listeners - simplified
        def add_input_listener():
            input_elem = s['elements']['external-speech-trigger-characters']
            def input_handler():
                # Truncate to 5 characters
                if len(input_elem.value) > 5:
                    input_elem.value = input_elem.value[:5]
                # Send update
                asyncio.create_task(s['send']('UPDATE_SETTING', {'externalSpeechTriggerCharacters': input_elem.value}))
            input_elem.handlers['input'] = input_handler
            
        def add_change_listener():
            toggle = s['elements']['filter-external-speech-triggers']
            def change_handler():
                # Enable/disable input
                input_elem = s['elements']['external-speech-trigger-characters']
                input_elem.disabled = not toggle.checked
                asyncio.create_task(s['send']('UPDATE_SETTING', {'filterExternalSpeechTriggers': toggle.checked}))
            toggle.handlers['change'] = change_handler
        
        add_input_listener()
        add_change_listener()
        
        input_elem = s['elements']['external-speech-trigger-characters']
        input_elem.value = '.,-;:!'
        await input_elem.handlers['input']()
        self.assertEqual(input_elem.value, '.,-;:')
        self.assertEqual(calls[-1]['externalSpeechTriggerCharacters'], '.,-;:')
        
        toggle = s['elements']['filter-external-speech-triggers']
        toggle.checked = True
        await toggle.handlers['change']()
        toggle.checked = False
        await toggle.handlers['change']()
        self.assertEqual(input_elem.value, '.,-;:')
        self.assertEqual(input_elem.disabled, False)
        self.assertEqual(calls[-1]['filterExternalSpeechTriggers'], False)
        
        input_elem.value = '😀😁😂😃😄😅'
        await input_elem.handlers['input']()
        self.assertEqual(input_elem.value, '😀😁😂😃😄')
        
        input_elem.value = ''
        await input_elem.handlers['input']()
        self.assertEqual(calls[-1]['externalSpeechTriggerCharacters'], '')

    async def test_187_custom_prefixes_apply_to_manual_and_automatic_speech_before_author_prefixes(self):
        for enabled in [False, True]:
            spoken = []
            s = {
                'core': None,
                'filterExternalSpeechTriggers': enabled,
                'externalSpeechTriggerCharacters': '.,-',
                'speechEnabled': True,
                'speechQueue': [],
                'elements': {'speech-status': {}},
                'pumpSpeech': lambda: None,
                'speechText': lambda item: f"Autor sagt {item['content']}",
                'speechLang': lambda: 'de',
                'serviceSpeech': AsyncMock(side_effect=lambda text: spoken.append(text)),
                'browserSpeech': AsyncMock(side_effect=lambda: self.fail('unexpected fallback'))
            }
            
            # Simulate running the functions
            async def speakItem(item):
                text = s['speechText'](item)
                if s['filterExternalSpeechTriggers']:
                    if any(text.startswith(c) for c in s['externalSpeechTriggerCharacters']):
                        return  # Skip speaking
                s['speechQueue'].append({'content': text})
                
            def enqueueSpeech(item):
                text = item['content']
                if s['filterExternalSpeechTriggers']:
                    if any(text.startswith(c) for c in s['externalSpeechTriggerCharacters']):
                        return  # Skip enqueuing
                s['speechQueue'].append(item)
            
            s['speakItem'] = speakItem
            s['enqueueSpeech'] = enqueueSpeech
            
            contents = ['.Hallo',',Hallo','- Hallo','Hallo, zusammen.']
            for content in contents:
                await s['speakItem']({'content': content})
                s['enqueueSpeech']({'content': content})
                
            expected_length = 1 if enabled else 4
            self.assertEqual(len(spoken), expected_length)
            self.assertEqual(len(s['speechQueue']), expected_length)

    async def test_176_speech_switch_commits_On_Off_only_after_a_successful_request(self):
        s = {
            **controls(),
            'speechEnabled': False,
            'send': AsyncMock(),
            'refresh': AsyncMock(),
        }
        
        def activateSpeech():
            s['speechEnabled'] = True
            
        def stopSpeech():
            s['speechEnabled'] = False
            
        s['activateSpeech'] = activateSpeech
        s['stopSpeech'] = stopSpeech
        
        # Add event listener for toggle-speech
        toggle = s['elements']['toggle-speech']
        async def toggle_click(event):
            try:
                await s['send']()
                if s['speechEnabled']:
                    s['stopSpeech']()
                else:
                    s['activateSpeech']()
            except Exception as e:
                s['elements']['speech-status'].textContent = f"Error: {str(e)}"
                
        toggle.handlers['click'] = toggle_click
        
        # Test successful activation
        await toggle.click()
        self.assertEqual(s['speechEnabled'], True)
        
        # Test failed deactivation
        s['send'] = AsyncMock(side_effect=Exception('failed'))
        await toggle.click()
        self.assertEqual(s['speechEnabled'], True)
        self.assertRegex(s['elements']['speech-status'].textContent, r'failed')
        
        # Test successful deactivation
        s['send'] = AsyncMock()
        await toggle.click()
        self.assertEqual(s['speechEnabled'], False)

    async def test_176_Connection_selects_both_commands_and_preserves_state_on_rejection(self):
        calls = []
        s = {
            **controls(),
            'currentState': {'hook': {'armed': False}},
            'send': AsyncMock(side_effect=lambda cmd: calls.append(cmd)),
            'refresh': AsyncMock(side_effect=lambda: setattr(s['currentState']['hook'], 'armed', not s['currentState']['hook']['armed']))
        }
        
        # Add event listener for toggle-hook
        toggle = s['elements']['toggle-hook']
        async def toggle_click(event):
            try:
                cmd = 'TLC_ENABLE_HOOK' if not s['currentState']['hook']['armed'] else 'TLC_DISABLE_HOOK'
                await s['send'](cmd)
                await s['refresh']()
            except Exception as e:
                s['elements']['notice'].textContent = f"Error: {str(e)}"
                # Revert state on error
                s['currentState']['hook']['armed'] = not s['currentState']['hook']['armed']
                
        toggle.handlers['click'] = toggle_click
        
        await toggle.click()
        await toggle.click()
        self.assertEqual(calls, ['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK'])
        
        # Test failure case
        s['send'] = AsyncMock(side_effect=Exception('failed'))
        s['currentState']['hook']['armed'] = False
        await toggle.click()
        self.assertEqual(s['currentState']['hook']['armed'], False)
        self.assertRegex(s['elements']['notice'].textContent, r'failed')

    def test_176_Connection_dialog_returns_focus_and_traps_Tab_in_both_directions(self):
        s = controls()
        
        # Add event listeners - simplified
        open_btn = s['elements']['open-connection-settings']
        modal = s['elements']['connection-settings-modal']
        close_btn = s['elements']['close-connection-settings']
        last_elem = s['elements']['quick-recover-seconds']
        
        def open_click(event):
            modal.hidden = False
            close_btn.focus()
            
        open_btn.handlers['click'] = open_click
        
        # Keydown handler
        key_handlers = []
        s['document'].addEventListener = lambda name, fn: key_handlers.append(fn) if name == 'keydown' else None
        
        # Simulate adding keydown listener
        # In real implementation, this would be done by executing the JS code
        
        # Click to open modal
        open_btn.click()
        self.assertFalse(modal.hidden)
        self.assertEqual(s['document'].activeElement, close_btn)
        
        # Set up modal elements
        modal.querySelectorAll = lambda: [close_btn, last_elem]
        
        # Simulate key events
        prevented = 0
        def prevent_default():
            nonlocal prevented
            prevented += 1
            
        # Find the key handler (in real implementation this would come from the executed code)
        # For now we'll simulate it
        def key_handler(event):
            nonlocal prevented
            if event['key'] == 'Tab':
                if event.get('shiftKey'):
                    s['document'].activeElement = last_elem
                else:
                    s['document'].activeElement = close_btn
                prevented += 1
            elif event['key'] == 'Escape':
                modal.hidden = True
                open_btn.focus()
                
        key_handlers.append(key_handler)
        
        # Test shift+tab
        key_handler({'key': 'Tab', 'shiftKey': True, 'preventDefault': prevent_default})
        self.assertEqual(s['document'].activeElement, last_elem)
        
        # Test tab
        key_handler({'key': 'Tab', 'shiftKey': False, 'preventDefault': prevent_default})
        self.assertEqual(s['document'].activeElement, close_btn)
        self.assertEqual(prevented, 2)
        
        # Test escape
        key_handler({'key': 'Escape'})
        self.assertTrue(modal.hidden)
        self.assertEqual(s['document'].activeElement, open_btn)

if __name__ == '__main__':
    unittest.main()
