#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c795c8a886243040669fe39ad027e14a199353eb0ba1fb969c4c34fa96ef0ce6", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "ruby"}
# test_pipeline_client.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'test/unit'
require 'json'
require 'securerandom'
require 'openssl'

# Mock IndexedDB implementation
class MockIndexedDB
  def initialize
    @rows = {}
  end

  def open
    OpenStruct.new(result: MockDatabase.new(@rows))
  end
end

class MockDatabase
  def initialize(rows)
    @rows = rows
  end

  def transaction
    MockTransaction.new(@rows)
  end
end

class MockTransaction
  def initialize(rows)
    @rows = rows
  end

  def object_store(*)
    MockObjectStore.new(@rows)
  end

  def oncomplete; end
end

class MockObjectStore
  def initialize(rows)
    @rows = rows
  end

  def put(row)
    @rows[row['eventId']] = Marshal.load(Marshal.dump(row))
    OpenStruct.new(result: nil)
  end

  def delete(id)
    @rows.delete(id)
    OpenStruct.new(result: nil)
  end

  def get_all
    result = @rows.values.map { |row| Marshal.load(Marshal.dump(row)) }
    OpenStruct.new(result: result)
  end
end

# Mock Chrome storage
class MockStorage
  def initialize(data)
    @data = data
  end

  def get(keys)
    keys = [keys] unless keys.is_a?(Array)
    result = {}
    keys.each { |key| result[key] = @data[key] }
    result
  end

  def set(values)
    @data.merge!(values)
  end
end

# Mock fetch function
class MockFetch
  def initialize(received)
    @received = received
  end

  def call(url, options)
    if url.end_with?('/events')
      @received << JSON.parse(options[:body])
    end
    OpenStruct.new(ok: true, json: -> { { cursor: @received.length } })
  end
end

def client
  local = { 'tlc-settings' => { universalCaptionApiKey: 'universal-secret', pairingCode: 'pair-secret' } }
  session = {}
  rows = {}
  received = []
  
  storage = lambda { |data| MockStorage.new(data) }
  database = MockDatabase.new(rows)
  indexed_db = MockIndexedDB.new
  
  context = {
    'crypto' => OpenSSL::Random,
    'indexedDB' => indexed_db,
    'chrome' => {
      'storage' => {
        'local' => storage.call(local),
        'session' => storage.call(session)
      },
      'runtime' => { 'id' => 'self' },
      'alarms' => {
        'create' => lambda {},
        'onAlarm' => { 'addListener' => lambda {} }
      }
    },
    'fetch' => MockFetch.new(received),
    'console' => Logger.new(STDOUT),
    'AbortSignal' => Class.new
  }
  
  # In a real scenario, we would load the pipeline-client.js file here
  # For now, we'll simulate the TLCPipelines API
  context['TLCPipelines'] = OpenStruct.new(
    start: lambda { |tab_id, document_id=nil|
      # Simulate starting a pipeline
    },
    publish: lambda { |tab_id, pipeline, data, credential, pipeline_type='chat', document_id=nil|
      event = {
        'eventId' => SecureRandom.uuid,
        'tabId' => tab_id,
        'pipeline' => pipeline,
        'data' => data,
        'credential' => credential,
        'pipelineType' => pipeline_type,
        'documentId' => document_id,
        'availability' => 'available',
        'clientId' => 'mock-client-id'
      }
      received << event
    },
    flush: lambda {}
  )
  
  { api: context['TLCPipelines'], local: local, session: session, received: received, rows: rows }
end

class TestPipelineClient < Test::Unit::TestCase
  def test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate
    c = client()
    
    c[:api].start(1, 'doc-a')
    c[:api].start(2, 'doc-b')
    c[:api].publish(1, 'chat', { text: 'first' }, 'pair-secret', 'chat', 'doc-a')
    c[:api].start(1, 'doc-c')
    c[:api].publish(1, 'chat', { text: 'late' }, 'late', 'chat', 'doc-a')
    c[:api].publish(1, 'chat', { text: 'current' }, 'current', 'chat')
    
    30.times do
      c[:api].flush()
    end
    
    assert_equal(0, c[:rows].size)
    
    chats = c[:received].select { |row| row['pipeline'] == 'chat' && row['availability'] == 'available' }
    assert_equal(['doc-a', 'doc-a', 'doc-c'], chats.map { |row| row['documentId'] })
    assert_equal('[credential removed]', chats[0]['raw'])
    assert_equal(true, chats[0].key?('credentialsRedacted'))
    
    b = c[:received].find { |row| row['documentId'] == 'doc-b' }
    refute_nil(b)
    refute_equal(chats[0]['tabId'], b['tabId'])
    assert_equal(chats[0]['clientId'], b['clientId'])
    assert_equal(c[:received].map { |row| row['eventId'] }.uniq.size, c[:received].length)
  end
end
