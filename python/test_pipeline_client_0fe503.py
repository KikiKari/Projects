#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2c5b2ac71c8158dd1915c236143096807f052320b0f34b2cf6a95147a1c84a8c", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "python"}
# test_pipeline_client.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import unittest
import asyncio
import os
import sys
from collections import defaultdict
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from cryptography.hazmat.backends import default_backend
import json
import time

class Storage:
    def __init__(self, data):
        self.data = data
    
    async def get(self, keys):
        if isinstance(keys, str):
            keys = [keys]
        return {key: self.data.get(key) for key in keys}
    
    async def set(self, values):
        self.data.update(values)

class Database:
    def __init__(self):
        self.rows = {}
    
    def transaction(self):
        class Transaction:
            def __init__(self, db):
                self.db = db
            
            def objectStore(self, name):
                class ObjectStore:
                    def __init__(self, db):
                        self.db = db
                    
                    def put(self, row):
                        class Request:
                            def __init__(self, db, row):
                                self.db = db
                                self.row = row
                                self.result = None
                                asyncio.get_event_loop().call_soon(self._execute)
                            
                            def _execute(self):
                                self.db.rows[self.row['eventId']] = self.row.copy()
                                if hasattr(self, 'onsuccess'):
                                    self.onsuccess()
                        
                        req = Request(self.db, self.row)
                        return req
                    
                    def delete(self, id):
                        class Request:
                            def __init__(self, db, id):
                                self.db = db
                                self.id = id
                                self.result = None
                                asyncio.get_event_loop().call_soon(self._execute)
                            
                            def _execute(self):
                                if self.id in self.db.rows:
                                    del self.db.rows[self.id]
                                if hasattr(self, 'onsuccess'):
                                    self.onsuccess()
                        
                        req = Request(self.db, id)
                        return req
                    
                    def getAll(self):
                        class Request:
                            def __init__(self, db):
                                self.db = db
                                self.result = None
                                asyncio.get_event_loop().call_soon(self._execute)
                            
                            def _execute(self):
                                self.result = list(self.db.rows.values())
                                if hasattr(self, 'onsuccess'):
                                    self.onsuccess()
                        
                        req = Request(self.db)
                        return req
                
                return ObjectStore(self.db)
        
        return Transaction(self)

class IndexedDB:
    @staticmethod
    def open(name, version=None):
        class Request:
            def __init__(self):
                self.result = None
                asyncio.get_event_loop().call_soon(self._execute)
            
            def _execute(self):
                self.result = Database()
                if hasattr(self, 'onsuccess'):
                    self.onsuccess()
        
        return Request()

class AbortSignal:
    @staticmethod
    def abort():
        pass

class ChromeRuntime:
    def __init__(self):
        self.id = 'self'

class ChromeAlarms:
    def create(self, *args):
        pass
    
    def addListener(self, *args):
        pass

class Chrome:
    def __init__(self, local_data, session_data, received):
        self.storage = type('', (), {
            'local': Storage(local_data),
            'session': Storage(session_data)
        })()
        self.runtime = ChromeRuntime()
        self.alarms = type('', (), {
            'create': lambda *args: None,
            'onAlarm': type('', (), {
                'addListener': lambda *args: None
            })()
        })()

class ClientTest(unittest.TestCase):
    def setUp(self):
        self.local = {'tlc-settings': {'universalCaptionApiKey': 'universal-secret', 'pairingCode': 'pair-secret'}}
        self.session = {}
        self.rows = {}
        self.received = []
        
        # Create a mock environment similar to the JS vm context
        self.chrome = Chrome(self.local, self.session, self.received)
        self.indexedDB = IndexedDB()
        self.AbortSignal = AbortSignal
        
        # Mock fetch function
        async def fetch(url, options=None):
            if url.endswith('/events'):
                body = json.loads(options['body']) if options and 'body' in options else {}
                self.received.append(body)
            return type('', (), {
                'ok': True,
                'json': lambda: asyncio.Future()
            })()
        
        # Set up the context with necessary globals
        self.context_globals = {
            'chrome': self.chrome,
            'indexedDB': self.indexedDB,
            'AbortSignal': self.AbortSignal,
            'fetch': fetch,
            'console': print
        }
        
        # Load and execute the pipeline-client.js file
        script_path = os.path.join(os.path.dirname(__file__), '../browser-extension/pipeline-client.js')
        with open(script_path, 'r') as f:
            script_content = f.read()
        
        # Execute the JavaScript code in a restricted environment
        exec(script_content, self.context_globals)
        
        # Access the TLCPipelines from the executed context
        self.api = self.context_globals['TLCPipelines']
    
    async def asyncSetUp(self):
        pass
    
    def test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate(self):
        async def run_test():
            await self.api.start(1, 'doc-a')
            await self.api.start(2, 'doc-b')
            await self.api.publish(1, 'chat', {'text': 'first'}, 'pair-secret', 'chat', 'doc-a')
            await self.api.start(1, 'doc-c')
            await self.api.publish(1, 'chat', {'text': 'late'}, 'late', 'chat', 'doc-a')
            await self.api.publish(1, 'chat', {'text': 'current'}, 'current', 'chat')
            
            for i in range(30):
                await asyncio.sleep(0)  # Yield control to allow async operations
                await self.api.flush()
            
            # Assertions
            self.assertEqual(len(self.rows), 0)
            chats = [row for row in self.received if row.get('pipeline') == 'chat' and row.get('availability') == 'available']
            self.assertEqual([row.get('documentId') for row in chats], ['doc-a', 'doc-a', 'doc-c'])
            self.assertEqual(chats[0].get('raw'), '[credential removed]')
            self.assertEqual(chats[0].get('credentialsRedacted'), True)
            b = next((row for row in self.received if row.get('documentId') == 'doc-b'), None)
            self.assertNotEqual(chats[0].get('tabId'), b.get('tabId'))
            self.assertEqual(chats[0].get('clientId'), b.get('clientId'))
            event_ids = [row.get('eventId') for row in self.received]
            self.assertEqual(len(set(event_ids)), len(event_ids))
        
        asyncio.run(run_test())

if __name__ == '__main__':
    unittest.main()
