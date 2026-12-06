#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "ce20fc78e5c1034b8da4885a599534d6e60f33cb44b3e6a9fd97deaee7c1de1c", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "lua"}
-- gateway_transport.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
-- Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

local json = require("json")
local socket = require("socket")
local http = require("socket.http")
local ltn12 = require("ltn12")
local os = require("os")
local io = require("io")

-- Mock for model_phases.can_retry_failed as it's an external dependency
local function can_retry_failed(entry, model_phase)
    -- This should be implemented according to model_phases.py logic
    -- For the sake of porting, we assume a basic check or external function
    if not entry or type(entry) ~= "table" then return false end
    return false -- Default implementation
end

local TransportUnresolved = {}
TransportUnresolved.__index = TransportUnresolved
function TransportUnresolved:new(msg)
    return setmetatable({message = msg}, TransportUnreplaced)
end

local FAILURE_REASONS = {
    provider_billing = true, provider_authentication = true, provider_permission = true,
    provider_rate_limit = true, provider_invalid_request = true, provider_model_unavailable = true,
    provider_server_error = true, provider_timeout = true, provider_transport = true,
    provider_invalid_response = true, provider_http_error = true, provider_response_too_large = true,
    provider_invalid_json = true, provider_missing_fields = true, provider_incomplete_finish = true,
    provider_empty_content = true, provider_usage_limit = true, worker_failed = true,
    worker_input_or_system = true, worker_invalid_job = true, worker_node_mismatch = true,
    worker_credential_missing = true, worker_invalid_settings = true, worker_response_too_large = true,
    worker_exit_nonzero = true, worker_unavailable = true, worker_job_already_admitted = true,
    worker_capacity = true, node_process_restarted = true, worker_invalid_response = true,
    source_correction_unsupported = true, source_correction_source_hash_mismatch = true,
    source_correction_corrected_hash_mismatch = true, source_correction_rejected = true
}

local function failure_reason(status)
    local reason = (type(status) == "table") and status.reason or nil
    if type(reason) == "string" and FAILURE_REASONS[reason] then
        return reason
    end
    return "unspecified"
end

local function safe_diagnostics(status)
    local raw = (type(status) == "table") and status.diagnostics or {}
    if type(raw) ~= "table" then return {} end
    local result = {}
    local count = 0
    for _, item in ipairs(raw) do
        if count >= 48 then break end
        count = count + 1
        if type(item) ~= "table" then goto continue end
        local model = item.model
        local provider = item.provider
        local reason = item.reason
        if type(model) ~= "string" or not model:match("^[A-Za-z0-9_.:/-]{1,160}$") then goto continue end
        if provider ~= "openai" and provider ~= "openrouter" and provider ~= "ollama" and provider ~= "docker" then goto continue end
        if not FAILURE_REASONS[reason] then goto continue end
        
        local detail = {model = model, provider = provider, reason = reason}
        local code = item.http_status
        if type(code) == "number" and code >= 100 and code <= 599 then
            detail.http_status = code
        end
        table.insert(result, detail)
        ::continue::
    end
    return result
end

local function log_diagnostics(node, status)
    local valid_nodes = {node1=true, node2=true, node3=true, node4=true, node5=true, node6=true}
    if not valid_nodes[node] then return end
    for _, item in ipairs(safe_diagnostics(status)) do
        print(string.format("WARNING: provider_detail node=%s model=%s provider=%s reason=%s http=%s",
            node, item.model, item.provider, item.reason, item.http_status or 0))
    end
end

local function gateway_token()
    local token = os.getenv("OPENCLAW_GATEWAY_TOKEN")
    if token and token:match("%S") then
        return token:match("^%s*(.-)%s*$")
    end
    local config_path = os.getenv("OPENCLAW_CONFIG_PATH")
    if not config_path then
        -- Simplified home path resolution for Lua
        config_path = os.getenv("HOME") .. "/.openclaw/openclaw.json"
    end
    local f = io.open(config_path, "r")
    if not f then return "" end
    local content = f:read("*all")
    f:close()
    local success, config = pcall(json.decode, content)
    if not success or type(config) ~= "table" then return "" end
    local token_val = (config.gateway and config.gateway.auth) and config.gateway.auth.token or nil
    if type(token_val) == "string" and not token_val:find("^%${") then
        return token_val:match("^%s*(.-)%s*$")
    end
    return ""
