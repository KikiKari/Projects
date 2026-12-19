-- abstraction-provenance: {"artifact_sha256": "c354de5c995e533b4d5e376a436dd47d4489cc3ab3079116e3857299c03e7a1e", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "lua"}
-- test_vlc_switch.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
-- Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

local fs = require('fs')
local assert = require('assert')
local path = require('path')

local source = fs.readFileSync(path.join(__dirname, '../browser-extension/content.js'))
local listeners = {}
local native = { muted = false, paused = false, pause = function(self) self.paused = true end, play = function(self) self.paused = false return {} end }
local fallback = { muted = false, paused = false }
local media = { native, fallback }
local unrelatedVideo = {}
for k, v in pairs(native) do unrelatedVideo[k] = v end
local speechAudio = {}
for k, v in pairs(native) do speechAudio[k] = v end
local surface = { querySelectorAll = function(selector)
    assert.equal(selector, 'video')
    return media
end }
fallback.closest = function() return { parentElement = surface } end
local gain = { value = 0.7 }
local changed

local context = {
    audioPipeline = { video = native, outputGain = { gain = gain } },
    document = {
        querySelectorAll = function() error('Must not globally suppress page media') end,
        documentElement = {},
        addEventListener = function(name, fn) listeners[name] = fn end,
        removeEventListener = function(name) listeners[name] = nil end
    },
    MutationObserver = {
        new = function(self, fn) changed = fn end,
        observe = function() end,
        disconnect = function() end
    }
}

-- Extract suppressNativeAudio function
local startIdx = string.find(source, '  function suppressNativeAudio(')
local endIdx = string.find(source, '  async function playMediaFallback(')
local funcSource = string.sub(source, startIdx, endIdx - 1)

-- Simulate vm.runInContext by creating a function from the source
local func, err = load(funcSource, 'func', 't', context)
if not func then error('Failed to load function: ' .. err) end
func()

local release = context.suppressNativeAudio(fallback)
assert.equal(native.muted, true)
assert.equal(native.paused, true)
assert.equal(gain.value, 0)
assert.equal(fallback.muted, false)
assert.equal(fallback.paused, false)

native.paused = false
if listeners['play'] then listeners['play']() end
assert.equal(native.paused, true)

local replacement = {}
for k, v in pairs(native) do replacement[k] = v end
replacement.muted = false
replacement.paused = false
table.insert(media, replacement)
changed()
assert.equal(replacement.muted, true)
assert.equal(replacement.paused, true)

