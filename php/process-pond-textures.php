<?php
// abstraction-provenance: {"artifact_sha256": "443d592ad5e95f01175550ca43838d5019e1c08d5b19627805080e06583d38be", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "php"}
// process-pond-textures.py — portiert nach php
// Quelle: python, Onboarding@main:scripts/process-pond-textures.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
/**
 * Chroma-key pond textures to add a clean alpha channel.
 *
 * The leaf/blossom source webps ship on solid backgrounds (dark green or white)
 * rather than transparency, so `alphaTest` clipping in three.js has nothing to
 * key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
 * to the real silhouette.
 */

$BASE = "public/media/pond";
$OUT = "public/media/pond/processed";

if (!file_exists($OUT)) {
    mkdir($OUT, 0777, true);
}

function key_out($path, $out, $mode, $feather = 2.0) {
    // Load image
    $image = imagecreatefromwebp($path);
    $width = imagesx($image);
    $height = imagesy($image);

    // Create arrays for RGB channels
    $r = [];
    $g = [];
    $b = [];

    for ($y = 0; $y < $height; $y++) {
        for ($x = 0; $x < $width; $x++) {
            $rgb = imagecolorat($image, $x, $y);
            $r[$y][$x] = ($rgb >> 16) & 0xFF;
            $g[$y][$x] = ($rgb >> 8) & 0xFF;
            $b[$y][$x] = $rgb & 0xFF;
        }
    }

    // Create alpha channel based on mode
    $alpha = array_fill(0, $height, array_fill(0, $width, 255));

    if ($mode === "green") {
        // Dark-green background: low overall brightness AND green-dominant-but-dark.
        // Foreground leaf is much brighter / lighter green.
        for ($y = 0; $y < $height; $y++) {
            for ($x = 0; $x < $width; $x++) {
                $lum = ($r[$y][$x] + $g[$y][$x] + $b[$y][$x]) / 3.0;
                // background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
                if ($lum < 40.0) {
                    $alpha[$y][$x] = 0;
                } else {
                    $alpha[$y][$x] = 255;
                }
            }
        }
    } elseif ($mode === "white") {
        // White background: near-white, low saturation.
        for ($y = 0; $y < $height; $y++) {
            for ($x = 0; $x < $width; $x++) {
                $mn = min($r[$y][$x], $g[$y][$x], $b[$y][$x]);
                $mx = max($r[$y][$x], $g[$y][$x], $b[$y][$x]);
                // background: bright and low chroma
                if ($mn > 218.0 && ($mx - $mn) < 28.0) {
                    $alpha[$y][$x] = 0;
                } else {
                    $alpha[$y][$x] = 255;
                }
            }
        }
    } else {
        throw new Exception("Invalid mode: " . $mode);
    }

    // Create alpha image
    $alphaImage = imagecreatetruecolor($width, $height);
    imagealphablending($alphaImage, false);
    imagesavealpha($alphaImage, true);

    for ($y = 0; $y < $height; $y++) {
        for ($x = 0; $x < $width; $x++) {
            $gray = $alpha[$y][$x];
            $color = imagecolorallocate($alphaImage, $gray, $gray, $gray);
            imagesetpixel($alphaImage, $x, $y, $color);
        }
    }

    // Apply Gaussian blur for feathering
    if ($feather > 0) {
        imagefilter($alphaImage, IMG_FILTER_GAUSSIAN_BLUR);
    }

    // Create final RGBA image
    $rgba = imagecreatetruecolor($width, $height);
    imagealphablending($rgba, false);
    imagesavealpha($rgba, true);

    // Copy original image to RGBA
    imagecopy($rgba, $image, 0, 0, 0, 0, $width, $height);

    // Apply alpha channel
    for ($y = 0; $y < $height; $y++) {
        for ($x = 0; $x < $width; $x++) {
            $alphaValue = imagecolorat($alphaImage, $x, $y) & 0xFF;
            $originalColor = imagecolorat($rgba, $x, $y);
            $newColor = imagecolorallocatealpha(
                $rgba,
                ($originalColor >> 16) & 0xFF,
                ($originalColor >> 8) & 0xFF,
                $originalColor & 0xFF,
                (127 * (255 - $alphaValue)) / 255
            );
            imagesetpixel($rgba, $x, $y, $newColor);
        }
    }

    // Find bounding box
    $minX = $width;
    $maxX = 0;
    $minY = $height;
    $maxY = 0;

    for ($y = 0; $y < $height; $y++) {
        for ($x = 0; $x < $width; $x++) {
            $alphaValue = imagecolorat($alphaImage, $x, $y) & 0xFF;
            if ($alphaValue > 0) {
                $minX = min($minX, $x);
                $maxX = max($maxX, $x);
                $minY = min($minY, $y);
                $maxY = max($maxY, $y);
            }
        }
    }

    // Crop if bounding box found
    if ($minX <= $maxX && $minY <= $maxY) {
        $cropWidth = $maxX - $minX + 1;
        $cropHeight = $maxY - $minY + 1;
        $cropped = imagecrop($rgba, ['x' => $minX, 'y' => $minY, 'width' => $cropWidth, 'height' => $cropHeight]);
        if ($cropped !== false) {
            $rgba = $cropped;
        }
    }

    // Save result
    imagepng($rgba, $out);
    
    $filename = basename($path);
    $outname = basename($out);
    $size = [imagesx($rgba), imagesy($rgba)];
    echo "$filename -> $outname [" . implode(", ", $size) . "] ($mode)\n";

    imagedestroy($image);
    imagedestroy($alphaImage);
    imagedestroy($rgba);
}

// Lily pads
key_out("$BASE/blaetter/12130585.webp", "$OUT/leaf-a.png", "green");
key_out("$BASE/blaetter/48178242.webp", "$OUT/leaf-b.png", "white");

// Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
key_out("$BASE/blueten/78370994.webp", "$OUT/blossom-a.png", "white", 3.0);
key_out("$BASE/blueten/70017289.webp", "$OUT/blossom-b.png", "white", 3.0);

echo "done\n";
?>
