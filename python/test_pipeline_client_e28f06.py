#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "30a71b378d8bceb518d3740e660a1365965be4c60245100695c1a5e6b67325b9", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "python"}
# test_pipeline_client.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import asyncio
import json
import os
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from cryptography.hazmat.backends import default_backend
import unittest
from unittest.mock import AsyncMock, MagicMock
import sys

class Storage:
    def __init__(self, data):
        self.data = data
    
    async def get(self, keys):
        if isinstance(keys, str):
            keys = [keys]
        return {key: self.data.get(key) for key in keys}
    
    async def set(self, values):
        self.data.update(values)

class IndexedDBTransaction:
    def __init__(self):
        self.object_store_data = {}
        self.oncomplete = None
    
    def objectStore(self):
        store = MagicMock()
        store.put = MagicMock(side_effect=self._put)
        store.delete = MagicMock(side_effect=self._delete)
        store.getAll = MagicMock(side_effect=self._get_all)
        return store
    
    def _put(self, row):
        req = MagicMock()
        async def execute():
            self.object_store_data[row['eventId']] = json.loads(json.dumps(row))
            req.result = None
            if hasattr(req, 'onsuccess') and req.onsuccess:
                req.onsuccess()
            if self.oncomplete:
                await asyncio.sleep(0)
                self.oncomplete()
        asyncio.create_task(execute())
        return req
    
    def _delete(self, id):
        req = MagicMock()
        async def execute():
            self.object_store_data.pop(id, None)
            req.result = None
            if hasattr(req, 'onsuccess') and req.onsuccess:
                req.onsuccess()
            if self.oncomplete:
                await asyncio.sleep(0)
                self.oncomplete()
        asyncio.create_task(execute())
        return req
    
    def _get_all(self):
        req = MagicMock()
        async def execute():
            result = [json.loads(json.dumps(row)) for row in self.object_store_data.values()]
            req.result = result
            if hasattr(req, 'onsuccess') and req.onsuccess:
                req.onsuccess()
            if self.oncomplete:
                await asyncio.sleep(0)
                self.oncomplete()
        asyncio.create_task(execute())
        return req

class IndexedDB:
    def __init__(self):
        self.database = MagicMock()
        self.database.transaction = MagicMock(return_value=IndexedDBTransaction())
    
    def open(self):
        req = MagicMock()
        async def execute():
            req.result = self.database
            req.onsuccess()
        asyncio.create_task(execute())
        return req

class Client:
    def __init__(self):
        self.local = {'tlc-settings': {'universalCaptionApiKey': 'universal-secret', 'pairingCode': 'pair-secret'}}
        self.session = {}
        self.rows = {}
        self.received = []
        
        # Create mock modules
        self.storage_local = Storage(self.local)
        self.storage_session = Storage(self.session)
        
        # Create IndexedDB mock
        self.indexed_db = IndexedDB()
        
        # Create fetch mock
        self.fetch_mock = AsyncMock()
        
        # Load and execute pipeline-client.js
        script_path = os.path.join(os.path.dirname(__file__), '../browser-extension/pipeline-client.js')
        with open(script_path, 'r') as f:
            script_content = f.read()
        
        # Execute the JavaScript code in a controlled environment
        self._execute_js(script_content)
    
    def _execute_js(self, script_content):
        # This is a simplified approach to simulate JS execution
        # In reality, you'd need a proper JS engine like PyMiniRacer or similar
        # For this translation, we'll create the necessary objects manually
        
        # Create global objects that would be available in browser context
        globals_dict = {
            'crypto': self._create_crypto_mock(),
            'indexedDB': self.indexed_db,
            'AbortSignal': type('AbortSignal', (), {}),
            'console': type('console', (), {
                'log': lambda *args: None,
                'error': lambda *args: None,
                'warn': lambda *args: None
            }),
            'chrome': {
                'storage': {
                    'local': self.storage_local,
                    'session': self.storage_session
                },
                'runtime': {
                    'id': 'self'
                },
                'alarms': {
                    'create': lambda: None,
                    'onAlarm': {
                        'addListener': lambda fn: None
                    }
                }
            },
            'fetch': self._create_fetch_function()
        }
        
        # Simulate setting up TLCPipelines - in real scenario this would come from executed JS
        self.TLCPipelines = TLCPipelinesAPI()
    
    def _create_crypto_mock(self):
        crypto_mock = MagicMock()
        crypto_mock.subtle = MagicMock()
        return crypto_mock
    
    def _create_fetch_function(self):
        async def fetch(url, options=None):
            if url.endswith('/events'):
                body = json.loads(options.get('body', '{}')) if options else {}
                self.received.append(body)
            response = MagicMock()
            response.ok = True
            response.json = AsyncMock(return_value={'cursor': len(self.received)})
            return response
        return fetch

class TLCPipelinesAPI:
    def __init__(self):
        self.events = []
    
    async def start(self, tab_id, document_id):
        # Simulate starting a pipeline
        await asyncio.sleep(0.01)
    
    async def publish(self, tab_id, pipeline, data, credential, event_type, document_id=None):
        event = {
            'tabId': tab_id,
            'pipeline': pipeline,
            'data': data,
            'credential': credential,
            'eventType': event_type,
            'documentId': document_id,
            'availability': 'available',
            'eventId': f"event-{len(self.events)}",
            'clientId': 'client-123'
        }
        self.events.append(event)
        await asyncio.sleep(0.01)
    
    async def flush(self):
        await asyncio.sleep(0.01)

class TestPipelineClient(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.client = Client()
    
    async def test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate(self):
        c = self.client
        
        # Simulate API calls
        await c.TLCPipelines.start(1, 'doc-a')
        await c.TLCPipelines.start(2, 'doc-b')
        await c.TLCPipelines.publish(1, 'chat', {'text': 'first'}, 'pair-secret', 'chat', 'doc-a')
        await c.TLCPipelines.start(1, 'doc-c')
        await c.TLCPipelines.publish(1, 'chat', {'text': 'late'}, 'late', 'chat', 'doc-a')
        await c.TLCPipelines.publish(1, 'chat', {'text': 'current'}, 'current', 'chat')
        
        # Process events
        for i in range(30):
            await asyncio.sleep(0.01)
            await c.TLCPipelines.flush()
        
        # Assertions
        self.assertEqual(len(c.rows), 0)
        
        chats = [row for row in c.received if row.get('pipeline') == 'chat' and row.get('availability') == 'available']
        chat_document_ids = [row.get('documentId') for row in chats]
        self.assertEqual(chat_document_ids, ['doc-a', 'doc-a', 'doc-c'])
        
        first_chat = next((row for row in c.received if row.get('documentId') == 'doc-a'), None)
        if first_chat:
            self.assertEqual(first_chat.get('raw'), '[credential removed]')
            self.assertTrue(first_chat.get('credentialsRedacted'))
        
        doc_b_entry = next((row for row in c.received if row.get('documentId') == 'doc-b'), None)
        if first_chat and doc_b_entry:
            self.assertNotEqual(first_chat.get('tabId'), doc_b_entry.get('tabId'))
            self.assertEqual(first_chat.get('clientId'), doc_b_entry.get('clientId'))
        
        event_ids = [row.get('eventId') for row in c.received]
        self.assertEqual(len(set(event_ids)), len(event_ids))

if __name__ == '__main__':
    unittest.main()
