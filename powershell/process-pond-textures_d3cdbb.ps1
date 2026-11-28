#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "0f714af59b1c265eb386e6577f5d78689f77680fec03f767f8a5d08254951952", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "powershell"}
# process-pond-textures.py — portiert nach powershell
# Quelle: python, Onboarding@main:scripts/process-pond-textures.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Chroma-key pond textures to add a clean alpha channel.

.DESCRIPTION
The leaf/blossom source webps ship on solid backgrounds (dark green or white)
rather than transparency, so `alphaTest` clipping in three.js has nothing to
key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
to the real silhouette.
#>

Add-Type -AssemblyName System.Drawing

$BASE = "public/media/pond"
$OUT = "$BASE/processed"

if (!(Test-Path $OUT)) {
    New-Item -ItemType Directory -Path $OUT | Out-Null
}

function ConvertTo-GrayscaleBitmap {
    param(
        [System.Drawing.Bitmap]$bitmap
    )
    
    $grayBitmap = New-Object System.Drawing.Bitmap($bitmap.Width, $bitmap.Height)
    for ($y = 0; $y -lt $bitmap.Height; $y++) {
        for ($x = 0; $x -lt $bitmap.Width; $x++) {
            $pixel = $bitmap.GetPixel($x, $y)
            $grayValue = [System.Math]::Round(($pixel.R + $pixel.G + $pixel.B) / 3.0)
            $grayBitmap.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($grayValue, $grayValue, $grayValue))
        }
    }
    return $grayBitmap
}

function Apply-GaussianBlur {
    param(
        [System.Drawing.Bitmap]$bitmap,
        [float]$radius
    )
    
    # Simple box blur implementation as approximation
    $blurred = New-Object System.Drawing.Bitmap($bitmap.Width, $bitmap.Height)
    $kernelSize = [Math]::Max(1, [Math]::Floor($radius))
    
    for ($y = 0; $y -lt $bitmap.Height; $y++) {
        for ($x = 0; $x -lt $bitmap.Width; $x++) {
            $sumR = 0
            $count = 0
            
            for ($ky = [Math]::Max(0, $y - $kernelSize); $ky -le [Math]::Min($bitmap.Height - 1, $y + $kernelSize); $ky++) {
                for ($kx = [Math]::Max(0, $x - $kernelSize); $kx -le [Math]::Min($bitmap.Width - 1, $x + $kernelSize); $kx++) {
                    $pixel = $bitmap.GetPixel($kx, $ky)
                    $sumR += $pixel.R
                    $count++
                }
            }
            
            if ($count -gt 0) {
                $avg = [Math]::Round($sumR / $count)
                $blurred.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($avg, $avg, $avg))
            } else {
                $original = $bitmap.GetPixel($x, $y)
                $blurred.SetPixel($x, $y, $original)
            }
        }
    }
    
    return $blurred
}

function Key-Out {
    param(
        [string]$path,
        [string]$out,
        [string]$mode,
        [float]$feather = 2.0
    )
    
    $im = [System.Drawing.Bitmap]::FromFile($path)
    $width = $im.Width
    $height = $im.Height
    
    # Create alpha channel array
    $alphaArray = New-Object byte[][] $height
    for ($i = 0; $i -lt $height; $i++) {
        $alphaArray[$i] = New-Object byte[] $width
    }
    
    if ($mode -eq "green") {
        # Dark-green background: low overall brightness AND green-dominant-but-dark.
        # Foreground leaf is much brighter / lighter green.
        for ($y = 0; $y -lt $height; $y++) {
            for ($x = 0; $x -lt $width; $x++) {
                $pixel = $im.GetPixel($x, $y)
                $lum = ($pixel.R + $pixel.G + $pixel.B) / 3.0
                
                # background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
                if ($lum -lt 40.0) {
                    $alphaArray[$y][$x] = 0
                } else {
                    $alphaArray[$y][$x] = 255
                }
            }
        }
    } elseif ($mode -eq "white") {
        # White background: near-white, low saturation.
        for ($y = 0; $y -lt $height; $y++) {
            for ($x = 0; $x -lt $width; $x++) {
                $pixel = $im.GetPixel($x, $y)
                $mn = [Math]::Min([Math]::Min($pixel.R, $pixel.G), $pixel.B)
                $mx = [Math]::Max([Math]::Max($pixel.R, $pixel.G), $pixel.B)
                
                # background: bright and low chroma
                if (($mn -gt 218.0) -and (($mx - $mn) -lt 28.0)) {
                    $alphaArray[$y][$x] = 0
                } else {
                    $alphaArray[$y][$x] = 255
                }
            }
        }
    } else {
        throw "Invalid mode: $mode"
    }
    
    # Create alpha bitmap from array
    $a_bmp = New-Object System.Drawing.Bitmap($width, $height)
    for ($y = 0; $y -lt $height; $y++) {
        for ($x = 0; $x -lt $width; $x++) {
            $value = $alphaArray[$y][$x]
            $a_bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($value, $value, $value))
        }
    }
    
    # Feather the mask edges to avoid hard aliasing.
    $a_bmp = Apply-GaussianBlur -bitmap $a_bmp -radius $feather
    
    # Create RGBA image by combining original with alpha
    $rgba = New-Object System.Drawing.Bitmap($width, $height)
    for ($y = 0; $y -lt $height; $y++) {
        for ($x = 0; $x -lt $width; $x++) {
            $originalPixel = $im.GetPixel($x, $y)
            $alphaPixel = $a_bmp.GetPixel($x, $y)
            $rgba.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($alphaPixel.R, $originalPixel.R, $originalPixel.G, $originalPixel.B))
        }
    }
    
    # Find bounding box
    $minX = $width
    $maxX = 0
    $minY = $height
    $maxY = 0
    
    for ($y = 0; $y -lt $height; $y++) {
        for ($x = 0; $x -lt $width; $x++) {
            $alphaValue = $a_bmp.GetPixel($x, $y).R
            if ($alphaValue -gt 0) {
                if ($x -lt $minX) { $minX = $x }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    
    # Crop if we found content
    if ($minX -lt $maxX -and $minY -lt $maxY) {
        $cropRect = New-Object System.Drawing.Rectangle($minX, $minY, ($maxX - $minX + 1), ($maxY - $minY + 1))
        $cropped = $rgba.Clone($cropRect, $rgba.PixelFormat)
        $cropped.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
    } else {
        $rgba.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    
    Write-Host "$([System.IO.Path]::GetFileName($path)) -> $([System.IO.Path]::GetFileName($out)) ($($rgba.Width)x$($rgba.Height)) ($mode)"
    
    # Cleanup
    $im.Dispose()
    $a_bmp.Dispose()
    $rgba.Dispose()
    if (Test-Path variable:cropped) {
        $cropped.Dispose()
    }
}

# Lily pads
Key-Out -path "$BASE/blaetter/12130585.webp" -out "$OUT/leaf-a.png" -mode "green"
Key-Out -path "$BASE/blaetter/48178242.webp" -out "$OUT/leaf-b.png" -mode "white"

# Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
Key-Out -path "$BASE/blueten/78370994.webp" -out "$OUT/blossom-a.png" -mode "white" -feather 3.0
Key-Out -path "$BASE/blueten/70017289.webp" -out "$OUT/blossom-b.png" -mode "white" -feather 3.0

Write-Host "done"
