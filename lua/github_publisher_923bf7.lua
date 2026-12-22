#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "95f19a7f6a3c569d987f55a257175e371e865df8969aceb37ead76adf671920d", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "lua"}
-- github_publisher.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
-- Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

local base64 = require("base64")
local hashlib = require("hashlib")
local json = require("dkjson")
local lfs = require("lfs")
local ssl = require("ssl")
local https = require("ssl.https")
local ltn12 = require("ltn12")
local url = require("socket.url")

local LANGUAGES = {
    perl5 = true, powershell = true, perl6 = true, tcl = true,
    javascript = true, ruby = true, python = true, lua = true,
    shell = true, go = true, java = true, c = true, cpp = true,
    php = true, fsharp = true, css = true
}

local function sorted_languages()
    local langs = {}
    for lang in pairs(LANGUAGES) do table.insert(langs, lang) end
    table.sort(langs)
    return langs
end

local function read_file(path)
    local f = assert(io.open(path, "rb"))
    local data = f:read("*a")
    f:close()
    return data
end

local function write_file(path, data, mode)
    mode = mode or "w"
    local f = assert(io.open(path, mode))
    f:write(data)
    f:close()
end

local function sha256_hex(data)
    return hashlib.sha256(data):hex()
end

local function base64_encode(data)
    return base64.encode(data)
end

local function base64_decode(data)
    return base64.decode(data)
end

local function http_request(url_str, headers, method, body, timeout)
    timeout = timeout or 60
    local response_body = {}
    local req = {
        url = url_str,
        method = method or "GET",
        headers = headers or {},
        source = body and ltn12.source.string(body) or nil,
        sink = ltn12.sink.table(response_body),
        protocol = "tlsv1_2",
        verify = "peer",
        options = "all",
        timeout = timeout
    }
    if body then
        req.headers["content-length"] = #body
    end
    local ok, code, resp_headers, status = https.request(req)
    if not ok then
        error(code)
    end
    if code >= 400 then
        local err = {code = code, body = table.concat(response_body)}
        err.close = function() end
        error(err)
    end
    return table.concat(response_body), code, resp_headers
end

local function json_decode(str)
    local obj, pos, err = json.decode(str)
    if err then error(err) end
    return obj
end

local function json_encode(obj)
    return json.encode(obj)
end

local function run_cmd(cmd, opts)
    opts = opts or {}
    local handle = io.popen(cmd .. " 2>&1", "r")
    local output = handle:read("*a")
    local success, exit_type, exit_code = handle:close()
    if not success and not opts.ignore_error then
        error("Command failed: " .. cmd .. "\n" .. output)
    end
    if opts.capture then return output end
    return output
end

local function git_clone(remote, branch, target, depth)
    depth = depth or 1
    run_cmd(string.format('git clone --quiet --depth=%d --single-branch --branch %s -- %s %s',
        depth, branch, remote, target))
end

local function git_rev_parse(dir)
    local output = run_cmd('git -C ' .. dir .. ' rev-parse HEAD', {capture = true})
    return output:match("^%s*(.-)%s*$")
end

local function is_symlink(path)
    local attr = lfs.symlinkattributes(path)
    return attr and attr.mode == "link"
end

local function list_files(dir)
    local files = {}
    for entry in lfs.dir(dir) do
        if entry ~= "." and entry ~= ".." then
            local path = dir .. "/" .. entry
            local attr = lfs.attributes(path)
            if attr and attr.mode == "file" then
                table.insert(files, {name = entry, path = path})
            end
        end
    end
    table.sort(files, function(a, b) return a.name < b.name end)
    return files
end