release()
assert.equal(native.muted, false)
assert.equal(native.paused, false)
assert.equal(gain.value, 0.7)
assert.equal(#listeners, 0)
assert.equal(unrelatedVideo.paused, false)
assert.equal(speechAudio.paused, false)

context.audioPipeline.video = unrelatedVideo
local releaseUnrelated = context.suppressNativeAudio(fallback)
assert.equal(gain.value, 0.7, 'Unrelated audio pipeline must remain unchanged')
releaseUnrelated()

local background = fs.readFileSync(path.join(__dirname, '../browser-extension/background.js'))
local normalStart = string.find(background, 'async function openNormalLive(')
local normalEnd = string.find(background, 'chrome.sidePanel.setPanelBehavior')
local normal = string.sub(background, normalStart, normalEnd - 1)

assert.match(normal, '/await chrome%.tabs%.update%(%tabId, %{ url: normalLiveUrl%(%handle%) %}%/')
assert.doesNotMatch(normal, '/if %(%reloading%)%)/')
assert.match(source, '/if %(%holder%??%.isConnected%) return holder%.querySelector%("video"%)/')

print('PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused')

local function exerciseSwitch()
    local panel = fs.readFileSync(path.join(__dirname, '../browser-extension/sidepanel.js'))
    local clickStart = string.find(panel, '  elements["player-vlc-frame"].addEventListener("click"')
    local clickEnd = string.find(panel, '  elements["player-volume"].addEventListener', clickStart)
    local click
    local starts = 0
    local button = { addEventListener = function(event, fn) click = fn end }
    local panelContext = {
        elements = { ['player-vlc-frame'] = button },
        installVlcIfNeeded = function() error('Internal replacement must not wait for desktop installation') end,
        runPlayer = function(action, target)
            assert.equal(action, 'play-vlc-source')
            assert.equal(target, button)
            starts = starts + 1
        end
    }

    local panelFunc, err = load(string.sub(panel, clickStart, clickEnd - 1), 'panelFunc', 't', panelContext)
    if not panelFunc then error('Failed to load panel function: ' .. err) end
    panelFunc()

    click()
    assert.equal(starts, 1, 'VLC click dispatches internal player immediately')

    local largeNative = { closest = function() return nil end, getBoundingClientRect = function() return { width = 1000, height = 1000 } end }
    local smallReplacement = { closest = function() return {} end, getBoundingClientRect = function() return { width = 100, height = 100 } end }
    local selection = {
        activeMediaFallbackItem = {},
        mediaFallbackRunning = false,
        document = {
            querySelector = function() return smallReplacement end,
            querySelectorAll = function() return { largeNative, smallReplacement } end
        }
    }

    local primaryStart = string.find(source, '  function primaryVideo()')
    local primaryEnd = string.find(source, '  function playerToggleControl()')
    local primaryFunc, err = load(string.sub(source, primaryStart, primaryEnd - 1), 'primaryFunc', 't', selection)
    if not primaryFunc then error('Failed to load primaryVideo function: ' .. err) end
    primaryFunc()

    assert.equal(selection.primaryVideo(), smallReplacement, 'Active replacement wins regardless of video size')

    selection.activeMediaFallbackItem = nil
    selection.mediaFallbackRunning = true
    assert.equal(selection.primaryVideo(), smallReplacement, 'Starting replacement owns player controls')

    selection.mediaFallbackRunning = false
    assert.equal(selection.primaryVideo(), largeNative, 'Inactive replacement excluded from native selection')

    local navigated = 0
    local ctx = {
        chrome = {
            tabs = {
                get = function() return { url = 'https://www.tiktok.com/@test/live' } end,
                update = function() navigated = navigated + 1 end
            }
        },
        getState = function() return {} end,
        pageHandle = function() return 'test' end,
        cancelEmbedSession = function() end,
        cancelRecoveryForModeChange = function() end,
        closeEmbedChatSource = function() end,
        armLiveTab = function() end,
        normalLiveUrl = function() return 'https://www.tiktok.com/@test/live' end
    }

    local normalFunc, err = load(normal, 'normalFunc', 't', ctx)
    if not normalFunc then error('Failed to load normal function: ' .. err) end
    normalFunc()

    -- Simulate async call
    ctx.openNormalLive(1)
    assert.equal(navigated, 1, 'Normal must navigate even from the same LIVE URL')

    local released = 0
    local removed = 0
    local created = 0
    local video = { pause = function() end, removeAttribute = function() end, load = function() end }
    local player = {
        mediaFallbackRunning = false,
        mediaFallbackPageUrl = 'live',
        location = { href = 'live' },
        attemptedMediaFallbackUrls = {},
        activeMediaFallbackItem = nil,
        releaseNativeAudio = nil,
        mediaFallbackCandidates = function(x) return x end,
        mediaFallbackKey = function(x) return x.url end,
        ensureMediaFallbackVideo = function() created = created + 1 return video end,
        suppressNativeAudio = function() return function() released = released + 1 end end,
        setMediaFallbackStatus = function() end,
        destroyMediaFallbackPlayer = function() end,
        tryMediaUrl = function() return { ok = false, reason = 'test failure' } end,
        getPlayerState = function() return {} end,
        document = { getElementById = function() return { remove = function() removed = removed + 1 end } end }
    }

    local playStart = string.find(source, '  async function playMediaFallback(')
    local playEnd = string.find(source, '  async function configureLimiter(')
    local playFunc, err = load(string.sub(source, playStart, playEnd - 1), 'playFunc', 't', player)
    if not playFunc then error('Failed to load playMediaFallback function: ' .. err) end
    playFunc()

    -- Simulate async calls
    player.playMediaFallback({})
    assert.equal(created, 0, 'No sources must not cover the native player')

    local result = player.playMediaFallback({ { url = 'test', quality = 'test' } })
    assert.equal(result.activated, false)
    assert.equal(released, 1, 'Failed startup restores native audio')
    assert.equal(removed, 1, 'Failed startup removes replacement')
    assert.equal(player.mediaFallbackRunning, false)

    print('PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay')
end

exerciseSwitch()
