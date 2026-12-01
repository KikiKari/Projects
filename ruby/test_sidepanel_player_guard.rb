#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "87c3984c1d840b7f0d05f91eae58dabfbef845576e482df77de82c75095f95cb", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "ruby"}
# test_sidepanel_player_guard.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'fileutils'
require 'pathname'
require 'minitest/autorun'

class TestSidepanelPlayerGuard < Minitest::Unit::TestCase
  def test_refresh_player_behavior
    # Read the source file
    source_path = File.join(File.dirname(__FILE__), '../browser-extension/sidepanel.js')
    source = File.read(source_path, encoding: 'UTF-8')
    
    # Extract the relevant function code
    start_idx = source.index('  async function refreshPlayer()')
    end_idx = source.index('  function setButtonBusy', start_idx)
    
    raise "Could not find refreshPlayer function" if start_idx < 0
    raise "Could not find setButtonBusy function" if end_idx <= start_idx
    
    # Track state
    calls = 0
    rendered = []
    reply_proc = nil
    
    # Create a binding with our mock functions
    context_binding = binding
    
    # Define our mock functions in the binding
    context_binding.eval(<<-'RUBY')
      activeTabId = 1
      activeIsTikTok = true
      playerContextGeneration = 0
      
      def send()
        calls += 1
        promise = lambda { |resolve, _| 
          reply_proc = resolve
        }
        # Simulate Promise by returning a proc that can be called
        promise
      end
      
      def renderPlayer(state)
        rendered.push(state)
      end
    RUBY
    
    # Extract and modify the function code to work in Ruby context
    function_code = source[start_idx...end_idx]
    
    # Replace JavaScript async/await with Ruby equivalent logic
    # Remove async keyword and adjust function definition
    function_code = function_code.gsub('async function refreshPlayer()', 'def refreshPlayer')
                                  .gsub('await ', '')
                                  .gsub('new Promise(resolve => { reply = resolve; })', 'promise_result')
    
    # Evaluate the function in our context
    context_binding.eval(function_code)
    
    # Test 1: Old tab response must be ignored
    pending = context_binding.eval('refreshPlayer()')
    context_binding.eval('activeTabId = 2')
    
    # Simulate reply resolution
    reply_proc.call({response: {playerState: {playing: true}}})
    
    # Wait for completion (in real code this would be async)
    # In Ruby test we just proceed directly
    
    assert_equal(0, rendered.length, 'Old tab response must be ignored')
    
    # Test 2: Non-TikTok tabs must not be polled
    context_binding.eval('activeIsTikTok = false')
    context_binding.eval('refreshPlayer()')
    assert_equal(1, calls, 'Non-TikTok tabs must not be polled')
    
    # Test 3: Current tab response must render
    context_binding.eval('activeIsTikTok = true')
    pending = context_binding.eval('refreshPlayer()')
    reply_proc.call({response: {playerState: {playing: true}}})
    assert_equal(1, rendered.length, 'Current tab response must render')
    
    # Test 4: Returning to the same tab must not revive an old response
    pending = context_binding.eval('refreshPlayer()')
    context_binding.eval('activeTabId = 3')
    context_binding.eval('playerContextGeneration += 1')
    context_binding.eval('activeTabId = 2')
    context_binding.eval('playerContextGeneration += 1')
    reply_proc.call({response: {playerState: {playing: false}}})
    assert_equal(1, rendered.length, 'Returning to the same tab must not revive an old response')
    
    # Test 5: Context invalidation must precede asynchronous tab lookup
    assert_match(/async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;/, source,
                 'Context invalidation must precede asynchronous tab lookup')
                 
    puts 'PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered'
  end
end

# Run the tests
Minitest.autorun if __FILE__ == $0
