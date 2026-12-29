#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "1c5a15d7583c459a9c7fc4d9edbf95b150ecf0affb9799a56d29c557f0a7b0a5", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "lua"}
-- tiktok-check-profile.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
-- Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

local common = require("tiktok-common")
local socket = require("socket")
local http = require("socket.http")
local ltn12 = require("ltn12")
local cjson = require("cjson")
local mime = require("mime")

local function timestamp()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function write_json(value)
    io.write(cjson.encode(value), "\n")
end

local ok, username = pcall(common.normalizeUsername, arg[1])
if not ok then
    io.stderr:write("Usage: lua tiktok-check-profile.lua <username>\n")
    io.stderr:write(tostring(username), "\n")
    os.exit(64)
end

common.enforceLoadLimit("playwright_basic")

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function find_chromium()
    local configured = os.getenv("PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH")
        or os.getenv("CHROMIUM_EXECUTABLE_PATH")
    if configured and configured ~= "" then
        local ok = os.execute("test -x " .. shell_quote(configured))
        if ok == true or ok == 0 then
            return configured
        end
    end

    for _, name in ipairs({ "chromium", "chromium-browser", "google-chrome", "google-chrome-stable" }) do
        local pipe = io.popen("command -v " .. shell_quote(name) .. " 2>/dev/null")
        if pipe then
            local path = pipe:read("*l")
            pipe:close()
            if path and path ~= "" then
                return path
            end
        end
    end
    return nil
end

local function base64_decode(value)
    local cleaned = value:gsub("%s", "")
    local decoded = mime.unb64(cleaned)
    return decoded or ""
end

local function read_file(path)
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local value = file:read("*a")
    file:close()
    return value
end

