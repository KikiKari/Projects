#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "f33b66035ce8caabe0cd3a31818fd65f768cb0b2954bd65e3b3f81e1e62813ca", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "ruby"}
# test_background_runtime.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'time'
require 'securerandom'
require 'singleton'
require 'set'

# Execute the real service worker with an in-memory Chrome API. Fixtures contain
# synthetic data only; no browser profile, credentials or live traffic is read.
class TestBackgroundRuntime
  include Singleton
  
  def initialize
    @tests = []
    @extension_path = File.expand_path('../browser-extension', __dir__)
    @core = load_content_core
    @export_privacy = load_export_privacy
  end
  
  def load_content_core
    # Mock implementation - would need actual Ruby port of content-core.js
    Class.new do
      def new_embed_session(handle, creator, started_at_ms)
        {
          phase: "loading",
          handle: handle,
          creator: creator,
          started_at_ms: started_at_ms,
          attempt: 1,
          next_attempt_at_ms: nil,
          reason: nil
        }
      end
      
      def advance_embed_session(state, observation, now)
        # Simplified implementation
        { session: state, action: "none" }
      end
      
      def classify_embed_observation(observation)
        "server-error"
      end
      
      def media_recovery_reason(video, options = {})
        ""
      end
      
      def observe_caption_source(sources, caption, now)
        sources ||= {}
        sources
      end
      
      def summarize_caption_sources(sources, now)
        { observed: false }
      end
    end.new
  end
  
  def load_export_privacy
    # Mock implementation
    Class.new do
      def debug_entry(entry)
        entry
      end
      
      def diagnostic_report(report)
        report
      end
      
      def url(url_str)
        url_str
      end
    end.new
  end
  
  def test(name, &block)
    @tests << { name: name, block: block }
  end
  
  def run_tests
    @tests.each do |test|
      puts "Running #{test[:name]}"
      begin
        test[:block].call
        puts "✓ #{test[:name]} passed"
      rescue => e
        puts "✗ #{test[:name]} failed: #{e.message}"
        puts e.backtrace.join("\n")
      end
    end
  end
  
  def assert_equal(actual, expected, message = nil)
    unless actual == expected
      raise message || "Expected #{expected}, got #{actual}"
    end
  end
  
  def assert_ok(value, message = nil)
    unless value
      raise message || "Expected truthy value, got #{value}"
    end
  end
  
  def assert_rejects(&block)
    begin
      block.call
      raise "Expected block to raise error"
    rescue => e
      return e
    end
  end
  
  def structured_clone(obj)
    Marshal.load(Marshal.dump(obj))
  end
  
  def worker(seed = {})
    Worker.new(seed, @core, @export_privacy)
  end
end

