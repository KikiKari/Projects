#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e2fe58921dd886234eedfba1ddc09ef2bb65e0f2a764ad812a91c6505c19980f", "source_sha256": "bc7e0f30ac714c1f6793eb96672997e7a14c287776bdb37fe2b971a4e03ab515", "target_language": "lua"}
-- 1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.c — portiert nach lua
-- Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.c
-- Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

local source_path = arg[0]

local function main()
    if #arg ~= 1 then
        local name = arg[0]:match("[^/\\]+$")
        io.stderr:write(string.format("Aufruf: %s <Ausgabedatei>\n", name))
        return 1
    end

    local source = io.open(source_path, "rb")
    if not source then
        io.stderr:write(string.format("Fehler beim Schreiben der Datei %s\n", arg[1]))
        return 1
    end

    local content = source:read("*a")
    source:close()
    if not content then
        io.stderr:write(string.format("Fehler beim Schreiben der Datei %s\n", arg[1]))
        return 1
    end

    local begin_marker = "/*HTML_PAYLOAD_BEGIN\n"
    local end_marker = "\nHTML_PAYLOAD_END*/"

    local begin_pos = content:find(begin_marker, 1, true)
    if not begin_pos then
        io.stderr:write(string.format("Fehler beim Schreiben der Datei %s\n", arg[1]))
        return 1
    end
    begin_pos = begin_pos + #begin_marker

    local end_pos = content:find(end_marker, begin_pos, true)
    if not end_pos then
        io.stderr:write(string.format("Fehler beim Schreiben der Datei %s\n", arg[1]))
        return 1
    end

    local html = content:sub(begin_pos, end_pos - 1)

    local output = io.open(arg[1], "wb")
    if not output then
        io.stderr:write(string.format("Fehler beim Schreiben der Datei %s\n", arg[1]))
        return 1
    end

    local ok, err = output:write(html)
    output:close()
    if not ok then
        io.stderr:write(string.format("Fehler beim Schreiben der Datei %s\n", arg[1]))
        return 1
    end

    return 0
end

os.exit(main())
