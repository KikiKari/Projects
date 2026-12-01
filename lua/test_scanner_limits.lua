#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "7b139a6213bbc8a5d0eef581c42b2b6c9b106fff32d98154780cbe224856cc81", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "lua"}
-- test_scanner_limits.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_scanner_limits.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_scanner_limits.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require("fs")
local path_module = require("path")
local vm = require("vm")

-- Helper function to mimic structuredClone (basic deep copy)
local function structuredClone(tbl)
    if type(tbl) ~= "table" then return tbl end
    local res = {}
    for k, v in pairs(tbl) do
        res[k] = structuredClone(v)
    end
    return res
end

-- Mimic node's assert.strict behavior
local function assert_ok(condition, message)
    if not condition then
        error(message or "Assertion failed")
    end
end

local function assert_equal(a, b, message)
    if a ~= b then
        error(message or ("Assertion failed: " .. tostring(a) .. " ~= " .. tostring(b)))
    end
end

-- Root directory
local root = path_module.resolve(debug.getinfo(1).source:match("@?(.*/)") or ".", "..")

-- Sources to test
local sources = {
    {"browser-extension/content.js", "  function explicitCardSummary", true},
    {"mobile-shared/webview-bridge.js", "  function primaryVideo", false}
}

-- Mock classes and functions needed for the VM context
local mock_globals = {
    Date = os.date,
    MouseEvent = function() end,
    setTimeout = function(fn)
        fn()
        return 1
    end,
    scrollTo = function() end,
    scrollBy = function() end,
    window = {
        scrollX = 0,
        scrollY = 0,
        innerHeight = 800,
        scrollTo = function() end,
        scrollBy = function() end
    }
}

-- Run tests
for _, src_entry in ipairs(sources) do
    local file, end_marker, browser = src_entry[1], src_entry[2], src_entry[3]
    local full_path = path_module.join(root, file)
    local source = fs.readFileSync(full_path, "utf8")

    -- Extract relevant portion of code
    local start_idx = string.find(source, "  async function scanRecommendations%(run%)")
    local end_idx = string.find(source, end_marker, start_idx)
    local code = string.sub(source, start_idx, end_idx - 1)

    assert_ok(#code > 100, "Code extraction failed")

    -- Test different limits
    for _, n in ipairs({1, 50, 51, 299, 300, 301}) do
        local updates = {}
        local cards = {}
        for i = 1, 301 do
            table.insert(cards, {
                handle = "creator" .. (i - 1),
                card = {
                    scrollIntoView = function() end,
                    dispatchEvent = function() end
                }
            })
        end

        local run = {
            limit = math.min(n, 300),
            sourceUrl = "https://www.tiktok.com/@creator/live",
            runId = "test",
            cancelled = false
        }

        -- Build context environment
        local context_env = {
            root = {},
            scrollX = 0,
            scrollY = 0,
            innerHeight = 800,
            location = { href = run.sourceUrl },
            Date = mock_globals.Date,
            MouseEvent = mock_globals.MouseEvent,
            setTimeout = mock_globals.setTimeout,
            window = mock_globals.window,
            scrollTo = mock_globals.scrollTo,
            scrollBy = mock_globals.scrollBy,
            activeRecommendationScan = run,
            RECOMMENDATION_SCAN_MAX_ROUNDS = 12,
            RECOMMENDATION_SCAN_MAX_MS = 45000,
            core = require(path_module.join(root, "browser-extension/content-core.js")),
            recommendationCards = function()
                return cards
            end,
            recommendationItem = function(e, p)
                return {
                    handle = e.handle,
                    position = p,
                    title = string.rep("x", 300)
                }
            end,
            text = tostring,
            emit = function(type, p)
                table.insert(updates, structuredClone(p))
            end,
            emitRecommendationProgress = function(r, status, items)
                table.insert(updates, structuredClone({
                    status = status,
                    items = items
                }))
            end
        }

        -- Execute code in sandboxed context
        local func, err = load(code, nil, "t", context_env)
        if not func then
            error("Failed to load code: " .. err)
        end

        -- Call scanRecommendations with the run object
        local scan_func = context_env.scanRecommendations
        if scan_func then
            scan_func(run)
        else
            error("scanRecommendations function not found in context")
        end

        -- Assertions
        local last_update = updates[#updates]
        assert_equal(last_update.status, "complete")
        assert_equal(#last_update.items, math.min(n, 300))
        assert_equal(last_update.items[#last_update.items].position, math.min(n, 300))
    end

    print("PASS synthetic production scan loop: " .. file .. "; 1,50,51,299,300,301")
end
