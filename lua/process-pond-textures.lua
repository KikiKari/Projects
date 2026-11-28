#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "39fd692cb5a836c976c985dc86f24c05d5233b7059ff281fa75c15c0dbf5d311", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "lua"}
-- process-pond-textures.py — portiert nach lua
-- Quelle: python, Onboarding@main:scripts/process-pond-textures.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[ Chroma-key pond textures to add a clean alpha channel.

The leaf/blossom source webps ship on solid backgrounds (dark green or white)
rather than transparency, so `alphaTest` clipping in three.js has nothing to
key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
to the real silhouette.
]]
local magick = require("magick")

local BASE = "public/media/pond"
local OUT = "public/media/pond/processed"

-- Create output directory
local function mkdir_p(path)
    local handle = io.popen("mkdir -p " .. path)
    handle:close()
end

mkdir_p(OUT)

local function key_out(path, out, mode, feather)
    feather = feather or 2.0
    
    -- Load image
    local img = magick.load_image(path)
    img:strip()
    
    -- Get image data
    local width, height = img:get_width(), img:get_height()
    local pixels = img:get_pixels()
    
    -- Create alpha channel
    local alpha_data = {}
    
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            local idx = (y * width + x) * 4
            local r, g, b = pixels[idx], pixels[idx+1], pixels[idx+2]
            
            local alpha = 255
            
            if mode == "green" then
                -- Dark-green background: low overall brightness AND green-dominant-but-dark.
                -- Foreground leaf is much brighter / lighter green.
                local lum = (r + g + b) / 3.0
                -- background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
                if lum < 40.0 then
                    alpha = 0
                end
            elseif mode == "white" then
                -- White background: near-white, low saturation.
                local mn = math.min(math.min(r, g), b)
                local mx = math.max(math.max(r, g), b)
                -- background: bright and low chroma
                if mn > 218.0 and (mx - mn) < 28.0 then
                    alpha = 0
                end
            else
                error("Unknown mode: " .. mode)
            end
            
            table.insert(alpha_data, alpha)
        end
    end
    
    -- Create alpha image
    local alpha_img = magick.load_image(width, height, "I", table.concat(alpha_data, ""))
    
    -- Feather the mask edges to avoid hard aliasing
    alpha_img:blur(feather/2, feather/2)
    
    -- Apply alpha channel to original image
    img:composite(alpha_img, 0, 0, "copyopacity")
    
    -- Trim to content bounds
    img:trim()
    
    -- Save result
    img:write(out)
    
    -- Print info
    local filename_in = path:match("([^/]+)$")
    local filename_out = out:match("([^/]+)$")
    print(string.format("%s -> %s %dx%d (%s)", 
          filename_in, filename_out, img:get_width(), img:get_height(), mode))
    
    img:destroy()
    alpha_img:destroy()
end

-- Lily pads
key_out(BASE .. "/blaetter/12130585.webp", OUT .. "/leaf-a.png", "green")
key_out(BASE .. "/blaetter/48178242.webp", OUT .. "/leaf-b.png", "white")

-- Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
key_out(BASE .. "/blueten/78370994.webp", OUT .. "/blossom-a.png", "white", 3.0)
key_out(BASE .. "/blueten/70017289.webp", OUT .. "/blossom-b.png", "white", 3.0)

print("done")