end

local function uuid_v4()
    return string.format("%08x-%04x-%04x-%04x-%12x", 
        math.random(0, 0xffffffff), math.random(0, 0xffff), 
        math.random(0, 0xffff) | 0x1000, math.random(0, 0x3fff) | 0x8000, 
        math.random(0, 0xffffffff), math.random(0, 0xffffffff))
end

local GatewayTransport = {}
GatewayTransport.__index = GatewayTransport

function GatewayTransport.new(state, save, url, token, options)
    options = options or {}
    local timeout = options.timeout or 3900
    local interval = options.interval or 3
    
    -- Basic URL validation
    if not url:match("^https?://") then
        error("invalid Gateway URL")
    end
    if url:match("^http://") and not (url:match("://127.0.0.1") or url:match("://localhost") or url:match("://::1")) then
        error("unencrypted Gateway must use loopback")
    end
    if not token or token:match("^%s*$") or timeout <= 0 or interval <= 0 then
        error("Gateway token and positive timeouts required")
    end

    local self = setmetatable({}, GatewayTransport)
    self.state = state
    self.save = save
    self.url = url
    self.token = token:match("^%s*(.-)%s*$")
    self.timeout = timeout
    self.interval = interval
    self.clock = function() return socket.gettime() end
    self.sleep = function(n) socket.sleep(n) end
    return self
end

function GatewayTransport:_request(node, request, device_id)
    local payload = json.encode({node = node, device_id = device_id, request = request})
    local response_body = {}
    
    local timeout_val = (node == "node4") and 150 or 40
    
    local res, code, headers, status = http.request({
        url = self.url,
        method = "POST",
        headers = {
            ["Authorization"] = "Bearer " .. self.token,
            ["Content-Type"] = "application/json",
            ["Content-Length"] = #payload
        },
        source = ltn12.source.string(payload),
        sink = ltn12.sink.table(response_body)
    })

    if not res then
        error("Gateway request failed")
    end

    local raw = table.concat(response_body)
    if #raw > 4000000 then
        error("response too large")
    end

    local success, data = pcall(json.decode, raw)
    if not success or type(data) ~= "table" or data.result == nil then
        error("invalid gateway response")
    end
    if device_id ~= nil and data.device_id ~= device_id then
        error("gateway device identity mismatch")
    end
    return data.result
end

function GatewayTransport:available()
    local result = self:_request("node1", {operation = "availability"})
    if type(result) ~= "table" then
        error("invalid node availability")
    end
    return result
end

function GatewayTransport:_release(original, entry)
    if entry.released then return end
    local success, result = pcall(function()
        return self:_request(original.selected_node, {
            operation = "release",
            job_id = original.job_id,
            attempt_id = original.attempt_id
        }, original.selected_device_id)
    end)
    if not success then return end
    
    if type(result) == "table" and result.status == "released" and
       result.job_id == original.job_id and result.attempt_id == original.attempt_id and
       result.selected_node == original.selected_node and result.target_language == original.target_language then
        entry.released = true
        self.save(self.state)
    end
end

function GatewayTransport:release_pending()
    local auftraege = self.state.auftraege or {}
    for _, entry in pairs(auftraege) do
        if type(entry) == "table" and (entry.status == "completed" or entry.status == "rejected" or entry.status == "failed") 
           and type(entry.job) == "table" then
            self:_release(entry.job, entry)
        end
    end
end

function GatewayTransport:reject(job, reason)
    local key = job.source_sha256 .. ":" .. job.target_language
    local auftraege = self.state.auftraege or {}
    local entry = auftraege[key]
    if type(entry) ~= "table" or entry.status ~= "completed" then
        return
    end
    if (entry.job or {}).attempt_id ~= job.attempt_id then
        error("rejected attempt identity mismatch")
    end
    entry.status = "rejected"
    entry.validation_error = tostring(reason):sub(1, 500)
    self.save(self.state)
