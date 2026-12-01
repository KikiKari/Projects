#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "354bdfc0e7dc99e861fe6d61b06e349e562ef73ea4c10f98a087332a4b6cad9f", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "python"}
# test_issue_controls.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import unittest
from unittest.mock import Mock, patch, MagicMock
import asyncio
import sys
import os

# Fuege das Verzeichnis zur PYTHONPATH hinzu, um Module zu finden
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'browser-extension'))

# Importiere die Module (diese muessen als Python-Dateien vorliegen)
import sidepanel  # sidepanel.py
import content_core  # content_core.py

class TestIssueControls(unittest.TestCase):
    
    def setUp(self):
        """Setup fuer alle Tests"""
        with open(os.path.join(os.path.dirname(__file__), '..', 'browser-extension', 'sidepanel.js'), 'r', encoding='utf-8') as f:
            self.source = f.read()
            
    def fragment(self, start, end):
        """Extrahiert einen Code-Fragment zwischen Start- und Endmarker"""
        a = self.source.find(start)
        b = self.source.find(end, a + len(start))
        if a < 0 or b <= a:
            raise AssertionError(f"Fragment nicht gefunden: {start} ... {end}")
        return self.source[a:b]
        
    def controls(self):
        """Erstellt ein mock-controls Objekt wie im Original"""
        document = {'activeElement': None}
        
        elements = {}
        
        class ElementMock:
            def __init__(self, id):
                self.id = id
                self.hidden = True
                self.disabled = False
                self.textContent = 'Off'
                self.handlers = {}
                
            def addEventListener(self, name, fn):
                self.handlers[name] = fn
                
            def focus(self):
                document['activeElement'] = self
                
            def click(self):
                if 'click' in self.handlers:
                    return self.handlers['click']({'target': self})
                    
            def querySelectorAll(self, selector):
                # Spezielle Behandlung fuer Modal-Abfragen
                if hasattr(self, '_query_selector_all'):
                    return self._query_selector_all()
                return []
        
        def get_element(id):
            if id not in elements:
                elements[id] = ElementMock(id)
            return elements[id]
            
        # Speichere Referenzen fuer spaeteren Zugriff
        get_element('speech-status')
        get_element('toggle-speech')
        get_element('toggle-hook')
        get_element('reset-tab')
        get_element('open-connection-settings')
        get_element('connection-settings-modal')
        get_element('close-connection-settings')
        get_element('quick-recover-seconds')
        get_element('notice')
        get_element('open-speech-settings')
        
        return {'elements': elements, 'document': document}
        
    def test_175_manual_and_automatic_speech_reject_raw_point_triggers_before_author_prefixes(self):
        """Testfall 175"""
        for enabled in [False, True]:
            with self.subTest(enabled=enabled):
                spoken = []
                
                # Erstelle das s-Objekt mit allen benoetigten Funktionen
                s = {
                    'core': content_core,
                    'filterExternalSpeechTriggers': enabled,
                    'speechEnabled': True,
                    'speechQueue': [],
                    'elements': {'speech-status': {}},
                    'pumpSpeech': lambda: None,
                    'speechText': lambda item: f"Autor sagt {item['content']}",
                    'speechLang': lambda: 'de',
                    'serviceSpeech': lambda text: spoken.append(text),
                    'browserSpeech': lambda: self.fail('unexpected fallback')
                }
                
                # Extrahiere und fuehre die relevanten Funktionen aus sidepanel.js aus
                code_fragment1 = self.fragment('  async function speakItem(', '  async function pumpSpeech(')
                code_fragment2 = self.fragment('  function enqueueSpeech(', '  function ')
                
                # Kombiniere und fuehre aus
                exec(code_fragment1 + '\n' + code_fragment2, s)
                
                # Fuehre die Tests durch
                test_contents = ['.Text','. Text','  .Text','Normal','Ein Satz. Noch einer']
                for content in test_contents:
                    # Fuehre speakItem und enqueueSpeech aus
                    if 'speakItem' in s and 'enqueueSpeech' in s:
                        asyncio.get_event_loop().run_until_complete(s['speakItem']({'content': content}))
                        s['enqueueSpeech']({'content': content})
                        
                self.assertEqual(len(spoken), 2 if enabled else 5)
                self.assertEqual(len(s['speechQueue']), 2 if enabled else 5)
                
    def test_176_speech_switch_commits_On_Off_only_after_a_successful_request(self):
        """Testfall 176 - Teil 1"""
        ctrl = self.controls()
        s = {
            **ctrl,
            'speechEnabled': False,
            'send': lambda: asyncio.sleep(0),  # async noop
            'refresh': lambda: asyncio.sleep(0),  # async noop
            'activateSpeech': lambda: setattr(s, 'speechEnabled', True),
            'stopSpeech': lambda: setattr(s, 'speechEnabled', False)
        }
        
        # Aktualisiere activateSpeech und stopSpeech um auf das richtige s zu zeigen
        s['activateSpeech'] = lambda: s.update({'speechEnabled': True})
        s['stopSpeech'] = lambda: s.update({'speechEnabled': False})
        
        # Hole den relevanten Code-Abschnitt
        code_fragment = self.fragment('  elements["toggle-speech"].addEventListener','  elements["speech-volume"].addEventListener')
        
        # Fuehre den Code im Kontext von s aus
        exec(code_fragment, s)
        
        # Test: Klicke zum Aktivieren
        asyncio.get_event_loop().run_until_complete(ctrl['elements']['toggle-speech'].click())
        self.assertTrue(s['speechEnabled'])
        
        # Test: Klicke mit Fehler
        s['send'] = lambda: (_ for _ in ()).throw(Exception('failed'))
        try:
            asyncio.get_event_loop().run_until_complete(ctrl['elements']['toggle-speech'].click())
        except Exception:
            pass
        self.assertTrue(s['speechEnabled'])
        self.assertRegex(ctrl['elements']['speech-status'].textContent, r'failed')
        
        # Test: Klicke erfolgreich
        s['send'] = lambda: asyncio.sleep(0)
        asyncio.get_event_loop().run_until_complete(ctrl['elements']['toggle-speech'].click())
        self.assertFalse(s['speechEnabled'])
        
    def test_176_Connection_selects_both_commands_and_preserves_state_on_rejection(self):
        """Testfall 176 - Teil 2"""
        calls = []
        ctrl = self.controls()
        s = {
            **ctrl,
            'currentState': {'hook': {'armed': False}},
            'send': lambda cmd: calls.append(cmd),
            'refresh': lambda: s.update({'currentState': {'hook': {'armed': not s['currentState']['hook']['armed']}}})
        }
        
        # Aktualisiere refresh um korrektes State-Toggle zu haben
        def refresh_fn():
            s['currentState']['hook']['armed'] = not s['currentState']['hook']['armed']
        s['refresh'] = refresh_fn
        
        # Hole den relevanten Code-Abschnitt
        code_fragment = self.fragment('  elements["toggle-hook"].addEventListener','  elements["reset-tab"].addEventListener')
        
        # Fuehre den Code im Kontext von s aus
        exec(code_fragment, s)
        
        # Fuehre zwei Klicks aus
        asyncio.get_event_loop().run_until_complete(ctrl['elements']['toggle-hook'].click())
        asyncio.get_event_loop().run_until_complete(ctrl['elements']['toggle-hook'].click())
        self.assertEqual(calls, ['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK'])
        
        # Test mit Fehler
        s['send'] = lambda: (_ for _ in ()).throw(Exception('failed'))
        try:
            asyncio.get_event_loop().run_until_complete(ctrl['elements']['toggle-hook'].click())
        except Exception:
            pass
        self.assertFalse(s['currentState']['hook']['armed'])
        self.assertRegex(ctrl['elements']['notice'].textContent, r'failed')
        
    def test_176_Connection_dialog_returns_focus_and_traps_Tab_in_both_directions(self):
        """Testfall 176 - Teil 3"""
        ctrl = self.controls()
        s = ctrl.copy()
        
        # Hole und fuehre ersten Code-Abschnitt aus
        code_fragment1 = self.fragment('  elements["open-connection-settings"].addEventListener','  elements["open-speech-settings"].addEventListener')
        exec(code_fragment1, s)
        
        # Setup fuer keydown Event
        key_handler = None
        def add_event_listener(name, fn):
            nonlocal key_handler
            key_handler = fn
            
        ctrl['document']['addEventListener'] = add_event_listener
        
        # Hole und fuehre zweiten Code-Abschnitt aus
        code_fragment2 = self.fragment('  document.addEventListener("keydown"','  elements["keep-speech-active"].addEventListener')
        exec(code_fragment2, s)
        
        # Oeffne Einstellungen
        ctrl['elements']['open-connection-settings'].click()
        self.assertFalse(ctrl['elements']['connection-settings-modal'].hidden)
        self.assertEqual(ctrl['document']['activeElement'], ctrl['elements']['close-connection-settings'])
        
        # Setup fuer querySelectorAll
        first = ctrl['elements']['close-connection-settings']
        last = ctrl['elements']['quick-recover-seconds']
        ctrl['elements']['connection-settings-modal']._query_selector_all = lambda: [first, last]
        
        # Simuliere Tab-Navigation rueckwaerts
        prevented = 0
        def prevent_default():
            nonlocal prevented
            prevented += 1
            
        key_event_shift = {
            'key': 'Tab',
            'shiftKey': True,
            'preventDefault': prevent_default
        }
        key_handler(key_event_shift)
        self.assertEqual(ctrl['document']['activeElement'], last)
        
        # Simuliere Tab-Navigation vorwaerts
        key_event_no_shift = {
            'key': 'Tab',
            'shiftKey': False,
            'preventDefault': prevent_default
        }
        key_handler(key_event_no_shift)
        self.assertEqual(ctrl['document']['activeElement'], first)
        self.assertEqual(prevented, 2)
        
        # Simuliere Escape
        key_event_escape = {
            'key': 'Escape'
        }
        key_handler(key_event_escape)
        self.assertTrue(ctrl['elements']['connection-settings-modal'].hidden)
        self.assertEqual(ctrl['document']['activeElement'], ctrl['elements']['open-connection-settings'])

if __name__ == '__main__':
    unittest.main()
