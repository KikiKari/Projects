#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "eafcae2743b0411a6509ca5682d35f041e239beec40fd6a6049b8e1dda2083bd", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "lua"}
-- test_vlc_switch.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require("lfs")
local path = require("path")

-- Mocking node modules and DOM APIs
local listeners = {}
local native = { muted = false, paused = false, pause = function(self) self.paused = true end, play = function(self) return { resolved = true } end }
local fallback = { muted = false, paused = false }
local media = { native, fallback }
local unrelatedVideo = { muted = native.muted, paused = native.paused }
local speechAudio = { muted = native.muted, paused = native.paused }
local surface = { 
  querySelectorAll = function(selector) 
    assert(selector == "video") 
    return media 
  end 
}

fallback.closest = function()
  return { parentElement = surface }
end

local gain = { value = 0.7 }
local changed

-- Simulating VM context
local context = {
  audioPipeline = { video = native, outputGain = { gain = gain } },
  document = {
    querySelectorAll = function()
      error("Must not globally suppress page media")
    end,
    documentElement = {},
    addEventListener = function(name, fn)
      listeners[name] = fn
    end,
    removeEventListener = function(name)
      listeners[name] = nil
    end
  },
  MutationObserver = function(fn)
    changed = fn
    return {
      observe = function() end,
      disconnect = function() end
    }
  end
}

-- Load content.js
local contentJsPath = path.join(path.dirname(debug.getinfo(1).source:sub(2)), "../browser-extension/content.js")
local file = io.open(contentJsPath, "r")
local source = file:read("*all")
file:close()

-- Extract relevant parts of the source code
local startIdx = string.find(source, "function suppressNativeAudio%(")
local endIdx = string.find(source, "async function playMediaFallback%(")
local sourceSlice = string.sub(source, startIdx, endIdx - 1)

-- Execute the extracted code in the context
load(sourceSlice)()

-- Run suppressNativeAudio
local release = context.suppressNativeAudio(fallback)
assert(native.muted == true)
assert(native.paused == true)
assert(gain.value == 0)
assert(fallback.muted == false)
assert(fallback.paused == false)

native.paused = false
listeners.play()
assert(native.paused == true)

local replacement = { muted = false, paused = false }
table.insert(media, replacement)
changed()
assert(replacement.muted == true)
assert(replacement.paused == true)

