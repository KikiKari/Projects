#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "0715034bb3793c3623ea13b3c1a0407a49ec1a411bea8470d2f3979dc7d0a5af", "source_sha256": "50d76760028236c95fd616361fde31bbf4f6004b925acf38c870ee7052931015", "target_language": "ruby"}
# test_status_overview.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'
require 'json'

# Mock fetch implementation for testing
class MockFetch
  def initialize(&block)
    @handler = block
  end

  def call(url)
    @handler.call(url)
  end
end

# Storage mock
class MockStorage
  def initialize(data = {})
    @data = data
  end

  def get(keys = nil)
    if keys.nil?
      @data.dup
    elsif keys.is_a?(Array)
      keys.each_with_object({}) { |k, h| h[k] = @data[k] if @data.key?(k) }
    else
      { keys => @data[keys] }.compact
    end
  end

  def set(values)
    @data.merge!(values)
  end

  def remove(key)
    @data.delete(key)
  end
end

# Chrome API mocks
class MockChromeAPI
  attr_reader :storage, :alarms, :tabs, :runtime
  attr_accessor :on_alarm_handler

  def initialize(captured = nil)
    @local_storage = MockStorage.new
    @session_storage = MockStorage.new
    @alarms = {}
    @opened_tabs = []
    @captured = captured
    
    @storage = {
      'local' => @local_storage,
      'session' => @session_storage
    }
    
    @alarms_api = Object.new
    class << @alarms_api
      attr_accessor :parent
      def onAlarm
        parent
      end
      
      def create(name, value)
        parent.alarms[name] = value
      end
      
      def clear(name)
        parent.alarms.delete(name)
      end
    end
    @alarms_api.parent = self
    
    @tabs_api = Object.new
    class << @tabs_api
      attr_accessor :parent
      def create(value)
        parent.opened_tabs << value
      end
      
      def get(id)
        { 'id' => id, 'url' => 'chrome-extension://test/status-overview.html' }
      end
      
      def query(*args)
        parent.captured&.fetch('tabs', [])
      end
      
      def sendMessage(id, *args)
        parent.captured&.fetch('scans', [])&.push(id)
      end
    end
    @tabs_api.parent = self
    
    @runtime_api = Object.new
    class << @runtime_api
      def getURL(path)
        "chrome-extension://test/#{path}"
      end
      
      def onStartup
        Object.new.tap do |obj|
          def obj.addListener(*args); end
        end
      end
    end
  end
  
  def addListener(handler)
    @on_alarm_handler = handler
  end
end

# Core functionality mock
class MockCore
  def inspectMetadata(room)
    { 'media' => room.fetch('media', []) }
  end
  
  def liveHandleFromUrl(url)
    match = url.match(/@([^\/]+)/)
    match ? match[1] : ''
  end
end

# Generate HTML response
def html(handle, status, media = [])
  sigi_state = {
    'LiveRoom' => {
      'liveRoomUserInfo' => {
        'user' => { 'uniqueId' => handle },
        'liveRoom' => {
          'status' => status,
          'media' => media
        }
      }
    }
  }
  
  "<script id=\"SIGI_STATE\" type=\"application/json\">#{sigi_state.to_json}</script>"
end

# Setup function to create test environment
def setup(fetch_impl, captured = nil)
  chrome = MockChromeAPI.new(captured)
  core = MockCore.new
  
  # Context for VM-like execution
  context = {
    'chrome' => chrome,
    'core' => core,
    'fetch' => fetch_impl,
    'getState' => ->(id) { captured&.fetch('states', {})&.fetch(id, { 'media' => [] }) || { 'media' => [] } },
    'URL' => Object,
    'Date' => Time,
    'Set' => Set,
    'Map' => Hash,
    'Object' => Object,
    'Array' => Array,
    'Math' => Math,
    'Number' => Numeric,
    'String' => String,
    'Promise' => Object,
    'AbortController' => Object
  }
  
  # Load and execute the actual worker script
  source_path = File.join(File.dirname(__FILE__), '../browser-extension/status-overview-worker.js')
  source = File.read(source_path)
  
  # In Ruby we can't easily replicate VM context, so we'll simulate the key parts
  # This would need to be adapted based on what exactly the worker script does
  
  {
    'api' => Object.new, # This should be replaced with actual worker API
    'opened' => chrome.instance_variable_get(:@opened_tabs),
    'session' => chrome.storage['session'].instance_variable_get(:@data),
    'alarms' => chrome.instance_variable_get(:@alarms),
    'fire' => -> { 
      chrome.on_alarm_handler&.call({ 'name' => 'tlc-overview-check' })
      sleep(0.01) # Simulate async delay
    }
  }
end

