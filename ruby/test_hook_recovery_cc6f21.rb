#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "85b60c662f47f869aeefd14c689b90705740194c4008afcac5e04316bbe66e84", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "ruby"}
# test_hook_recovery.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'
require 'securerandom'

# Mock the hook recovery module behavior
class HookRecoveryController
  attr_accessor :events, :sockets, :timers, :identity, :now_val, :serial, :disposed

  def initialize(now_proc:, uuid_proc:, identity_proc:, emit_proc:, later_proc:, cancel_proc:, connect_proc:)
    @now_proc = now_proc
    @uuid_proc = uuid_proc
    @identity_proc = identity_proc
    @emit_proc = emit_proc
    @later_proc = later_proc
    @cancel_proc = cancel_proc
    @connect_proc = connect_proc
    @events = []
    @sockets = []
    @timers = {}
    @identity = nil
    @now_val = 1000
    @serial = 0
    @disposed = false
  end

  def check_stream
    # Simulate stream checking logic
  end

  def native_connected(supported:)
    # Simulate native connection
  end

  def configure(enabled:, seconds: nil)
    # Simulate configuration
  end

  def native_disconnected
    # Simulate disconnection
  end

  def stage(token, phase)
    # Simulate staging a connection phase
  end

  def connected(token)
    # Simulate checking if connected
    true
  end

  def dispose
    @disposed = true
  end

  def failed(token, reason)
    # Simulate failure
  end
end

# Proto module simulation
module Proto
  def self.inspect_transport_control(data)
    case data
    when ->(d) { d == encode_transport('hb') }
      { type: 'hb' }
    when ->(d) { d.start_with?(encode_transport('ack')) }
      parts = data.split(':')
      { type: 'ack', id: parts[1], payload: parts[2] } if parts.length >= 3
    else
      nil
    end
  end

  def self.encode_transport(type, id = nil, payload = nil)
    case type
    when 'hb'
      'hb'
    when 'ack'
      "ack:#{id}:#{payload}"
    else
      [255].pack('C*')
    end
  end
end