end

function GatewayTransport:call(job)
    if not job.source_sha256 or not job.target_language or not job.selected_device_id then
        error("missing source identity")
    end
    local key = job.source_sha256 .. ":" .. job.target_language
    if not self.state.auftraege then self.state.auftraege = {} end
    local entries = self.state.auftraege
    local entry = entries[key]
    
    local next_phase = can_retry_failed(entry, job.model_phase)
    local fresh = false
    
    if type(entry) == "table" and (entry.status == "rejected" or next_phase) then
        self:_release(entry.job, entry)
        if not entry.released then
            error("previous attempt release is unresolved")
        end
        local previous = entry
        local original = {}
        for k, v in pairs(job) do original[k] = v end
        original.attempt_id = uuid_v4()
        
        local prev_attempts = previous.previous_attempts or {}
        table.insert(prev_attempts, {
            job_id = (previous.job or {}).job_id,
            attempt_id = (previous.job or {}).attempt_id,
            selected_node = (previous.job or {}).selected_node,
            status = previous.status,
            model_phase = (previous.job or {}).model_phase,
            validation_error = previous.validation_error,
        })
        
        entry = {job = original, status = "submitted", previous_attempts = prev_attempts}
        entries[key] = entry
        self.save(self.state)
        fresh = true
    else
        fresh = (entry == nil)
    end
    
    if entry == nil then
        local original = {}
        for k, v in pairs(job) do original[k] = v end
        original.attempt_id = uuid_v4()
        entry = {job = original, status = "submitted"}
        entries[key] = entry
        self.save(self.state)
    end
    
    local original = entry.job
    for k, v in pairs(original) do job[k] = v end
    
    if entry.response ~= nil then
        self:_release(original, entry)
        return entry.response
    end
    if entry.status == "failed" then
        error("attempt requires reconciliation")
    end
    
    local status = nil
    if fresh then
        local success, res = pcall(function()
            return self:_request(original.selected_node, {operation = "execute", job = original}, original.selected_device_id)
        end)
        if success then status = res end
    end
    
    local deadline = self.clock() + self.timeout
    while true do
        if status == nil then
            status = self:_request(original.selected_node, {
                operation = "status",
                job_id = original.job_id,
                attempt_id = original.attempt_id
            }, original.selected_device_id)
        end
        
        if type(status) ~= "table" then
            error("attempt is not known by the node")
        end
        if status.job_id ~= original.job_id or status.attempt_id ~= original.attempt_id or 
           status.selected_node ~= original.selected_node or status.target_language ~= original.target_language then
            error("status identity mismatch")
        end
        
        local state_val = status.status
        if state_val == "completed" then
            local response = status.response
            if type(response) ~= "table" or response.status ~= "ok" or
               response.job_id ~= original.job_id or response.selected_node ~= original.selected_node or 
               response.target_language ~= original.target_language or
               type(response.code) ~= "string" or response.code:match("^%s*$") then
                error("invalid translation result")
            end
            entry.response = response
            entry.status = "completed"
            self.save(self.state)
            log_diagnostics(original.selected_node, response)
            self:_release(original, entry)
            return response
        end
        
        if state_val == "failed" or state_val == "unknown" then
            entry.status = state_val
            entry.failure_reason = failure_reason(status)
            entry.diagnostics = safe_diagnostics(status)
            if state_val == "failed" then
                entry.failed_at = os.time()
            end
            self.save(self.state)
            log_diagnostics(original.selected_node, status)
            if state_val == "failed" then
                self:_release(original, entry)
            end
            error("worker_" .. state_val .. ":" .. entry.failure_reason)
        end
        
        if state_val ~= "running" or self.clock() >= deadline then
            error("attempt is unresolved")
        end
        
        self.sleep(self.interval)
        status = nil
    end
end

return GatewayTransport