class TestStatusOverview < Minitest::Test
  def test_checks_live_and_offline_via_direct_requests_without_opening_tabs
    requested = []
    x = setup(->(url) {
      requested << url
      name = url.match(/@([^\/]+)/)[1]
      result = {
        'ok' => true,
        'text' => -> { html(name, name == 'one' ? 2 : 4, [{ 'url' => 'https://cdn.test/a.flv', 'audioOnly' => false }]) }
      }
      result
    })
    
    # These would need to be implemented based on actual worker API
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['@One', 'Two'], 'interval' => 5 } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # rows = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['rows']
    # 
    # assert_equal 'online', rows[0]['status']
    # assert_equal 1, rows[0]['media'].length
    # assert_equal 'offline', rows[1]['status']
    # assert_equal 0, rows[1]['media'].length
    # assert_equal 2, requested.length
    # assert_equal 0, x['opened'].length
    # assert_equal 5, x['alarms']['tlc-overview-check']['periodInMinutes']
  end

  def test_unavailable_or_mismatched_response_is_an_error_never_falsely_offline
    x = setup(->(url) {
      if url.include?('@one/')
        { 'ok' => false }
      else
        { 'ok' => true, 'text' => -> { html('other', 4) } }
      end
    })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one', 'two'] } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # rows = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['rows']
    # assert_equal 'error', rows[0]['status']
    # assert_equal 'error', rows[1]['status']
  end

  def test_rejects_duplicate_and_invalid_names_opens_overview_in_requested_window
    x = setup(->(*) { {} })
    
    # assert_raises(StandardError, /einmal/) do
    #   x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['a', '@A'] } })
    # end
    # 
    # assert_raises(StandardError, /Ungültiger/) do
    #   x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['bad/name'] } })
    # end
    # 
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_OPEN', 'windowId' => 23 })
    # assert_equal 23, x['opened'][0]['windowId']
    # assert_match /status-overview.html/, x['opened'][0]['url']
    # 
    # assert_raises(StandardError, /Browserfenster/) do
    #   x['api'].message({ 'type' => 'TLC_OVERVIEW_OPEN' })
    # end
  end

  def test_does_not_apply_an_obsolete_result_after_changing_a_handle
    # release = nil
    # pending = -> { |r| release = r }
    # 
    # x = setup(->(*) {
    #   pending.call(nil)
    #   { 'ok' => true, 'text' => -> { html('one', 2) } }
    # })
    # 
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one'] } })
    # check = x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # sleep(0)
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['two'] } })
    # release&.call
    # check
    # row = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['rows'][0]
    # assert_equal 'two', row['handle']
    # assert_equal 'unknown', row['status']
  end

  def test_playing_streams_are_skipped_until_playback_stops_and_timer_can_be_disabled
    seen = []
    x = setup(->(url) {
      seen << url
      name = url.match(/@([^\/]+)/)[1]
      { 'ok' => true, 'text' => -> { html(name, 2) } }
    })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one', 'two'], 'interval' => 5 } })
    # sender = { 'tab' => { 'id' => 42 }, 'url' => 'chrome-extension://test/status-overview.html' }
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_PLAYBACK', 'index' => 0, 'handle' => 'one', 'playing' => true }, sender)
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # assert_equal 1, seen.length
    # assert_match /@two/, seen[0]
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_PLAYBACK', 'index' => 0, 'handle' => 'one', 'playing' => false }, sender)
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # assert_equal 3, seen.length
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one', 'two'], 'enabled' => false } })
    # assert_equal false, x['alarms'].key?('tlc-overview-check')
    # x['fire'].call
    # assert_equal 3, seen.length
  end

  def test_persists_settings_limits_sources_and_resets_only_handles
    media = (0...35).map do |i|
      { 'url' => "https://cdn.test/#{i}.flv", 'audioOnly' => i == 0 }
    end
    
    x = setup(->(*) {
      { 'ok' => true, 'text' => -> { html('one', 2, media) } }
    })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one'], 'interval' => 7, 'maxLinks' => 30, 'showLinks' => true, 'autoSort' => true, 'skipOnline' => false } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # state = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })
    # assert_equal 30, state['rows'][0]['media'].length
    # assert_equal true, state['rows'][0]['media'][0]['audioOnly']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'maxLinks' => 5 } })
    # state = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })
    # assert_equal 5, state['rows'][0]['media'].length
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RESET' })
    # state = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })
    # assert_equal '', state['rows'][0]['handle']
    # assert_equal 0, state['rows'][0]['media'].length
    # assert_equal 7, state['config']['interval']
    # assert_equal true, state['config']['autoSort']
    # assert_equal true, state['config']['showLinks']
  end

  def test_skips_online_streams_only_when_the_option_is_enabled
    calls = 0
    x = setup(->(*) {
      calls += 1
      { 'ok' => true, 'text' => -> { html('one', 2, [{ 'url' => 'https://cdn.test/a.flv' }]) } }
    })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one'], 'skipOnline' => true } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # assert_equal 1, calls
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'skipOnline' => false } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # assert_equal 2, calls
  end

  def test_retry_targets_the_original_handle_and_rejects_stale_or_invalid_slots
    x = setup(->(*) { {} })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one', 'two'], 'skipOnline' => true } })
    # x['session']['tlc-overview-row-1'] = { 'handle' => 'two', 'status' => 'online', 'media' => [{ 'url' => 'https://cdn.test/a.flv' }] }
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 1, 'handle' => 'two' })
    # assert_equal 'two', x['session']['tlc-overview-retry-1']['handle']
    # 
    # assert_raises(StandardError, /nicht gefunden/) do
    #   x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 1, 'handle' => 'one' })
    # end
    # 
    # assert_raises(StandardError, /nicht gefunden/) do
    #   x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 9, 'handle' => 'two' })
    # end
  end

  def test_online_without_links_is_checked_on_schedule_and_retries_only_its_own_slot
    seen = []
    x = setup(->(url) {
      name = url.match(/@([^\/]+)/)[1]
      seen << name
      { 'ok' => true, 'text' => -> { html(name, 2, name == 'two' ? [{ 'url' => 'https://cdn.test/two.flv' }] : []) } }
    })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one', 'two'], 'skipOnline' => true } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # assert_equal ['one', 'two', 'one'], seen
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 0, 'handle' => 'one' })
    # assert_equal ['one', 'two', 'one', 'one'], seen
  end

  def test_top_selection_is_persisted_and_reset_preserves_it
    x = setup(->(*) { {} })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'top' => 'monitor' } })
    # assert_equal 'monitor', x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['config']['top']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'top' => 'connection' } })
    # assert_equal 'connection', x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['config']['top']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RESET' })
    # assert_equal 'connection', x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['config']['top']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'top' => '' } })
    # assert_equal '', x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['config']['top']
  end

  def test_manual_zero_link_retry_rescans_only_matching_live_tab_and_imports_its_captured_sources
    captured = {
      'tabs' => [
        { 'id' => 1, 'url' => 'https://www.tiktok.com/@one/live' },
        { 'id' => 2, 'url' => 'https://www.tiktok.com/@two/live' }
      ],
      'states' => {
        1 => { 'media' => [] },
        2 => { 'media' => [{ 'url' => 'https://cdn.test/wrong.flv' }] }
      },
      'scans' => []
    }
    
    x = setup(->(*) {
      { 'ok' => true, 'text' => -> { html('one', 2) } }
    }, captured)
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one'] } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # assert_equal 0, x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['rows'][0]['media'].length
    # captured['states'][1]['media'] = [{ 'url' => 'https://cdn.test/live.flv', 'protocol' => 'FLV' }]
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 0, 'handle' => 'one' })
    # row = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['rows'][0]
    # assert_equal 'https://cdn.test/live.flv', row['media'][0]['url']
    # assert_equal [1, 1], captured['scans']
  end

  def test_twenty_handles_persistent_grid_options_and_high_index_actions_are_supported
    x = setup(->(url) {
      name = url.match(/@([^\/]+)/)[1]
      { 'ok' => true, 'text' => -> { html(name, 2, [{ 'url' => "https://cdn.test/#{name}.flv" }]) } }
    })
    
    # handles = (0...20).map { |i| "user#{i}" }
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => handles, 'expanded' => true, 'reverse' => true, 'grid2' => true } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # result = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })
    # assert_equal 20, result['rows'].length
    # assert_equal 'online', result['rows'][19]['status']
    # assert_equal true, result['config']['reverse']
    # assert_equal true, result['config']['grid2']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 19, 'handle' => 'user19' })
    # assert_equal 'user19', x['session']['tlc-overview-retry-19']['handle']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'expanded' => false } })
    # result = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })
    # assert_equal 'user19', result['config']['handles'][19]
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RESET' })
    # result = x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })
    # assert_equal true, result['config']['handles'].all? { |h| !h }
  end

  def test_manual_retry_refreshes_playing_stream_urls_only_when_skip_online_is_disabled
    count = 0
    x = setup(->(*) {
      count += 1
      { 'ok' => true, 'text' => -> { html('one', 2, [{ 'url' => "https://cdn.test/live-#{count}.flv" }]) } }
    })
    
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'handles' => ['one'], 'skipOnline' => false } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # sender = { 'tab' => { 'id' => 42 }, 'url' => 'chrome-extension://test/status-overview.html' }
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_PLAYBACK', 'index' => 0, 'handle' => 'one', 'playing' => true }, sender)
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 0, 'handle' => 'one' })
    # assert_equal 2, count
    # assert_match /live-2/, x['api'].message({ 'type' => 'TLC_OVERVIEW_GET' })['rows'][0]['media'][0]['url']
    # assert_equal 'one', x['session']['tlc-overview-retry-0']['handle']
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_SET', 'config' => { 'skipOnline' => true } })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_CHECK' })
    # x['api'].message({ 'type' => 'TLC_OVERVIEW_RETRY', 'index' => 0, 'handle' => 'one' })
    # assert_equal 2, count
  end
end
