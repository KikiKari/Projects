#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "d91a04eefc2268fdabd8df767e1c7496578161e1c2253103dc8d78413d349a44", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "ruby"}
# process-pond-textures.py — portiert nach ruby
# Quelle: python, Onboarding@main:scripts/process-pond-textures.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Chroma-key pond textures to add a clean alpha channel.
#
# The leaf/blossom source webps ship on solid backgrounds (dark green or white)
# rather than transparency, so `alphaTest` clipping in three.js has nothing to
# key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
# to the real silhouette.

require 'rmagick'
require 'fileutils'

BASE = "public/media/pond"
OUT = "public/media/pond/processed"

FileUtils.mkdir_p(OUT)

def key_out(path, out, mode, feather: 2.0)
  im = Magick::Image.read(path).first
  im = im.quantize(256, Magick::RGBColorspace).to_rgb
  
  # Convert to float arrays for processing
  pixels = []
      im.each_pixel do |pixel, col, row|
        r = pixel.red / 256.0
        g = pixel.green / 256.0
        b = pixel.blue / 256.0
        pixels << [r, g, b]
      end
      
      width = im.columns
      height = im.rows
      
      # Reshape into 2D arrays
      r_array = Array.new(height) { Array.new(width) }
      g_array = Array.new(height) { Array.new(width) }
      b_array = Array.new(height) { Array.new(width) }
      
      pixels.each_with_index do |(r, g, b), i|
        row = i / width
        col = i % width
        r_array[row][col] = r
        g_array[row][col] = g
        b_array[row][col] = b
      end
      
      # Calculate luminance and create alpha mask
      alpha_array = Array.new(height) { Array.new(width, 0) }
      
      if mode == "green"
        # Dark-green background: low overall brightness AND green-dominant-but-dark.
        # Foreground leaf is much brighter / lighter green.
        (0...height).each do |row|
          (0...width).each do |col|
            r = r_array[row][col]
            g = g_array[row][col]
            b = b_array[row][col]
            lum = (r + g + b) / 3.0
            # background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
            bg = lum < 40.0
            alpha_array[row][col] = bg ? 0 : 255
          end
        end
      elsif mode == "white"
        # White background: near-white, low saturation.
        (0...height).each do |row|
          (0...width).each do |col|
            r = r_array[row][col]
            g = g_array[row][col]
            b = b_array[row][col]
            mn = [r, g, b].min
            mx = [r, g, b].max
            # background: bright and low chroma
            white = (mn > 218.0) && ((mx - mn) < 28.0)
            alpha_array[row][col] = white ? 0 : 255
          end
        end
      else
        raise ArgumentError, mode
      end
      
      # Create alpha image
      alpha_img = Magick::Image.new(width, height)
      alpha_pixels = []
      
      (0...height).each do |row|
        (0...width).each do |col|
          alpha_pixels << Magick::Pixel.new(alpha_array[row][col] * 256)
        end
      end
      
      alpha_img.store_pixels(0, 0, width, height, alpha_pixels)
      
      # Apply Gaussian blur for feathering
      alpha_img = alpha_img.blur_image(0, feather)
      
      # Combine original image with alpha channel
      rgba = im.copy
      rgba.matte = true
      
      # Set alpha channel
      alpha_img.sync_profiles
      rgba.composite!(alpha_img, 0, 0, Magick::CopyOpacityCompositeOp)
      
      # Crop to content bounds
      bbox = alpha_img.bounding_box
      if bbox
        rgba = rgba.crop(bbox.x, bbox.y, bbox.width, bbox.height)
      end
      
      rgba.write(out)
      puts "#{File.basename(path)} -> #{File.basename(out)} #{rgba.columns}x#{rgba.rows} (#{mode})"
    end
    
    # Lily pads
    key_out("#{BASE}/blaetter/12130585.webp", "#{OUT}/leaf-a.png", "green")
    key_out("#{BASE}/blaetter/48178242.webp", "#{OUT}/leaf-b.png", "white")
    
    # Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
    key_out("#{BASE}/blueten/78370994.webp", "#{OUT}/blossom-a.png", "white", feather: 3.0)
    key_out("#{BASE}/blueten/70017289.webp", "#{OUT}/blossom-b.png", "white", feather: 3.0)
    
    puts "done"