local function flush_observer_outbox(state, save)
    local pending = state.observer_commit_outbox
    if not pending then
        state.observer_commit_outbox = {}
        return true
    end
    if type(pending) ~= "table" then
        error("invalid observer outbox")
    end
    if #pending == 0 then return true end

    local module_path = arg[0]:match("(.*/)") .. "../../../work/abstractions-observer/observation_queue.lua"
    local ok, module = pcall(dofile, module_path)
    if not ok or not module or not module.enqueue then
        return false
    end

    local success = true
    while #pending > 0 do
        local ok, err = pcall(module.enqueue, "KikiKari/OpenClaw", pending[1], "gateway1-abstractions")
        if not ok then
            success = false
            break
        end
        table.remove(pending, 1)
        save(state)
    end
    return success
end

local function remember_publication(response, state, save)
    local commit = response and response.commit
    local sha = commit and commit.sha
    if not sha or not sha:match("^[0-9a-f]{40}$") then
        error("missing publication commit")
    end
    local pending = state.observer_commit_outbox or {}
    state.observer_commit_outbox = pending
    local found = false
    for _, v in ipairs(pending) do
        if v == sha then found = true break end
    end
    if not found then
        table.insert(pending, sha)
        save(state)
    end
    return flush_observer_outbox(state, save)
end

local function reconcile_uncertain(state, save, headers, opener)
    local pending = state.observer_uncertain_publications or {}
    state.observer_uncertain_publications = pending
    if type(pending) ~= "table" then error("invalid uncertain publications") end

    local base = "https://api.github.com/repos/KikiKari/OpenClaw/"
    for name, digest in pairs(pending) do
        local ok, err = pcall(function()
            local query = url.build_query({sha = "gateway1-abstractions", path = name, per_page = 1})
            local request_url = base .. "commits?" .. query
            local body = opener(request_url, headers)
            local commits = json_decode(body)
            if not commits or #commits == 0 then return end
            local sha = commits[1].sha
            if not sha or not sha:match("^[0-9a-f]{40}$") then return end
            local item_url = base .. "contents/" .. url.escape(name) .. "?ref=" .. sha
            local item_body = opener(item_url, headers)
            local item = json_decode(item_body)
            if item.encoding ~= "base64" then return end
            local data = base64_decode(item.content or "")
            if sha256_hex(data) ~= digest then return end
            remember_publication({commit = {sha = sha}}, state, save)
            pending[name] = nil
            save(state)
        end)
        if not ok then
        end
    end
end

local function mark_uncertain(name, digest, state, save)
    local markers = state.observer_uncertain_publications or {}
    state.observer_uncertain_publications = markers
    if markers[name] and markers[name] ~= digest then
        error("previous publication result remains unknown")
    end
    markers[name] = digest
    save(state)
end

local function clear_uncertain(name, state, save)
    local markers = state.observer_uncertain_publications or {}
    state.observer_uncertain_publications = markers
    markers[name] = nil
    save(state)
end

local function synchronize_checkout(root, remote, branch)
    remote = remote or "https://github.com/KikiKari/OpenClaw.git"
    branch = branch or "gateway1-abstractions"
    root = root:match("^(.+)/$") or root

    local tmpdir = os.tmpname()
    os.remove(tmpdir)
    lfs.mkdir(tmpdir)
    local snapshot = tmpdir .. "/repo"

    local ok, err = pcall(function()
        git_clone(remote, branch, snapshot)
    end)
    if not ok then
        os.execute("rm -rf " .. tmpdir)
        error(err)
    end

    local revision = git_rev_parse(snapshot)
    local counts = {}

    for _, language in ipairs(sorted_languages()) do
        local source = snapshot .. "/" .. language
        local target = root .. "/" .. language

        if is_symlink(source) or is_symlink(target) then
            error("language directory is a symlink")
        end

        local source_attr = lfs.attributes(source)
        if source_attr and source_attr.mode ~= "directory" then
            error("invalid remote language directory")
        end

        lfs.mkdir(target)

        local known = {}
        for entry in lfs.dir(target) do
            if entry ~= "." and entry ~= ".." then
                local path = target .. "/" .. entry
                local attr = lfs.attributes(path)
                if attr and attr.mode == "file" and not is_symlink(path) then
                    known[sha256_hex(read_file(path))] = true
                end
            end
        end

        local files = {}
        if source_attr and source_attr.mode == "directory" then
            files = list_files(source)
        end

        for _, f in ipairs(files) do
            if is_symlink(f.path) then error("invalid remote abstraction") end
        end

        counts[language] = #files

        for _, f in ipairs(files) do
            local data = read_file(f.path)
            local digest = sha256_hex(data)
            if known[digest] then goto continue end

            local destination = target .. "/" .. f.name
            local dest_attr = lfs.attributes(destination)
            if dest_attr or is_symlink(destination) then
                destination = target .. "/" .. f.name:match("(.+)%..+$") .. "__pool_" .. digest .. "." .. (f.name:match("%.(.+)$") or "")
            end

            local ok, err = pcall(function()
                write_file(destination, data, "wb")
            end)
            if not ok then
                local dest_attr2 = lfs.attributes(destination)
                if is_symlink(destination) or not dest_attr2 or dest_attr2.mode ~= "file" or read_file(destination) ~= data then
                    error("local abstraction conflict")
                end
            end
            known[digest] = true
            ::continue::
        end
    end

    os.execute("rm -rf " .. tmpdir)
    return revision, counts