release()
assert(native.muted == false)
assert(native.paused == false)
assert(gain.value == 0.7)
assert(#listeners == 0)
assert(unrelatedVideo.paused == false)
assert(speechAudio.paused == false)

context.audioPipeline.video = unrelatedVideo
local releaseUnrelated = context.suppressNativeAudio(fallback)
assert(gain.value == 0.7, "Unrelated audio pipeline must remain unchanged")
releaseUnrelated()

-- Load background.js
local backgroundJsPath = path.join(path.dirname(debug.getinfo(1).source:sub(2)), "../browser-extension/background.js")
file = io.open(backgroundJsPath, "r")
local background = file:read("*all")
file:close()

local normalStartIdx = string.find(background, "async function openNormalLive%(")
local normalEndIdx = string.find(background, "chrome.sidePanel.setPanelBehavior")
local normal = string.sub(background, normalStartIdx, normalEndIdx - 1)

assert(string.find(normal, "await chrome.tabs.update%(tabId, { url: normalLiveUrl%(handle%) })"))
assert(not string.find(normal, "if %(reloading%)"))

assert(string.find(source, "if %(holder%?%.isConnected%) return holder.querySelector%(%\"video\"%)"))

print("PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused")

-- Exercise switch function
local function exerciseSwitch()
  local panelJsPath = path.join(path.dirname(debug.getinfo(1).source:sub(2)), "../browser-extension/sidepanel.js")
  file = io.open(panelJsPath, "r")
  local panel = file:read("*all")
  file:close()

  local clickStart = string.find(panel, "elements%[\"player%-vlc%-frame\"]%.addEventListener%(")
  local clickEnd = string.find(panel, "elements%[\"player%-volume\"]%.addEventListener", clickStart)
  local clickSlice = string.sub(panel, clickStart, clickEnd - 1)

  local click
  local starts = 0
  local button = {
    addEventListener = function(event, fn)
      click = fn
    end
  }

  local panelContext = {
    elements = { ["player-vlc-frame"] = button },
    installVlcIfNeeded = function()
      error("Internal replacement must not wait for desktop installation")
    end,
    runPlayer = function(action, target)
      assert(action == "play-vlc-source")
      assert(target == button)
      starts = starts + 1
    end
  }

  load(clickSlice)()
  click()
  assert(starts == 1, "VLC click dispatches internal player immediately")

  local largeNative = { 
    closest = function() return nil end, 
    getBoundingClientRect = function() return { width = 1000, height = 1000 } end 
  }
  local smallReplacement = { 
    closest = function() return {} end, 
    getBoundingClientRect = function() return { width = 100, height = 100 } end 
  }

  local selection = {
    activeMediaFallbackItem = {},
    mediaFallbackRunning = false,
    document = {
      querySelector = function() return smallReplacement end,
      querySelectorAll = function() return { largeNative, smallReplacement } end
    }
  }

  local selectionStartIdx = string.find(source, "function primaryVideo%(")
  local selectionEndIdx = string.find(source, "function playerToggleControl%(")
  local selectionSlice = string.sub(source, selectionStartIdx, selectionEndIdx - 1)

  load(selectionSlice)()
  assert(selection.primaryVideo() == smallReplacement, "Active replacement wins regardless of video size")

  selection.activeMediaFallbackItem = nil
  selection.mediaFallbackRunning = true
  assert(selection.primaryVideo() == smallReplacement, "Starting replacement owns player controls")

  selection.mediaFallbackRunning = false
  assert(selection.primaryVideo() == largeNative, "Inactive replacement excluded from native selection")

  local navigated = 0
  local ctx = {
    chrome = {
      tabs = {
        get = function() return { url = "https://www.tiktok.com/@test/live" } end,
        update = function() navigated = navigated + 1 end
      }
    },
    getState = function() return {} end,
    pageHandle = function() return "test" end,
    cancelEmbedSession = function() end,
    cancelRecoveryForModeChange = function() end,
    closeEmbedChatSource = function() end,
    armLiveTab = function() end,
    normalLiveUrl = function() return "https://www.tiktok.com/@test/live" end
  }

  load(normal)()
  ctx.openNormalLive(1)
  assert(navigated == 1, "Normal must navigate even from the same LIVE URL")

  local released = 0
  local removed = 0
  local created = 0
  local video = {
    pause = function() end,
    removeAttribute = function() end,
    load = function() end
  }

  local player = {
    mediaFallbackRunning = false,
    mediaFallbackPageUrl = "live",
    location = { href = "live" },
    attemptedMediaFallbackUrls = {},
    activeMediaFallbackItem = nil,
    releaseNativeAudio = nil,
    mediaFallbackCandidates = function(x) return x end,
    mediaFallbackKey = function(x) return x.url end,
    ensureMediaFallbackVideo = function() created = created + 1 return video end,
    suppressNativeAudio = function() return function() released = released + 1 end end,
    setMediaFallbackStatus = function() end,
    destroyMediaFallbackPlayer = function() end,
    tryMediaUrl = function() return { ok = false, reason = "test failure" } end,
    getPlayerState = function() return {} end,
    document = { getElementById = function() return { remove = function() removed = removed + 1 end } end }
  }

  local playerStartIdx = string.find(source, "async function playMediaFallback%(")
  local playerEndIdx = string.find(source, "async function configureLimiter%(")
  local playerSlice = string.sub(source, playerStartIdx, playerEndIdx - 1)

  load(playerSlice)()
  player.playMediaFallback({})
  assert(created == 0, "No sources must not cover the native player")

  local result = player.playMediaFallback({ { url = "test", quality = "test" } })
  assert(result.activated == false)
  assert(released == 1, "Failed startup restores native audio")
  assert(removed == 1, "Failed startup removes replacement")
  assert(player.mediaFallbackRunning == false)

  print("PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay")
end

-- Run exerciseSwitch with error handling
local status, err = pcall(exerciseSwitch)
if not status then
  print(err)
  os.exit(1)
end
