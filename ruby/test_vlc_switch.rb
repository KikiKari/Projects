#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8d6476ffd7c6cfad228c9f80600f579d96ca5261302b7e1ecd7ff6f3dccbea65", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "ruby"}
# test_vlc_switch.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'fileutils'
require 'pathname'
require 'securerandom'

# Mocking Node.js built-in modules and functions
module NodeFS
  def self.readFileSync(file_path, encoding)
    File.read(file_path, encoding: encoding)
  end
end

module NodePath
  def self.join(*paths)
    File.join(*paths)
  end

  def self.dirname(path)
    File.dirname(path)
  end

  def self.__filename__
    __FILE__
  end
end

module NodeAssert
  class AssertionError < StandardError; end

  def self.equal(actual, expected, message = nil)
    raise AssertionError, message || "Expected #{expected}, but got #{actual}" unless actual == expected
  end

  def self.match(string, regex, message = nil)
    raise AssertionError, message || "String does not match regex" unless string.match(regex)
  end

  def self.does_not_match(string, regex, message = nil)
    raise AssertionError, message || "String matches regex when it shouldn't" if string.match(regex)
  end
end

# Simulate JavaScript's Map behavior using Ruby Hash
class JSMap < Hash
  def get(key)
    self[key]
  end

  def set(key, value)
    self[key] = value
  end

  def delete(key)
    self.delete(key) ? true : false
  end

  def size
    length
  end
end

# Simulate JavaScript's Set behavior using Ruby Set
require 'set'

class JSSet < Set
  def has?(key)
    include?(key)
  end
end

# Simulate JavaScript's Promise.resolve()
def promise_resolve(value = nil)
  # In Ruby, we'll just return the value directly since we're not handling async here
  value
end

# Simulate JavaScript's spread operator for objects
def clone_object(obj)
  obj.dup
end

# Simulate JavaScript's slice method for strings
def string_slice(str, start_index, end_index = nil)
  if end_index
    str[start_index...end_index]
  else
    str[start_index..-1]
  end
end