end

local function update_status_counts(path, revision, counts)
    local text = read_file(path)
    local rows = {
        "## Bestand", "",
        "GitHub-Stand: `" .. revision .. "`", "",
        "| Zielsprache | Dateien |",
        "|---|---:|"
    }
    for _, language in ipairs(sorted_languages()) do
        table.insert(rows, "| " .. language .. " | " .. (counts[language] or 0) .. " |")
    end
    local total = 0
    for _, v in pairs(counts) do total = total + v end
    table.insert(rows, "| **gesamt** | **" .. total .. "** |")
    table.insert(rows, "")
    table.insert(rows, "")

    local pattern = "## Bestand\n.-(?=\n## (?:Geladene )?Quellen\n)"
    local updated, count = text:gsub(pattern, table.concat(rows, "\n"), 1)
    if count ~= 1 then
        error("status inventory section missing")
    end
    write_file(path, updated)
end

local function queue_artifact(state, root, path)
    root = root:match("^(.+)/$") or root
    if is_symlink(path) then error("artifact must not be a symlink") end

    local abs_path = path
    if not path:match("^/") then
        abs_path = lfs.currentdir() .. "/" .. path
    end
    abs_path = abs_path:gsub("/+", "/"):gsub("/$", "")

    local relative = abs_path:sub(#root + 2)
    if relative ~= "STATUS.md" then
        local first = relative:match("^([^/]+)")
        if not first or not LANGUAGES[first] then
            error("artifact is outside a language directory")
        end
    end

    state.ausstehende_veroeffentlichungen = state.ausstehende_veroeffentlichungen or {}
    state.ausstehende_veroeffentlichungen[relative] = sha256_hex(read_file(abs_path))
end

local function publish_pending(root, state, save, token, opts)
    opts = opts or {}
    local opener = opts.opener or function(url_str, headers)
        local body = http_request(url_str, headers, "GET")
        return body
    end
    local sync = opts.sync

    flush_observer_outbox(state, save)

    local pending = state.ausstehende_veroeffentlichungen or {}
    state.ausstehende_veroeffentlichungen = pending
    if type(pending) ~= "table" then error("invalid publication queue") end

    local has_uncertain = state.observer_uncertain_publications and next(state.observer_uncertain_publications)
    if not next(pending) and not sync and not has_uncertain then return true end

    if not token or token:match("^%s*$") then return false end

    root = root:match("^(.+)/$") or root
    local headers = {
        Authorization = "Bearer " .. token:match("^%s*(.-)%s*$"),
        Accept = "application/vnd.github+json",
        ["X-GitHub-Api-Version"] = "2022-11-28",
        ["User-Agent"] = "abstractions-manager"
    }

    reconcile_uncertain(state, save, headers, opener)

    local success = true
    local entries = {}
    for k, v in pairs(pending) do table.insert(entries, {k, v}) end
    table.sort(entries, function(a, b)
        local a_status = a[1] == "STATUS.md" and 0 or 1
        local b_status = b[1] == "STATUS.md" and 0 or 1
        if a_status ~= b_status then return a_status < b_status end
        return a[1] < b[1]
    end)

    local synced = false

    for _, entry in ipairs(entries) do
        local name, expected = entry[1], entry[2]
        local ok, err = pcall(function()
            local path = root .. "/" .. name
            if is_symlink(path) then error("invalid queued path") end

            local abs_path = path
            local rel = abs_path:sub(#root + 2)
            if rel ~= name then error("invalid queued path") end

            local data = read_file(path)
            if sha256_hex(data) ~= expected then error("queued artifact changed") end

            if name == "STATUS.md" and sync then
                if not success then error("artifact publication incomplete") end
                local revision, counts = sync(root)
                synced = true
                update_status_counts(path, revision, counts)
                data = read_file(path)
                expected = sha256_hex(data)
                pending[name] = expected
                save(state)
            end

            local function lookup(remote_name)
                local endpoint = "https://api.github.com/repos/KikiKari/OpenClaw/contents/" .. url.escape(remote_name)
                local request_url = endpoint .. "?ref=gateway1-abstractions"
                local ok, body = pcall(opener, request_url, headers)
                if ok then return endpoint, json_decode(body) end
                if body.code == 404 then return endpoint, nil end
                error(body)
            end

            local function same(existing)
                return existing and existing.encoding == "base64" and
                       base64_decode(existing.content or "") == data
            end

            local endpoint, existing = lookup(name)

            if name == "STATUS.md" and existing and not same(existing) then
                local sha = existing.sha
                if not sha or sha == "" then error("missing remote status version") end
                local body = json_encode({
                    message = "Update abstraction status",
                    branch = "gateway1-abstractions",
                    content = base64_encode(data),
                    sha = sha
                })
                mark_uncertain(name, expected, state, save)
                local receipt_body = http_request(endpoint, headers, "PUT", body)
                local receipt = json_decode(receipt_body)
                remember_publication(receipt, state, save)
                clear_uncertain(name, state, save)
            elseif existing and not same(existing) then
                local candidate = name
                local stem, ext = candidate:match("(.+)%.(.+)$")
                if not stem then stem, ext = candidate, "" end
                local alternate = (candidate:match("(.+)/") or "") .. stem .. "_" .. expected:sub(1, 12) .. (ext ~= "" and "." .. ext or "")
                endpoint, existing = lookup(alternate)
                if existing and not same(existing) then
                    error("remote artifact conflict")
                end
                name = alternate
            end

            if not existing then
                local published_name = endpoint:match("/contents/(.+)$") or name
                published_name = url.unescape(published_name)
                local body = json_encode({
                    message = "Publish script abstraction",
                    branch = "gateway1-abstractions",
                    content = base64_encode(data)
                })
                mark_uncertain(published_name, expected, state, save)
                local receipt_body = http_request(endpoint, headers, "PUT", body)
                local receipt = json_decode(receipt_body)
                remember_publication(receipt, state, save)
                clear_uncertain(published_name, state, save)
            end

            pending[entry[1]] = nil
            save(state)
        end)
        if not ok then success = false end
    end

    if sync and not synced then
        local ok, err = pcall(sync, root)
        if not ok then success = false end
    end

    return success
end

return {
    LANGUAGES = LANGUAGES,
    flush_observer_outbox = flush_observer_outbox,
    remember_publication = remember_publication,
    reconcile_uncertain = reconcile_uncertain,
    mark_uncertain = mark_uncertain,
    clear_uncertain = clear_uncertain,
    synchronize_checkout = synchronize_checkout,
    update_status_counts = update_status_counts,
    queue_artifact = queue_artifact,
    publish_pending = publish_pending
}