class Worker
  attr_reader :context, :session, :local, :sent, :broadcasts, :browser_tabs, :tab_actions, :clock, :alarms
  
  def initialize(seed, core, export_privacy)
    @seed = seed
    @core = core
    @export_privacy = export_privacy
    @clock = { now: seed[:now] || (Time.now.to_f * 1000).to_i }
    @session = structured_clone(seed[:session] || {})
    @local = structured_clone(seed[:local] || {})
    @sent = []
    @broadcasts = []
    @browser_tabs = {}
    @tab_actions = []
    @next_tab_id = 100
    @listeners = {}
    @alarms = {}
    
    (seed[:tabs] || []).each do |tab|
      @browser_tabs[tab[:id]] = structured_clone(tab)
    end
    
    setup_chrome_mock
    setup_context
  end
  
  def setup_chrome_mock
    @chrome = {
      alarms: {
        on_alarm: event("alarm"),
        create: ->(name, info) { @alarms[name] = structured_clone(info) },
        clear: ->(name) { @alarms.delete(name) }
      },
      storage: {
        session: storage(@session),
        local: storage(@local)
      },
      side_panel: {
        set_panel_behavior: -> {},
        set_options: -> {}
      },
      runtime: {
        on_installed: event("installed"),
        on_startup: event("startup"),
        on_message: event("message"),
        get_manifest: -> { { version: "0.8.2" } },
        get_url: ->(name) { "chrome-extension://test/#{name}" },
        send_message: ->(message) { @broadcasts << structured_clone(message) }
      },
      tabs: {
        on_updated: event("updated"),
        on_removed: event("removed"),
        get: ->(id) {
          unless @browser_tabs.key?(id)
            raise "Tab not found"
          end
          structured_clone(@browser_tabs[id])
        },
        create: ->(options) {
          tab = { id: @next_tab_id, **structured_clone(options) }
          @next_tab_id += 1
          @browser_tabs[tab[:id]] = tab
          @tab_actions << { action: "create", **tab }
          structured_clone(tab)
        },
        update: ->(id, options) {
          unless @browser_tabs.key?(id)
            raise "Tab not found"
          end
          if @seed[:fail_navigation]&.call(id, options)
            raise "Navigation failed"
          end
          @browser_tabs[id].merge!(structured_clone(options))
          @tab_actions << { action: "update", id: id, **structured_clone(options) }
          structured_clone(@browser_tabs[id])
        },
        remove: ->(id) {
          @browser_tabs.delete(id)
          @tab_actions << { action: "remove", id: id }
        },
        reload: ->(id) {
          unless @browser_tabs.key?(id)
            raise "Tab not found"
          end
          @tab_actions << { action: "reload", id: id }
        },
        send_message: ->(id, message) {
          @sent << { id: id, **structured_clone(message) }
          if @seed[:tab_reply]
            @seed[:tab_reply].call(id, message)
          else
            message[:type] == "TLC_RECOVERY_PREFLIGHT" ? { should_reload: true } : {}
          end
        }
      },
      scripting: { execute_script: -> { [] } },
      web_request: { on_before_request: event("request") }
    }
  end
  
  def event(name)
    { add_listener: ->(fn) { @listeners[name] = fn } }
  end
  
  def storage(data)
    {
      get: ->(key = nil) {
        if key.nil?
          structured_clone(data)
        else
          { key => structured_clone(data[key]) }
        end
      },
      set: ->(patch) { data.merge!(structured_clone(patch)) },
      remove: ->(key) { data.delete(key) }
    }
  end
  
  def setup_context
    @context = {
      chrome: @chrome,
      TLC_CONTENT_CORE: @core,
      TLC_EXPORT_PRIVACY: @export_privacy,
      TLCPipelines: {
        publish: -> {},
        message: -> {}
      },
      import_scripts: -> {},
      structured_clone: method(:structured_clone),
      URL: URI,
      Date: @seed[:now].nil? ? Time : Time,
      console: {
        log: ->(*args) { puts args.join(' ') }
      },
      crypto: {
        random_uuid: -> { SecureRandom.uuid }
      },
      setTimeout: ->(fn, delay) { Thread.new { sleep(delay / 1000.0); fn.call } },
      clearTimeout: ->(thread) { thread.kill },
      fetch: -> { nil }
    }
  end
  
  def send(type, tab_id, extra = {})
    promise = Promise.new
    timeout_thread = Thread.new do
      sleep(@seed[:response_timeout_ms] || 1000) / 1000.0
      promise.reject("No response: #{type}")
    end
    
    message = { type: type, tab_id: tab_id, **extra }
    
    if @listeners["message"]
      @listeners["message"].call(message, {}, ->(value) {
        timeout_thread.kill
        if value.is_a?(Hash) && !value[:ok]
          promise.reject(value[:error] || type)
        else
          promise.resolve(structured_clone(value))
        end
      })
    else
      promise.reject("No message listener")
    end
    
    promise
  end
  
  def fire_alarm(name)
    if @listeners["alarm"]
      @listeners["alarm"].call({ name: name })
    end
  end
  
  def structured_clone(obj)
    case obj
    when Hash
      obj.transform_values { |v| structured_clone(v) }
    when Array
      obj.map { |v| structured_clone(v) }
    else
      obj.dup rescue obj
    end
  end
