#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "04d680ea39a56a3e431bb14d918e9542e9324e0706c3c01fa770bb3c5888dcca", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "shell"}
# process-pond-textures.py — portiert nach shell
# Quelle: python, Onboarding@main:scripts/process-pond-textures.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Chroma-key pond textures to add a clean alpha channel.
#
# The leaf/blossom source webps ship on solid backgrounds (dark green or white)
# rather than transparency, so `alphaTest` clipping in three.js has nothing to
# key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
# to the real silhouette.

BASE="public/media/pond"
OUT="$BASE/processed"

mkdir -p "$OUT"

key_out() {
    local path="$1"
    local out="$2"
    local mode="$3"
    local feather="${4:-2}"

    # Create temporary files
    local temp_rgb="$(mktemp).png"
    local temp_alpha="$(mktemp).png"
    local temp_rgba="$(mktemp).png"

    # Convert input to RGB PNG for processing
    ffmpeg -y -i "$path" -vf "format=rgb24" "$temp_rgb" >/dev/null 2>&1

    # Generate alpha mask based on mode
    if [[ "$mode" == "green" ]]; then
        # Dark-green background: low overall brightness AND green-dominant-but-dark.
        # Foreground leaf is much brighter / lighter green.
        ffmpeg -y -i "$temp_rgb" -vf "
            split=3[r][g][b];
            [r]extractplanes=r[vr];
            [g]extractplanes=g[vg];
            [b]extractplanes=b[vb];
            [vr][vg][vb]blend=all_mode=average,hsvkey=key_green_yellow:0.01:0.6:0.01:0.6:0.01:0.6:0.01:0.6[out];
            [out]threshold=40,geq=lum=if(lt(val,40),0,255)" \
            "$temp_alpha" >/dev/null 2>&1
    elif [[ "$mode" == "white" ]]; then
        # White background: near-white, low saturation.
        ffmpeg -y -i "$temp_rgb" -vf "
            format=rgb24,
            split=3[r][g][b];
            [r]extractplanes=r[vr];
            [g]extractplanes=g[vg];
            [b]extractplanes=b[vb];
            [vr][vg][vb]blend=all_mode=min3,min3,
            split=2[mn1][mn2];
            [vr][vg][vb]blend=all_mode=max3,max3,
            split=2[mx1][mx2];
            [mn1][mx1]blend=all_mode=subtract,
            threshold=28,
            negate=1[chroma_mask];
            [mn2]threshold=218[brightness_mask];
            [brightness_mask][chroma_mask]blend=all_mode=multiply,
            geq=lum=if(eq(val,0),0,255)" \
            "$temp_alpha" >/dev/null 2>&1
    else
        echo "Invalid mode: $mode" >&2
        rm -f "$temp_rgb" "$temp_alpha" "$temp_rgba"
        return 1
    fi

    # Apply Gaussian blur to feather the mask edges
    ffmpeg -y -i "$temp_alpha" -vf "gblur=sigma=$feather" "$temp_alpha.tmp" >/dev/null 2>&1
    mv "$temp_alpha.tmp" "$temp_alpha"

    # Combine original image with alpha mask
    ffmpeg -y -i "$temp_rgb" -i "$temp_alpha" -vf "alphamerge" "$temp_rgba" >/dev/null 2>&1

    # Crop to content bounds
    ffmpeg -y -i "$temp_rgba" -vf "cropdetect=limit=0:round=1" -f null - 2>"$temp_rgba.cropinfo" >/dev/null
    local crop_w=$(grep -o 'crop=[0-9]*:[0-9]*:[0-9]*:[0-9]*' "$temp_rgba.cropinfo" | head -n1 | sed -E 's/crop=([0-9]+):.*/\1/')
    local crop_h=$(grep -o 'crop=[0-9]*:[0-9]*:[0-9]*:[0-9]*' "$temp_rgba.cropinfo" | head -n1 | sed -E 's/crop=[0-9]+:([0-9]+):.*/\1/')
    
    if [[ -n "${crop_w:-}" && -n "${crop_h:-}" && "$crop_w" != "0" && "$crop_h" != "0" ]]; then
        ffmpeg -y -i "$temp_rgba" -vf "crop=$crop_w:$crop_h" "$out" >/dev/null 2>&1
    else
        cp "$temp_rgba" "$out"
    fi

    # Get dimensions for output info
    local width=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$out")
    local height=$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$out")
    
    echo "$(basename "$path") -> $(basename "$out") ${width}x${height} ($mode)"

    # Cleanup temp files
    rm -f "$temp_rgb" "$temp_alpha" "$temp_rgba" "$temp_rgba.cropinfo"
}

# Lily pads
key_out "$BASE/blaetter/12130585.webp" "$OUT/leaf-a.png" "green"
key_out "$BASE/blaetter/48178242.webp" "$OUT/leaf-b.png" "white"

# Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
key_out "$BASE/blueten/78370994.webp" "$OUT/blossom-a.png" "white" 3
key_out "$BASE/blueten/70017289.webp" "$OUT/blossom-b.png" "white" 3

echo "done"