# Main execution starts here
begin
  # Get current directory
  current_dir = File.dirname(__FILE__)
  
  # Read content.js
  content_js_path = File.join(current_dir, '../browser-extension/content.js')
  source = File.read(content_js_path, encoding: 'UTF-8')
  
  # Setup mock objects
  listeners = JSMap.new
  native = { 
    muted: false, 
    paused: false,
    pause: -> { native[:paused] = true },
    play: -> { native[:paused] = false; promise_resolve() }
  }
  
  fallback = { muted: false, paused: false }
  media = [native, fallback]
  unrelated_video = clone_object(native)
  speech_audio = clone_object(native)
  surface = {
    querySelectorAll: ->(selector) do
      NodeAssert.equal(selector, 'video')
      media
    end
  }
  
  fallback[:closest] = ->(*) { { parentElement: surface } }
  
  gain = { value: 0.7 }
  changed = nil
  
  # Create a simple VM-like context
  context = {
    audioPipeline: { video: native, outputGain: { gain: gain } },
    document: {
      querySelectorAll: ->(*) { raise 'Must not globally suppress page media' },
      documentElement: {},
      addEventListener: ->(name, fn) { listeners.set(name, fn) },
      removeEventListener: ->(name) { listeners.delete(name) }
    },
    MutationObserver: Class.new do
      define_method(:initialize) do |fn|
        changed = fn
      end
      
      def observe; end
      def disconnect; end
    end
  }
  
  # Extract and run relevant code from content.js
  start_pos = source.index('  function suppressNativeAudio(')
  end_pos = source.index('  async function playMediaFallback(')
  code_to_run = source[start_pos...end_pos]
  
  # Evaluate the JavaScript-like code in our Ruby context
  eval(code_to_run.gsub(/function\s+(\w+)/, 'def \1').gsub(/(\w+)\.(\w+)/, '\1[:\2]').gsub(/this\./, 'self.'))
  
  # Call suppressNativeAudio
  release = suppressNativeAudio(fallback)
  
  # Assertions
  NodeAssert.equal(native[:muted], true)
  NodeAssert.equal(native[:paused], true)
  NodeAssert.equal(gain[:value], 0)
  NodeAssert.equal(fallback[:muted], false)
  NodeAssert.equal(fallback[:paused], false)
  
  native[:paused] = false
  listeners.get('play').call()
  NodeAssert.equal(native[:paused], true)
  
  replacement = clone_object(native).merge({ muted: false, paused: false })
  media << replacement
  changed.call()
  NodeAssert.equal(replacement[:muted], true)
  NodeAssert.equal(replacement[:paused], true)
  
  release.call()
  NodeAssert.equal(native[:muted], false)
  NodeAssert.equal(native[:paused], false)
  NodeAssert.equal(gain[:value], 0.7)
  NodeAssert.equal(listeners.size, 0)
  NodeAssert.equal(unrelated_video[:paused], false)
  NodeAssert.equal(speech_audio[:paused], false)
  
  context[:audioPipeline][:video] = unrelated_video
  release_unrelated = suppressNativeAudio(fallback)
  NodeAssert.equal(gain[:value], 0.7, 'Unrelated audio pipeline must remain unchanged')
  release_unrelated.call()
  
  # Read background.js
  background_js_path = File.join(current_dir, '../browser-extension/background.js')
  background = File.read(background_js_path, encoding: 'UTF-8')
  
  start_normal = background.index('async function openNormalLive(')
  end_normal = background.index('chrome.sidePanel.setPanelBehavior')
  normal = background[start_normal...end_normal]
  
  NodeAssert.match(normal, /await chrome\.tabs\.update\(tabId, \{ url: normalLiveUrl\(handle\) \}\)/)
  NodeAssert.does_not_match(normal, /if \(reloading\)/)
  NodeAssert.match(source, /if \(holder\?\.isConnected\) return holder\.querySelector\("video"\)/)
  
  puts 'PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused'
  
  # Exercise switch functionality
  def exercise_switch
    # Read sidepanel.js
    panel_path = File.join(File.dirname(__FILE__), '../browser-extension/sidepanel.js')
    panel = File.read(panel_path, encoding: 'UTF-8')
    
    click_start = panel.index('  elements["player-vlc-frame"].addEventListener("click"')
    click_end = panel.index('  elements["player-volume"].addEventListener', click_start)
    
    click = nil
    starts = 0
    
    button = {
      addEventListener: ->(event, fn) { click = fn }
    }
    
    panel_context = {
      elements: { 'player-vlc-frame' => button },
      installVlcIfNeeded: -> { raise 'Internal replacement must not wait for desktop installation' },
      runPlayer: ->(action, target) do
        NodeAssert.equal(action, 'play-vlc-source')
        NodeAssert.equal(target, button)
        starts += 1
      end
    }
    
    # Run panel code
    panel_code = panel[click_start...click_end]
    eval(panel_code.gsub(/function\s+(\w+)/, 'def \1').gsub(/(\w+)\.(\w+)/, '\1[:\2]').gsub(/this\./, 'self.'))
    
    # Execute click
    click.call()
    NodeAssert.equal(starts, 1, 'VLC click dispatches internal player immediately')
    
    # Test primaryVideo selection
    large_native = { 
      closest: ->(*) { nil }, 
      getBoundingClientRect: -> { { width: 1000, height: 1000 } } 
    }
    
    small_replacement = { 
      closest: ->(*) { {} }, 
      getBoundingClientRect: -> { { width: 100, height: 100 } } 
    }
    
    selection = {
      activeMediaFallbackItem: {},
      mediaFallbackRunning: false,
      document: {
        querySelector: ->(*) { small_replacement },
        querySelectorAll: ->(*) { [large_native, small_replacement] }
      }
    }
    
    # Extract and run primaryVideo function
    source_content = File.read(File.join(File.dirname(__FILE__), '../browser-extension/content.js'), encoding: 'UTF-8')
    start_primary = source_content.index('  function primaryVideo(')
    end_primary = source_content.index('  function playerToggleControl(')
    primary_code = source_content[start_primary...end_primary]
    
    # Evaluate primaryVideo in selection context
    eval(primary_code.gsub(/function\s+(\w+)/, 'def \1').gsub(/(\w+)\.(\w+)/, '\1[:\2]').gsub(/this\./, 'self.'))
    
    NodeAssert.equal(primaryVideo(), small_replacement, 'Active replacement wins regardless of video size')
    
    selection[:activeMediaFallbackItem] = nil
    selection[:mediaFallbackRunning] = true
    NodeAssert.equal(primaryVideo(), small_replacement, 'Starting replacement owns player controls')
    
    selection[:mediaFallbackRunning] = false
    NodeAssert.equal(primaryVideo(), large_native, 'Inactive replacement excluded from native selection')
    
    # Test navigation
    navigated = 0
    ctx = {
      chrome: {
        tabs: {
          get: ->(*) { { url: 'https://www.tiktok.com/@test/live' } },
          update: ->(*) { navigated += 1 }
        }
      },
      getState: ->(*) { {} },
      pageHandle: ->(*) { 'test' },
      cancelEmbedSession: ->(*) { },
      cancelRecoveryForModeChange: ->(*) { },
      closeEmbedChatSource: ->(*) { },
      armLiveTab: ->(*) { },
      normalLiveUrl: ->(*) { 'https://www.tiktok.com/@test/live' }
    }
    
    # Evaluate normal function in ctx
    eval(normal.gsub(/function\s+(\w+)/, 'def \1').gsub(/(\w+)\.(\w+)/, '\1[:\2]').gsub(/this\./, 'self.'))
    
    openNormalLive(1)
    NodeAssert.equal(navigated, 1, 'Normal must navigate even from the same LIVE URL')
    
    # Test media fallback
    released = 0
    removed = 0
    created = 0
    
    video = {
      pause: -> { },
      removeAttribute: -> { },
      load: -> { }
    }
    
    player = {
      mediaFallbackRunning: false,
      mediaFallbackPageUrl: 'live',
      location: { href: 'live' },
      attemptedMediaFallbackUrls: JSSet.new,
      activeMediaFallbackItem: nil,
      releaseNativeAudio: nil,
      mediaFallbackCandidates: ->(x) { x },
      mediaFallbackKey: ->(x) { x[:url] },
      ensureMediaFallbackVideo: ->(*) { created += 1; video },
      suppressNativeAudio: ->(*) { -> { released += 1 } },
      setMediaFallbackStatus: ->(*) { },
      destroyMediaFallbackPlayer: ->(*) { },
      tryMediaUrl: ->(*) { { ok: false, reason: 'test failure' } },
      getPlayerState: ->(*) { {} },
      document: { getElementById: ->(*) { { remove: -> { removed += 1 } } } }
    }
    
    # Extract and run playMediaFallback function
    start_fallback = source_content.index('  async function playMediaFallback(')
    end_fallback = source_content.index('  async function configureLimiter(')
    fallback_code = source_content[start_fallback...end_fallback]
    
    # Evaluate playMediaFallback in player context
    eval(fallback_code.gsub(/function\s+(\w+)/, 'def \1').gsub(/(\w+)\.(\w+)/, '\1[:\2]').gsub(/this\./, 'self.'))
    
    # Call playMediaFallback with empty array
    playMediaFallback([])
    NodeAssert.equal(created, 0, 'No sources must not cover the native player')
    
    # Call playMediaFallback with test data
    result = playMediaFallback([{ url: 'test', quality: 'test' }])
    NodeAssert.equal(result[:activated], false)
    NodeAssert.equal(released, 1, 'Failed startup restores native audio')
    NodeAssert.equal(removed, 1, 'Failed startup removes replacement')
    NodeAssert.equal(player[:mediaFallbackRunning], false)
    
    puts 'PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay'
  rescue => e
    puts "Error in exercise_switch: #{e.message}"
    puts e.backtrace
    exit 1
  end
  
  exercise_switch()
rescue => e
  puts "Error: #{e.message}"
  puts e.backtrace
  exit 1
end
