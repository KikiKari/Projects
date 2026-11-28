#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "9d756d9ff71d951f2835b1dfe4b14919456bddca6fcc4aa7e4ff988dee901e82", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "tcl"}
# process-pond-textures.py — portiert nach tcl
# Quelle: python, Onboarding@main:scripts/process-pond-textures.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Chroma-key pond textures to add a clean alpha channel.
#
# The leaf/blossom source webps ship on solid backgrounds (dark green or white)
# rather than transparency, so `alphaTest` clipping in three.js has nothing to
# key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
# to the real silhouette.

package require Img
package require math::statistics

set BASE "public/media/pond"
set OUT "public/media/pond/processed"

file mkdir $OUT

proc key_out {path out mode {feather 2.0}} {
    # Load image and convert to RGB
    set img [image create photo -file $path -format webp]
    
    # Get image dimensions
    set width [image width $img]
    set height [image height $img]
    
    # Create arrays for RGB channels
    array set r {}
    array set g {}
    array set b {}
    
    # Extract RGB data pixel by pixel
    for {set y 0} {$y < $height} {incr y} {
        for {set x 0} {$x < $width} {incr x} {
            set pixel [$img get $x $y]
            lassign $pixel r($x,$y) g($x,$y) b($x,$y)
        }
    }
    
    # Create alpha array
    array set alpha {}
    
    if {$mode eq "green"} {
        # Dark-green background: low overall brightness AND green-dominant-but-dark.
        # Foreground leaf is much brighter / lighter green.
        for {set y 0} {$y < $height} {incr y} {
            for {set x 0} {$x < $width} {incr x} {
                set lum [expr {double($r($x,$y) + $g($x,$y) + $b($x,$y)) / 3.0}]
                # background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
                if {$lum < 40.0} {
                    set alpha($x,$y) 0
                } else {
                    set alpha($x,$y) 255
                }
            }
        }
    } elseif {$mode eq "white"} {
        # White background: near-white, low saturation.
        for {set y 0} {$y < $height} {incr y} {
            for {set x 0} {$x < $width} {incr x} {
                set mn [expr {min(min($r($x,$y), $g($x,$y)), $b($x,$y))}]
                set mx [expr {max(max($r($x,$y), $g($x,$y)), $b($x,$y))}]
                # background: bright and low chroma
                if {$mn > 218.0 && ($mx - $mn) < 28.0} {
                    set alpha($x,$y) 0
                } else {
                    set alpha($x,$y) 255
                }
            }
        }
    } else {
        error "Invalid mode: $mode"
    }
    
    # Apply feathering using Gaussian blur on alpha channel
    # Create temporary image for alpha processing
    set alphaImg [image create photo -width $width -height $height]
    
    # Fill alpha image
    for {set y 0} {$y < $height} {incr y} {
        for {set x 0} {$x < $width} {incr x} {
            set val $alpha($x,$y)
            $alphaImg put [format "#%02x%02x%02x" $val $val $val] -to $x $y
        }
    }
    
    # Apply Gaussian blur for feathering
    if {$feather > 0} {
        set blurredAlphaImg [image create photo -width $width -height $height]
        # Simple box blur approximation since we don't have advanced filters
        # This is a simplified approach - not exactly equivalent to Gaussian blur
        for {set y 0} {$y < $height} {incr y} {
            for {set x 0} {$x < $width} {incr x} {
                set sum 0
                set count 0
                for {set dy -[expr {int($feather)}]} {$dy <= [expr {int($feather)}]} {incr dy} {
                    for {set dx -[expr {int($feather)}]} {$dx <= [expr {int($feather)}]} {incr dx} {
                        set nx [expr {$x + $dx}]
                        set ny [expr {$y + $dy}]
                        if {$nx >= 0 && $nx < $width && $ny >= 0 && $ny < $height} {
                            lassign [$alphaImg get $nx $ny] gray
                            incr sum $gray
                            incr count
                        }
                    }
                }
                if {$count > 0} {
                    set avg [expr {$sum / $count}]
                    $blurredAlphaImg put [format "#%02x%02x%02x" $avg $avg $avg] -to $x $y
                } else {
                    lassign [$alphaImg get $x $y] gray
                    $blurredAlphaImg put [format "#%02x%02x%02x" $gray $gray $gray] -to $x $y
                }
            }
        }
        set alphaImg $blurredAlphaImg
    }
    
    # Create output RGBA image
    set rgbaImg [image create photo -width $width -height $height]
    
    # Combine original image with alpha channel
    for {set y 0} {$y < $height} {incr y} {
        for {set x 0} {$x < $width} {incr x} {
            lassign [$img get $x $y] red green blue
            lassign [$alphaImg get $x $y] alphaVal
            $rgbaImg put [format "#%02x%02x%02x%02x" $red $green $blue $alphaVal] -to $x $y
        }
    }
    
    # Find bounding box (simplified approach)
    set min_x $width
    set max_x 0
    set min_y $height
    set max_y 0
    
    for {set y 0} {$y < $height} {incr y} {
        for {set x 0} {$x < $width} {incr x} {
            lassign [$alphaImg get $x $y] alphaVal
            if {$alphaVal > 10} {  ;# Threshold for considering non-transparent
                if {$x < $min_x} {set min_x $x}
                if {$x > $max_x} {set max_x $x}
                if {$y < $min_y} {set min_y $y}
                if {$y > $max_y} {set max_y $y}
            }
        }
    }
    
    # Crop if bbox found
    if {$min_x < $max_x && $min_y < $max_y} {
        set croppedImg [image create photo -width [expr {$max_x - $min_x + 1}] -height [expr {$max_y - $min_y + 1}]]
        $croppedImg copy $rgbaImg -from $min_x $min_y [expr {$max_x + 1}] [expr {$max_y + 1}]
        $croppedImg write $out -format png
        puts "[file tail $path] -> [file tail $out] ([expr {$max_x - $min_x + 1}]x[expr {$max_y - $min_y + 1}]) ($mode)"
    } else {
        $rgbaImg write $out -format png
        puts "[file tail $path] -> [file tail $out] (${width}x${height}) ($mode)"
    }
}

# Lily pads
key_out "$BASE/blaetter/12130585.webp" "$OUT/leaf-a.png" "green"
key_out "$BASE/blaetter/48178242.webp" "$OUT/leaf-b.png" "white"

# Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
key_out "$BASE/blueten/78370994.webp" "$OUT/blossom-a.png" "white" 3.0
key_out "$BASE/blueten/70017289.webp" "$OUT/blossom-b.png" "white" 3.0

puts "done"
