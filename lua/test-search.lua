#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "59c765a7f085c93406112966a2aabbf0be9c8f68b62a8c32a4eac718bed3cdaa", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "lua"}
-- test-search.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
-- auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
-- auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
-- auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local json = require("cjson")
local https = require("ssl.https")
local ltn12 = require("ltn12")

-- Function to get environment variable or default
local function getenv_or_default(var, default)
    return os.getenv(var) or default
end

-- Function to getenv with check
local function getenv_required(var)
    local value = os.getenv(var)
    if not value then
        error(var .. " is required")
    end
    return value
end

-- Get required environment variable
local PERPLEXITY_API_KEY = getenv_required("PERPLEXITY_API_KEY")

-- Get command line argument or default
local query = arg[1] or "Perplexity API Platform"

-- Get environment variables or defaults
local max_results = tonumber(getenv_or_default("PERPLEXITY_MAX_RESULTS", "3"))
local max_tokens_per_page = tonumber(getenv_or_default("PERPLEXITY_MAX_TOKENS_PER_PAGE", "256"))

-- Create temporary file path
local tmpdir = getenv_or_default("TMPDIR", "/tmp")
local out = tmpdir .. "/perplexity-search-test.json"

-- Create JSON payload
local payload = {
    query = query,
    max_results = max_results,
    max_tokens_per_page = max_tokens_per_page
}
local json_payload = json.encode(payload)

-- Prepare HTTP request
local response_body = {}
local res, code, headers, status = https.request{
    url = "https://api.perplexity.ai/search",
    method = "POST",
    headers = {
        ["Authorization"] = "Bearer " .. PERPLEXITY_API_KEY,
        ["Content-Type"] = "application/json",
        ["Content-Length"] = tostring(#json_payload)
    },
    source = ltn12.source.string(json_payload),
    sink = ltn12.sink.file(io.open(out, "w"))
}

-- Print HTTP status code
print("search_http=" .. (code or "nil"))

-- Read and process the response file
local file = io.open(out, "r")
if file then
    local content = file:read("*all")
    file:close()
    
    local success, data = pcall(function()
        return json.decode(content)
    end)
    
    if success and data then
        -- Get keys from the response
        local keys = {}
        for k, _ in pairs(data) do
            table.insert(keys, k)
        end
        
        -- Get results array (try results first, then data)
        local results_array = data.results or data.data or {}
        
        -- Ensure it's a table
        if type(results_array) ~= "table" then
            results_array = {}
        end
        
        -- Get first result
        local first_result = nil
        if #results_array > 0 then
            first_result = results_array[1]
        end
        
        -- Create output structure
        local output = {
            keys = keys,
            result_count = #results_array,
            first = first_result
        }
        
        print(json.encode(output))
    else
        print('{"error": "Failed to parse JSON response"}')
    end
else
    print('{"error": "Failed to read response file"}')
end