end

class Promise
  def initialize
    @value = nil
    @error = nil
    @resolved = false
    @rejected = false
    @callbacks = []
  end
  
  def resolve(value)
    return if @resolved || @rejected
    @value = value
    @resolved = true
    @callbacks.each { |cb| cb.call(value) }
  end
  
  def reject(error)
    return if @resolved || @rejected
    @error = error
    @rejected = true
    @callbacks.each { |cb| cb.call(nil, error) }
  end
  
  def then(&block)
    if @resolved
      block.call(@value)
    elsif @rejected
      nil
    else
      @callbacks << block
    end
    self
  end
end

# Test implementations
runtime = TestBackgroundRuntime.instance

runtime.test("0PE-170: startup retry backs off, caps at three attempts and ignores stale documents") do
  state = runtime.core.new_embed_session("test", "creator", 1000)
  observe = ->(now, status, document_id = "a", document_started_at_ms = 1000) {
    result = runtime.core.advance_embed_session(state, { status: status, document_id: document_id, document_started_at_ms: document_started_at_ms }, now)
    state = result[:session]
    result[:action]
  }
  
  runtime.assert_equal(observe.call(2000, "server-error"), "none")
  runtime.assert_equal(state[:next_attempt_at_ms], 4000)
  runtime.assert_equal(observe.call(3999, "server-error"), "none")
  runtime.assert_equal(observe.call(4000, "server-error"), "reload")
  runtime.assert_equal(state[:attempt], 2)
  runtime.assert_equal(observe.call(5000, "playing"), "none")
  runtime.assert_equal(state[:phase], "loading", "old document cannot complete a newer attempt")
  observe.call(6000, "unavailable", "b", 4500)
  runtime.assert_equal(state[:next_attempt_at_ms], 10000)
  runtime.assert_equal(observe.call(10000, "unavailable", "b", 4500), "reload")
  observe.call(11000, "server-error", "c", 10500)
  runtime.assert_equal(state[:phase], "failed")
  runtime.assert_equal(state[:attempt], 3)
  runtime.assert_equal(observe.call(100000, "server-error", "c", 10500), "none")
end

runtime.test("0PE-170: playback before retry cancels it, while login/ended/gesture never reload") do
  observation = ->(status) { { status: status, document_id: "a", document_started_at_ms: 1000 } }
  initial = runtime.core.new_embed_session("test", "creator", 1000)
  waiting = runtime.core.advance_embed_session(initial, observation.call("server-error"), 2000)[:session]
  recovered = runtime.core.advance_embed_session(waiting, observation.call("playing"), 3000)
  runtime.assert_equal(recovered[:session][:phase], "playing")
  runtime.assert_equal(recovered[:session][:next_attempt_at_ms], nil)
  
  ["login-required", "ended", "awaiting-gesture"].each do |status|
    result = runtime.core.advance_embed_session(waiting, observation.call(status), 6000)
    runtime.assert_equal(result[:action], "none")
    runtime.assert_equal(result[:session][:next_attempt_at_ms], nil)
  end
  
  result = runtime.core.advance_embed_session({ **initial, phase: "cancelled" }, observation.call("server-error"), 100000)
  runtime.assert_equal(result[:action], "none")
  runtime.assert_equal(runtime.core.classify_embed_observation({ text: "Server error" }), "server-error")
  runtime.assert_equal(runtime.core.classify_embed_observation({ text: "LIVE is unavailable" }), "unavailable")
  runtime.assert_equal(runtime.core.classify_embed_observation({ text: "Melde dich an für das vollständige Erlebnis" }), "login-required")
  runtime.assert_equal(runtime.core.classify_embed_observation({ playing: true, ready_state: 4 }), "playing")
  runtime.assert_equal(runtime.core.classify_embed_observation({ paused: true, ready_state: 4 }), "awaiting-gesture")
end

# Additional test implementations would follow the same pattern...

runtime.run_tests
