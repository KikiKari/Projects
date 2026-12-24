#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "49f66f319e9361b3488bd9c3aba69ec1ce6a6987a85ecd1c72ad3d0e3958ebbb", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "lua"}
-- tiktok-check-profile.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local json = require("cjson")
local socket = require("socket")

local common = require("tiktok_common")
local classifyDirectLiveState = common.classifyDirectLiveState
local enforceLoadLimit = common.enforceLoadLimit
local isSuccessfulStreamResponse = common.isSuccessfulStreamResponse
local liveHrefSelectors = common.liveHrefSelectors
local normalizeUsername = common.normalizeUsername

local function timestamp()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function jsonEncode(value)
    return json.encode(value)
end

local function shellQuote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function sleep(seconds)
    socket.sleep(seconds)
end

local function humanDelay(minimum, maximum)
    return math.random(minimum, maximum) / 1000
end

local function readExact(sock, length)
    local chunks = {}
    local remaining = length

    while remaining > 0 do
        local data, err, partial = sock:receive(remaining)
        local chunk = data or partial
        if chunk and #chunk > 0 then
            chunks[#chunks + 1] = chunk
            remaining = remaining - #chunk
        end
        if err and err ~= "timeout" then
            return nil, err
        end
        if err == "timeout" and (not chunk or #chunk == 0) then
            return nil, "timeout"
        end
    end

    return table.concat(chunks)
end

local function websocketFrame(opcode, payload)
    payload = payload or ""
    local length = #payload
    local header = string.char(0x80 + opcode)

    if length < 126 then
        header = header .. string.char(0x80 + length)
    elseif length < 65536 then
        header = header .. string.char(0x80 + 126) .. string.pack(">I2", length)
    else
        header = header .. string.char(0x80 + 127) .. string.pack(">I8", length)
    end

    local mask = string.char(
        math.random(0, 255),
        math.random(0, 255),
        math.random(0, 255),
        math.random(0, 255)
    )
    local masked = {}
    for i = 1, length do
        masked[i] = string.char(payload:byte(i) ~ mask:byte(((i - 1) % 4) + 1))
    end

    return header .. mask .. table.concat(masked)
end

local function websocketReadFrame(sock)
    local first, err = readExact(sock, 2)
    if not first then
        return nil, err
    end

    local a, b = first:byte(1, 2)
    local opcode = a & 0x0f
    local length = b & 0x7f

    if length == 126 then
        local data
        data, err = readExact(sock, 2)
        if not data then return nil, err end
        length = string.unpack(">I2", data)
    elseif length == 127 then
        local data
        data, err = readExact(sock, 8)
        if not data then return nil, err end
        length = string.unpack(">I8", data)
    end

    local mask
    if (b & 0x80) ~= 0 then
        mask, err = readExact(sock, 4)
        if not mask then return nil, err end
    end

    local payload
    payload, err = readExact(sock, length)
    if not payload then return nil, err end

    if mask then
        local unmasked = {}
        for i = 1, #payload do
            unmasked[i] = string.char(payload:byte(i) ~ mask:byte(((i - 1) % 4) + 1))
        end
        payload = table.concat(unmasked)
    end

    return opcode, payload
end

local Browser = {}
Browser.__index = Browser

function Browser.new(websocketUrl)
    local host, port, path = websocketUrl:match("^ws://([^:/]+):(%d+)(/.*)$")
    assert(host and port and path, "Invalid DevTools WebSocket URL")

    local sock = assert(socket.tcp())
    sock:settimeout(5)
    assert(sock:connect(host, tonumber(port)))

    local key = "dGlrdG9rLWx1YS1jbGllbnQxMjM0NQ=="
    assert(sock:send(
        "GET " .. path .. " HTTP/1.1\r\n" ..
        "Host: " .. host .. ":" .. port .. "\r\n" ..
        "Upgrade: websocket\r\n" ..
        "Connection: Upgrade\r\n" ..
        "Sec-WebSocket-Key: " .. key .. "\r\n" ..
        "Sec-WebSocket-Version: 13\r\n\r\n"
    ))

    local response = {}
    while true do
        local line = sock:receive("*l")
        assert(line, "DevTools WebSocket handshake failed")
        if line == "" then break end
        response[#response + 1] = line
    end
    assert(response[1] and response[1]:find("101", 1, true), "DevTools WebSocket upgrade rejected")

    sock:settimeout(1)
    return setmetatable({
        socket = sock,
        nextId = 0,
        successfulStreamResponse = false,
        responseHandlerActive = false
    }, Browser)
end

function Browser:close()
    if self.socket then
        pcall(function() self.socket:close() end)
        self.socket = nil
    end
end

function Browser:send(method, params)
    self.nextId = self.nextId + 1
    local id = self.nextId
    local message = jsonEncode({
        id = id,
        method = method,
        params = params or {}
    })
    assert(self.socket:send(websocketFrame(1, message)))
    return id
end

function Browser:receiveUntil(id, timeout)
    local deadline = socket.gettime() + timeout

    while socket.gettime() < deadline do
        local opcode, payload = websocketReadFrame(self.socket)

        if not opcode then
            if payload == "timeout" then
                -- Keep waiting for the command response.
            else
                error(payload or "DevTools connection closed")
            end
        elseif opcode == 9 then
            self.socket:send(websocketFrame(10, payload))
        elseif opcode == 1 then
            local message = json.decode(payload)
            if message.method == "Network.responseReceived" and self.responseHandlerActive then
                local response = message.params.response
                if isSuccessfulStreamResponse(response.status, response.url) then
                    self.successfulStreamResponse = true
                end
            end
            if message.id == id then
                if message.error then
                    error(message.error.message or "DevTools command failed")
                end
                return message.result
            end
        elseif opcode == 8 then
            error("DevTools WebSocket closed")
        end
    end

    error("DevTools command timed out")
end

function Browser:call(method, params, timeout)
    local id = self:send(method, params)
    return self:receiveUntil(id, timeout or 30)
end

function Browser:evaluate(expression, timeout)
    local result = self:call("Runtime.evaluate", {
        expression = expression,
        returnByValue = true,
        awaitPromise = true
    }, timeout)
    if result.exceptionDetails then
        error(result.exceptionDetails.text or "JavaScript evaluation failed")
    end
    return result.result and result.result.value
end

local function httpGet(port, path)
    local sock = assert(socket.tcp())
    sock:settimeout(2)
    assert(sock:connect("127.0.0.1", port))
    assert(sock:send(
        "GET " .. path .. " HTTP/1.1\r\n" ..
        "Host: 127.0.0.1:" .. port .. "\r\n" ..
        "Connection: close\r\n\r\n"
    ))
    local response = sock:receive("*a")
    sock:close()

    if not response then
        error("Could not read Chromium DevTools response")
    end

    local body = response:match("\r\n\r\n(.*)")
    if not body then error("Invalid Chromium DevTools HTTP response") end
    return json.decode(body)
end

local function findExecutable()
    if os.getenv("CHROMIUM_EXECUTABLE") then
        return os.getenv("CHROMIUM_EXECUTABLE")
    end

    local candidates = {
        "/usr/bin/chromium",
        "/usr/bin/chromium-browser",
        "/usr/bin/google-chrome",
        "/usr/bin/google-chrome-stable",
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    }

    for _, executable in ipairs(candidates) do
        local ok = os.execute("test -x " .. shellQuote(executable) .. " >/dev/null 2>&1")
        if ok == true or ok == 0 then
            return executable
        end
    end

    return nil
end

local function startChromium(executable)
    local port = math.random(20000, 45000)
    local profile = "/tmp/tiktok-lua-chromium-" .. tostring(os.time()) .. "-" .. tostring(math.random(1000, 9999))
    local log = profile .. ".log"
    local command = "nohup " .. shellQuote(executable) ..
        " --headless --no-sandbox --disable-gpu --disable-dev-shm-usage" ..
        " --remote-debugging-address=127.0.0.1" ..
        " --remote-debugging-port=" .. port ..
        " --user-data-dir=" .. shellQuote(profile) ..
        " about:blank >" .. shellQuote(log) .. " 2>&1 & echo $!"

    local handle = assert(io.popen(command))
    local pid = tonumber(handle:read("*l"))
    handle:close()
    assert(pid, "Could not launch Chromium")

    local deadline = socket.gettime() + 15
    while socket.gettime() < deadline do
        local ok, tabs = pcall(httpGet, port, "/json/list")
        if ok and type(tabs) == "table" then
            for _, tab in ipairs(tabs) do
                if tab.type == "page" and tab.webSocketDebuggerUrl then
                    return pid, port, tab.webSocketDebuggerUrl, profile, log
                end
            end
        end
        sleep(0.2)
    end

    os.execute("kill " .. tostring(pid) .. " >/dev/null 2>&1")
    error("Chromium DevTools did not start")
end

local function makeJsString(value)
    return jsonEncode(value)
end

local function navigate(browser, url)
    browser:call("Page.navigate", { url = url }, 30)
    local deadline = socket.gettime() + 30
    while socket.gettime() < deadline do
        local ready = browser:evaluate("document.readyState")
        if ready == "interactive" or ready == "complete" then
            return
        end
        sleep(0.1)
    end
    error("Navigation timed out")
end

local function closeDSGVOBanner(browser)
    local selectors = {
        'button:has-text("Verstanden")',
        '[data-e2e="cookie-banner-accept"]',
        'button:has-text("Accept")',
        'button:has-text("Akzeptieren")',
        'button:has-text("Alle akzeptieren")',
        'button:has-text("Allow all")',
        'button:has-text("Accept all")',
        'button.TUXButton:has-text("Accept")',
        '[data-testid="cookie-policy-banner-accept"]'
    }

    local selectorGroups = {
        'button[data-e2e="cookie-banner-accept"]',
        '[data-e2e="cookie-banner-accept"]',
        '[data-testid="cookie-policy-banner-accept"]',
        'button.TUXButton'
    }

    for _, selector in ipairs(selectors) do
        local actualSelector = selector
        if selector:find(":has-text", 1, true) then
            local text = selector:match(':has%-text%("([^"]+)"%)')
            actualSelector = selector:match("^(.-):has%-text") or "button"
            actualSelector = actualSelector .. '[data-lua-text="' .. text .. '"]'
        end

        local clicked = false
        if not selector:find(":has-text", 1, true) then
            local expression = "(function(){var e=document.querySelector(" ..
                makeJsString(actualSelector) ..
                ");if(e){e.click();return true}return false})()"
            clicked = browser:evaluate(expression) == true
        else
            local text = selector:match(':has%-text%("([^"]+)"%)')
            local tag = selector:match("^(.-):has%-text") or "button"
            local expression = "(function(){var es=document.querySelectorAll(" ..
                makeJsString(tag) ..
                ");for(var i=0;i<es.length;i++){if((es[i].innerText||'').includes(" ..
                makeJsString(text) ..
                ")){es[i].click();return true}}return false})()"
            clicked = browser:evaluate(expression) == true
        end

        if clicked then
            sleep(humanDelay(1000, 2000))
            return true
        end
    end

    for _, selector in ipairs(selectorGroups) do
        local clicked = browser:evaluate(
            "(function(){var e=document.querySelector(" .. makeJsString(selector) ..
            ");if(e){e.click();return true}return false})()"
        )
        if clicked then
            sleep(humanDelay(1000, 2000))
            return true
        end
    end

    return false
end

local function waitForPageReady(browser)
    sleep(humanDelay(2000, 3000))

    local pageReady = false
    local deadline = socket.gettime() + 25
    while socket.gettime() < deadline do
        local found = browser:evaluate(
            "(function(){return Array.from(document.querySelectorAll('body *')).some(function(e){" ..
            "return (e.children.length===0)&&(e.innerText||'').trim()==='Erneute Veröffentlichungen'})})()"
        )
        if found then
            pageReady = true
            break
        end
        sleep(0.2)
    end

    if not pageReady then
        deadline = socket.gettime() + 5
        while socket.gettime() < deadline do
            local found = browser:evaluate(
                "(function(){return Array.from(document.querySelectorAll('body *')).some(function(e){" ..
                "return (e.children.length===0)&&(e.innerText||'').trim()==='Reposts'})})()"
            )
            if found then
                pageReady = true
                break
            end
            sleep(0.2)
        end
    end

    if not pageReady then
        sleep(10)
    end

    sleep(humanDelay(2000, 3000))
    return pageReady
end

local function detectLiveStatus(browser, username)
    local indicators = {
        liveIcon = false,
        liveBadge = false,
        liveBorder = false,
        liveLink = false,
        liveIndicator = false
    }

    local selectors = liveHrefSelectors(username)
    local selectorJson = jsonEncode(selectors)
    local result = browser:evaluate([[
(function(selectors){
    var visible=function(e){
        if(!e)return false;
        var s=getComputedStyle(e),r=e.getBoundingClientRect();
        return s.display!=='none'&&s.visibility!=='hidden'&&Number(s.opacity)!==0&&r.width>0&&r.height>0;
    };
    var links=[];
    selectors.forEach(function(s){try{document.querySelectorAll(s).forEach(function(e){if(links.indexOf(e)<0)links.push(e)})}catch(_){}});
    var link=links[0]||null;
    if(link){
        var icon=link.querySelector('[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]');
        if(visible(icon))return {isLive:true,detectionMethod:'live-icon',key:'liveIcon'};
        var badge=Array.from(link.querySelectorAll('*')).find(function(e){return (e.innerText||'').trim().toUpperCase()==='LIVE'});
        if(visible(badge))return {isLive:true,detectionMethod:'live-badge',key:'liveBadge'};
    }
    var profileSelectors=[
        '[data-e2e="user-page"] img[data-e2e="avatar"]',
        '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
        'main header img[data-e2e="avatar"]',
        'main header [class*="avatar"] img'
    ];
    var red=function(c){
        if(!c||c==='none')return false;
        c=String(c).toLowerCase();
        return c.includes('255')||c.includes('red')||c.includes('rgb(254')||
            c.includes('fe2c55')||c.includes('#fe2c')||c.includes('rgb(255, 0')||
            c.includes('rgb(255, 44');
    };
    for(var i=0;i<profileSelectors.length;i++){
        var img=document.querySelector(profileSelectors[i]);
        if(!img)continue;
        var p=img.parentElement,g=p&&p.parentElement;
        var styles=[getComputedStyle(img),p&&getComputedStyle(p),g&&getComputedStyle(g)];
        var colors=[styles[0].borderColor,styles[0].outlineColor,
            styles[1]&&styles[1].borderColor,styles[2]&&styles[2].borderColor];
        var shadows=[styles[0].boxShadow,styles[1]&&styles[1].boxShadow,styles[2]&&styles[2].boxShadow];
        if(colors.some(red)||shadows.some(red))return {isLive:true,detectionMethod:'live-border',key:'liveBorder'};
    }
    if(link){
        var indicator=link.querySelector('[class*="live-indicator"], div[class*="LiveBadge"]');
        if(visible(indicator))return {isLive:true,detectionMethod:'live-indicator',key:'liveIndicator'};
        if(visible(link))return {isLive:true,detectionMethod:'live-link',key:'liveLink'};
    }
    return {isLive:false,detectionMethod:'none'};
})(]] .. selectorJson .. [[)
]])
    if result and result.key then
        indicators[result.key] = true
    end

    return {
        isLive = result and result.isLive == true or false,
        detectionMethod = result and result.detectionMethod or "none",
        indicators = indicators
    }
end

local function inspectDirectLiveState(browser, username)
    browser.successfulStreamResponse = false
    browser.responseHandlerActive = true

    local ok, result = pcall(function()
        navigate(browser, "https://www.tiktok.com/@" .. username .. "/live")
        sleep(humanDelay(8000, 10000))

        local state = browser:evaluate([[
(function(){
    return {
        href: location.href,
        title: document.title,
        bodyText: document.body ? document.body.innerText : ''
    };
})()
]])
        local path = state.href:match("^https?://[^/]+([^?#]*)") or "/"
        if path == "" then path = "/" end

        return classifyDirectLiveState({
            username = username,
            currentPath = path,
            title = state.title or "",
            bodyText = state.bodyText or "",
            successfulStreamResponse = browser.successfulStreamResponse
        })
    end)

    browser.responseHandlerActive = false

    if not ok then
        return {
            status = "technical_error",
            reason = tostring(result)
        }
    end

    return result
end

local function checkLiveStatus(username)
    local executable = findExecutable()
    if not executable then
        io.stderr:write(jsonEncode({
            error = true,
            status = "dependency_missing",
            method = "playwright_enhanced",
            message = "Playwright Chromium unavailable: Chromium executable not found",
            timestamp = timestamp()
        }) .. "\n")
        os.exit(2)
    end

    local pid
    local browser

    local ok, finalStatus = xpcall(function()
        local port, websocketUrl, profile, log
        pid, port, websocketUrl, profile, log = startChromium(executable)

        browser = Browser.new(websocketUrl)
        browser:call("Page.enable")
        browser:call("Runtime.enable")
        browser:call("Network.enable")

        browser:call("Emulation.setDeviceMetricsOverride", {
            width = 1920,
            height = 1080,
            deviceScaleFactor = 1,
            mobile = false
        })
        browser:call("Network.setUserAgentOverride", {
            userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
        })

        navigate(browser, "https://www.tiktok.com/@" .. username)

        local bannerClosed = closeDSGVOBanner(browser)
        local pageReady = waitForPageReady(browser)

        if os.getenv("DEBUG") == "1" then
            local screenshot = browser:call("Page.captureScreenshot", {
                format = "png",
                captureBeyondViewport = true
            })
            if screenshot and screenshot.data then
                local data = screenshot.data:gsub("%s", "")
                local decoded = data:gsub(".", function(character)
                    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
                    if character == "=" then return "" end
                    local value = alphabet:find(character, 1, true) - 1
                    return string.char(value)
                end)
                local output = {}
                for i = 1, #decoded, 4 do
                    local a, b, c, d = decoded:byte(i, i + 3)
                    if a and b then
                        output[#output + 1] = string.char((a << 2) | (b >> 4))
                        if c then output[#output + 1] = string.char(((b & 15) << 4) | (c >> 2)) end
                        if d then output[#output + 1] = string.char(((c & 3) << 6) | d) end
                    end
                end
                local file = io.open("/tmp/tiktok-" .. username .. "-v2.png", "wb")
                if file then
                    file:write(table.concat(output))
                    file:close()
                end
            end
        end

        local liveResult = detectLiveStatus(browser, username)
        local directResult = inspectDirectLiveState(browser, username)

        local status
        if directResult.status == "restricted" then
            status = "restricted"
        elseif liveResult.isLive or directResult.status == "live" then
            status = "live"
        else
            status = directResult.status
        end

        local result = {
            username = username,
            status = status,
            isLive = status == "live" or status == "restricted",
            detectionMethod = directResult.status == "restricted"
                and "account-live-restricted"
                or liveResult.detectionMethod,
            isAgeRestricted = status == "restricted",
            ageRestrictionReason = status == "restricted" and directResult.reason or json.null,
            indicators = liveResult.indicators,
            bannerClosed = bannerClosed,
            pageFullyLoaded = pageReady,
            timestamp = timestamp(),
            version = "2.1"
        }

        print(jsonEncode(result))
        return status
    end, function(err)
        return tostring(err)
    end)

    if browser then
        browser:close()
    end
    if pid then
        os.execute("kill " .. tostring(pid) .. " >/dev/null 2>&1")
    end

    if not ok then
        io.stderr:write(jsonEncode({
            username = username,
            isLive = false,
            status = "technical_error",
            detectionMethod = "error",
            isAgeRestricted = false,
            ageRestrictionReason = json.null,
            indicators = {},
            error = finalStatus,
            timestamp = timestamp(),
            version = 2
        }) .. "\n")
        return "technical_error"
    end

    return finalStatus
end

math.randomseed(os.time() + math.floor(socket.gettime() * 1000000))

local username
local ok, normalized = pcall(normalizeUsername, arg[1])
if not ok then
    io.stderr:write("Usage: lua tiktok-check-profile.lua <username>\n")
    io.stderr:write(tostring(normalized) .. "\n")
    os.exit(64)
end
username = normalized

enforceLoadLimit("playwright_enhanced")

local status = checkLiveStatus(username)
if status == "live" then
    os.exit(0)
elseif status == "offline" or status == "restricted" then
    os.exit(1)
else
    os.exit(2)
end