local function socket_read_exact(sock, size, deadline)
    local result = {}
    local received = 0
    while received < size do
        if socket.gettime() >= deadline then
            return nil
        end
        local chunk, err, partial = sock:receive(size - received)
        chunk = chunk or partial
        if chunk and #chunk > 0 then
            result[#result + 1] = chunk
            received = received + #chunk
        elseif err ~= "timeout" and err ~= "closed" then
            return nil
        elseif err == "closed" then
            return nil
        end
    end
    return table.concat(result)
end

local function websocket_connect(host, port, path)
    local sock = assert(socket.tcp())
    sock:settimeout(5)
    assert(sock:connect(host, port))

    local key = mime.b64(tostring(os.time()) .. tostring(math.random()) .. tostring({}))
        :gsub("%s", "")
    sock:send(
        "GET " .. path .. " HTTP/1.1\r\n"
        .. "Host: " .. host .. ":" .. port .. "\r\n"
        .. "Upgrade: websocket\r\n"
        .. "Connection: Upgrade\r\n"
        .. "Sec-WebSocket-Key: " .. key .. "\r\n"
        .. "Sec-WebSocket-Version: 13\r\n\r\n"
    )

    local status = sock:receive("*l")
    assert(status and status:match("101"), "WebSocket handshake failed")
    while true do
        local line = sock:receive("*l")
        if not line or line == "\r" or line == "" then
            break
        end
    end
    sock:settimeout(0.2)
    return sock
end

local function websocket_send(sock, payload)
    local length = #payload
    local mask = string.char(math.random(0, 255), math.random(0, 255),
        math.random(0, 255), math.random(0, 255))
    local header
    if length < 126 then
        header = string.char(0x81, 0x80 + length)
    elseif length < 65536 then
        header = string.char(0x81, 0x80 + 126, math.floor(length / 256), length % 256)
    else
        local high = math.floor(length / 4294967296)
        local low = length % 4294967296
        header = string.char(
            0x81, 0x80 + 127,
            math.floor(high / 16777216) % 256,
            math.floor(high / 65536) % 256,
            math.floor(high / 256) % 256,
            high % 256,
            math.floor(low / 16777216) % 256,
            math.floor(low / 65536) % 256,
            math.floor(low / 256) % 256,
            low % 256
        )
    end

    local masked = {}
    for i = 1, length do
        masked[i] = string.char(payload:byte(i) ~ mask:byte(((i - 1) % 4) + 1))
    end
    assert(sock:send(header .. mask .. table.concat(masked)))
end

local function websocket_frame(sock, timeout)
    local deadline = socket.gettime() + timeout
    local header = socket_read_exact(sock, 2, deadline)
    if not header then
        return nil
    end

    local first, second = header:byte(1, 2)
    local opcode = first % 16
    local length = second % 128
    if length == 126 then
        local extended = socket_read_exact(sock, 2, deadline)
        if not extended then return nil end
        local a, b = extended:byte(1, 2)
        length = a * 256 + b
    elseif length == 127 then
        local extended = socket_read_exact(sock, 8, deadline)
        if not extended then return nil end
        local n = 0
        for i = 1, 8 do
            n = n * 256 + extended:byte(i)
        end
        length = n
    end

    local masked = second >= 128
    local mask
    if masked then
        mask = socket_read_exact(sock, 4, deadline)
        if not mask then return nil end
    end
    local payload = socket_read_exact(sock, length, deadline) or ""
    if masked then
        local decoded = {}
        for i = 1, #payload do
            decoded[i] = string.char(payload:byte(i) ~ mask:byte(((i - 1) % 4) + 1))
        end
        payload = table.concat(decoded)
    end

    if opcode == 9 then
        local response = string.char(0x8A, #payload) .. payload
        pcall(function() sock:send(response) end)
        return nil
    end
    if opcode == 1 then
        return payload
    end
    return nil
end

local function start_browser(executable)
    local dir = os.tmpname()
    os.remove(dir)
    assert(os.execute("mkdir -p " .. shell_quote(dir)) == 0)

    local port_file = dir .. "/DevToolsActivePort"
    local command = table.concat({
        shell_quote(executable),
        "--headless=new",
        "--no-sandbox",
        "--disable-gpu",
        "--remote-debugging-address=127.0.0.1",
        "--remote-debugging-port=0",
        "--user-data-dir=" .. shell_quote(dir),
        "about:blank",
        ">" .. shell_quote(dir .. "/chromium.log") .. " 2>&1 & echo $!"
    }, " ")
    local pipe = io.popen(command)
    local pid = pipe and pipe:read("*l")
    if pipe then pipe:close() end

    local port
    for _ = 1, 100 do
        local content = read_file(port_file)
        if content then
            port = tonumber(content:match("^(%d+)"))
            break
        end
        socket.sleep(0.1)
    end

    if not port then
        if pid then os.execute("kill " .. pid .. " 2>/dev/null") end
        os.execute("rm -rf " .. shell_quote(dir))
        error("Could not start Chromium: " .. (read_file(dir .. "/chromium.log") or "no debugging port"))
    end

    local response = {}
    local _, code = http.request({
        url = "http://127.0.0.1:" .. port .. "/json/list",
        sink = ltn12.sink.table(response)
    })
    assert(code == 200, "Could not query Chromium debugging targets")
    local targets = cjson.decode(table.concat(response))
    local target
    for _, item in ipairs(targets) do
        if item.type == "page" then
            target = item
            break
        end
    end
    assert(target and target.webSocketDebuggerUrl, "Chromium page target unavailable")

    local path = target.webSocketDebuggerUrl:match("^[^/]+(/.*)$")
    local ws = websocket_connect("127.0.0.1", port, path)
    return {
        socket = ws,
        pid = pid,
        dir = dir,
        next_id = 0
    }
end

local function cdp_call(browser, method, params)
    browser.next_id = browser.next_id + 1
    local id = browser.next_id
    websocket_send(browser.socket, cjson.encode({
        id = id,
        method = method,
        params = params or {}
    }))

    local deadline = socket.gettime() + 30
    while socket.gettime() < deadline do
        local message = websocket_frame(browser.socket, math.min(1, deadline - socket.gettime()))
        if message then
            local decoded = cjson.decode(message)
            if decoded.id == id then
                if decoded.error then
                    error(decoded.error.message or "Chrome DevTools Protocol error")
                end
                return decoded.result or {}
            end
        end
    end
    error("Timed out waiting for Chromium")
end

local function evaluate(browser, expression)
    local result = cdp_call(browser, "Runtime.evaluate", {
        expression = expression,
        returnByValue = true,
        awaitPromise = true
    })
    if result.exceptionDetails then
        error(result.exceptionDetails.text or "JavaScript evaluation failed")
    end
    return result.result and result.result.value
end

local function js_string(value)
    return cjson.encode(value)
end

local function sleep(seconds)
    socket.sleep(seconds)
end

local function visible_expression(selector)
    return "(function(){var e=document.querySelector(" .. js_string(selector) .. ");"
        .. "if(!e)return false;var r=e.getBoundingClientRect(),s=getComputedStyle(e);"
        .. "return s.display!=='none'&&s.visibility!=='hidden'&&r.width>0&&r.height>0;})()"
end

local function check_live_status(name, executable)
    local browser = start_browser(executable)
    local success, result = xpcall(function()
        cdp_call(browser, "Page.enable")
        cdp_call(browser, "Runtime.enable")
        cdp_call(browser, "Page.navigate", {
            url = "https://www.tiktok.com/@" .. name
        })

        local ready_deadline = socket.gettime() + 30
        while socket.gettime() < ready_deadline do
            local state = evaluate(browser, "document.readyState")
            if state == "interactive" or state == "complete" then
                break
            end
            sleep(0.1)
        end

        sleep(2)

        local first_cookie_click = [[(function(){
            var selectors=['[data-e2e="cookie-banner-accept"]'];
            var buttons=Array.from(document.querySelectorAll('button'));
            var candidates=buttons.filter(function(b){
                var t=(b.innerText||b.textContent||'').trim();
                return t.includes('Verstanden')||t.includes('Accept');
            });
            var e=document.querySelector(selectors[0])||candidates[0];
            if(!e)return false;
            try{e.click();return true;}catch(_){return false;}
        })()]]
        if evaluate(browser, first_cookie_click) then
            sleep(1)
        end

        local cookie_click = [[(function(){
            var wanted=['Akzeptieren','Alle akzeptieren','Allow all','Accept all','Accept'];
            var buttons=Array.from(document.querySelectorAll('button,[data-testid="cookie-policy-banner-accept"]'));
            for(var i=0;i<buttons.length;i++){
                var e=buttons[i],t=(e.innerText||e.textContent||'').trim();
                if(wanted.some(function(x){return t.includes(x);})){
                    try{e.click();return true;}catch(_){}
                }
            }
            return false;
        })()]]
        if evaluate(browser, cookie_click) then
            sleep(0.5)
        end

        sleep(3)

        local quiet_since = socket.gettime()
        local last_count = evaluate(browser,
            "performance.getEntriesByType('resource').length") or 0
        while socket.gettime() - quiet_since < 0.5 do
            sleep(0.1)
            local count = evaluate(browser,
                "performance.getEntriesByType('resource').length") or 0
            if count ~= last_count then
                last_count = count
                quiet_since = socket.gettime()
            end
        end

        sleep(2)

        if os.getenv("DEBUG") == "1" then
            local screenshot = cdp_call(browser, "Page.captureScreenshot", {
                format = "png",
                captureBeyondViewport = false
            })
            local image = base64_decode(screenshot.data or "")
            local file = assert(io.open("/tmp/tiktok-" .. name .. ".png", "wb"))
            file:write(image)
            file:close()
        end

        local selectors = common.liveHrefSelectors(name)
        local quoted = {}
        for _, selector in ipairs(selectors) do
            quoted[#quoted + 1] = js_string(selector)
        end
        local selector_expression = "[" .. table.concat(quoted, ",") .. "]"
        local has_live_link = evaluate(browser, [[(function(){
            var selectors=]] .. selector_expression .. [[;
            for(var i=0;i<selectors.length;i++){
                try{
                    var e=document.querySelector(selectors[i]);
                    if(e){
                        var r=e.getBoundingClientRect(),s=getComputedStyle(e);
                        if(s.display!=='none'&&s.visibility!=='hidden'&&r.width>0&&r.height>0)return true;
                    }
                }catch(_){}
            }
            return false;
        })()]]) or false

        local live_icon_visible = false
        local live_badge_visible = false
        local live_indicator_visible = false
        if has_live_link then
            local link_selector = table.concat(selectors, ", ")
            local quoted_link = js_string(link_selector)
            live_icon_visible = evaluate(browser, [[(function(){
                var a=document.querySelector(]] .. quoted_link .. [[);
                if(!a)return false;
                var e=a.querySelector('[data-e2e="live-icon"],[class*="LiveBadge"],[class*="live-indicator"]');
                if(!e)return false;
                var r=e.getBoundingClientRect(),s=getComputedStyle(e);
                return s.display!=='none'&&s.visibility!=='hidden'&&r.width>0&&r.height>0;
            })()]]) or false

            live_badge_visible = evaluate(browser, [[(function(){
                var a=document.querySelector(]] .. quoted_link .. [[);
                if(!a)return false;
                var all=a.querySelectorAll('*');
                for(var i=0;i<all.length;i++){
                    var e=all[i],t=(e.innerText||e.textContent||'').trim();
                    var r=e.getBoundingClientRect(),s=getComputedStyle(e);
                    if(t.toUpperCase()==='LIVE'&&s.display!=='none'&&s.visibility!=='hidden'&&r.width>0&&r.height>0)return true;
                }
                return false;
            })()]]) or false

            live_indicator_visible = evaluate(browser, [[(function(){
                var a=document.querySelector(]] .. quoted_link .. [[);
                if(!a)return false;
                var e=a.querySelector('[class*="live-indicator"],div[class*="LiveBadge"]');
                if(!e)return false;
                var r=e.getBoundingClientRect(),s=getComputedStyle(e);
                return s.display!=='none'&&s.visibility!=='hidden'&&r.width>0&&r.height>0;
            })()]]) or false
        end

        local profile_selectors = {
            '[data-e2e="user-page"] img[data-e2e="avatar"]',
            '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
            'main header img[data-e2e="avatar"]',
            'main header [class*="avatar"] img'
        }
        local has_live_border = false
        for _, selector in ipairs(profile_selectors) do
            local styles = evaluate(browser, [[(function(){
                var e=document.querySelector(]] .. js_string(selector) .. [[);
                if(!e)return null;
                var c=getComputedStyle(e),p=e.parentElement;
                var pc=p?getComputedStyle(p):null;
                return {
                    borderColor:c.borderColor,
                    outlineColor:c.outlineColor,
                    boxShadow:c.boxShadow,
                    parentBorderColor:pc?pc.borderColor:null
                };
            })()]])
            if styles then
                for _, color in ipairs({
                    styles.borderColor,
                    styles.outlineColor,
                    styles.parentBorderColor
                }) do
                    if type(color) == "string"
                        and (color:find("255", 1, true)
                            or color:find("red", 1, true)
                            or color:find("rgb(254", 1, true)
                            or color:find("fe2c55", 1, true)
                            or color:find("#fe2c", 1, true)) then
                        has_live_border = true
                        break
                    end
                end
                local shadow = styles.boxShadow
                if type(shadow) == "string"
                    and (shadow:find("255", 1, true) or shadow:find("254", 1, true)) then
                    has_live_border = true
                end
            end
            if has_live_border then
                break
            end
        end

        local is_live = has_live_link or has_live_border
            or live_icon_visible or live_indicator_visible or live_badge_visible

        write_json({
            username = name,
            isLive = is_live,
            timestamp = timestamp(),
            indicators = {
                liveIcon = live_icon_visible,
                liveBadge = live_badge_visible,
                liveBorder = has_live_border,
                liveLink = has_live_link,
                liveIndicator = live_indicator_visible
            }
        })

        return is_live
    end, debug.traceback)

    pcall(function() browser.socket:close() end)
    if browser.pid then
        os.execute("kill " .. browser.pid .. " 2>/dev/null")
    end
    os.execute("rm -rf " .. shell_quote(browser.dir))

    if not success then
        io.stderr:write(cjson.encode({
            error = true,
            status = "technical_error",
            message = tostring(result),
            stack = tostring(result),
            timestamp = timestamp()
        }), "\n")
        return nil
    end
    return result
end

local executable = find_chromium()
if not executable then
    io.stderr:write(cjson.encode({
        error = true,
        status = "dependency_missing",
        method = "playwright_basic",
        message = "Playwright Chromium unavailable: Chromium executable not found",
        timestamp = timestamp()
    }), "\n")
    os.exit(2)
end

local ok_status, is_live = pcall(check_live_status, username, executable)
if not ok_status then
    io.stderr:write(cjson.encode({
        error = true,
        status = "technical_error",
        message = tostring(is_live),
        stack = tostring(is_live),
        timestamp = timestamp()
    }), "\n")
    os.exit(2)
end

if is_live == nil then
    os.exit(2)
elseif is_live then
    os.exit(0)
else
    os.exit(1)
end