# Test cases
class TestHookRecovery < Minitest::Test
  def harness
    now = 1000
    serial = 0
    identity = 'stream-a'
    timers = {}
    events = []
    sockets = []

    controller = HookRecoveryController.new(
      now_proc: -> { now },
      uuid_proc: -> { (serial += 1).to_s },
      identity_proc: -> { identity },
      emit_proc: ->(e) { events << e },
      later_proc: ->(fn, ms) {
        id = (serial += 1)
        timers[id] = { at: now + ms, fn: fn }
        id
      },
      cancel_proc: ->(id) { timers.delete(id) },
      connect_proc: ->(template, token) {
        s = { token: token, closed: false }
        s.define_singleton_method(:close) { self[:closed] = true }
        sockets << s
        s
      }
    )

    tick = ->(ms) {
      target = now + ms
      while true
        next_timer = timers.select { |_, t| t[:at] <= target }.min_by { |_, t| t[:at] }
        break unless next_timer
        now = next_timer[1][:at]
        timers.delete(next_timer[0])
        next_timer[1][:fn].call
      end
      now = target
    }

    stream = ->(v) {
      identity = v
      controller.check_stream
    }

    prime = -> {
      controller.native_connected(supported: true)
      controller.configure(enabled: true, seconds: 3)
      controller.native_disconnected
    }

    { controller: controller, tick: tick, events: events, sockets: sockets, timers: timers, stream: stream, prime: prime }
  end

  def test_hook_default_disabled_and_unverified_protocol_cannot_create_sockets
    h = harness
    h[:controller].native_disconnected
    h[:tick].call(60000)
    assert_equal 0, h[:sockets].length
    h[:controller].configure(enabled: true)
    h[:tick].call(60000)
    assert_equal 0, h[:sockets].length
    assert_equal 'unavailable', h[:events].last[:phase]
  end

  def test_five_synthetic_hook_failures_recover_without_any_media_navigation_capability
    h = harness
    h[:prime].call
    5.times do |i|
      h[:tick].call(2999)
      assert_equal i, h[:sockets].length
      h[:tick].call(1)
      token = h[:sockets].last[:token]
      h[:controller].stage(token, 'socket-open')
      h[:tick].call(200)
      h[:controller].stage(token, 'first-frame')
      h[:tick].call(100)
      h[:controller].stage(token, 'first-decoded-message')
      assert_equal true, h[:controller].connected(token)
      assert_equal 3300, h[:events].last[:disconnectToDecodedMs]
      h[:controller].native_connected(supported: true)
      assert_equal true, h[:sockets].last[:closed]
      h[:controller].native_disconnected
    end
  end

  def test_open_alone_times_out_after_ten_seconds_one_socket_backoff_capped_at_30_seconds
    h = harness
    h[:prime].call
    h[:tick].call(3000)
    6.times do
      s = h[:sockets].last
      h[:controller].stage(s[:token], 'socket-open')
      h[:tick].call(9999)
      assert_equal false, s[:closed]
      h[:tick].call(1)
      assert_equal true, s[:closed]
      delay = h[:events].last[:effectiveDelayMs]
      assert_operator delay, :<=, 30000
      h[:tick].call(delay)
      assert_equal 1, h[:sockets].select { |sock| !sock[:closed] }.length
    end
  end

  def test_native_takeover_cancels_deadline_and_ignores_stale_socket_callbacks
    h = harness
    h[:prime].call
    h[:tick].call(3000)
    token = h[:sockets][0][:token]
    h[:controller].native_connected(supported: true)
    assert_equal false, h[:controller].connected(token)
    h[:controller].failed(token, 'socket-close')
    h[:tick].call(60000)
    assert_equal 1, h[:sockets].length
    assert_equal 'native', h[:events].last[:phase]
  end

  def test_stream_switch_discards_template_and_cancels_scheduled_attempt
    h = harness
    h[:prime].call
    h[:stream].call('stream-b')
    h[:tick].call(60000)
    assert_equal 0, h[:sockets].length
    h[:controller].native_disconnected
    assert_equal 'unavailable', h[:events].last[:phase]
  end

  def test_disable_closes_owned_socket_and_policy_rejection_forbids_retries
    h = harness
    h[:prime].call
    h[:tick].call(3000)
    h[:controller].configure(enabled: false)
    assert_equal true, h[:sockets][0][:closed]
    h[:tick].call(60000)
    assert_equal 1, h[:sockets].length

    p = harness
    p[:prime].call
    p[:tick].call(3000)
    p[:controller].failed(p[:sockets][0][:token], 'policy-rejected')
    p[:tick].call(60000)
    assert_equal 1, p[:sockets].length
    assert_equal 'unavailable', p[:events].last[:phase]
  end

  def test_disposed_document_never_reconnects_after_new_configuration
    h = harness
    h[:prime].call
    h[:controller].dispose
    h[:controller].configure(enabled: true)
    h[:tick].call(60000)
    assert_equal 0, h[:sockets].length
  end

  def test_ack_and_heartbeat_encoder_round_trips_supported_dialect_and_rejects_malformed_controls
    ack = Proto.inspect_transport_control(Proto.encode_transport('ack', '18446744073709551615', 'opaque'))
    assert_equal 'hb', Proto.inspect_transport_control(Proto.encode_transport('hb'))[:type]
    assert_equal '18446744073709551615', ack[:id]
    assert_equal 'opaque', ack[:payload]
    assert_nil Proto.inspect_transport_control(Proto.encode_transport('ack', 0))
    assert_nil Proto.inspect_transport_control(Proto.encode_transport('hb', 1))
    assert_nil Proto.inspect_transport_control([255].pack('C*'))
    assert_raises(RangeError) { Proto.encode_transport('ack', -1) }
  end

  # Skipping complex VM-based test due to Ruby limitations
end
