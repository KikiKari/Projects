#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "07373d6ceb3bd7abb2f5a4f1c21844a7e2668ab8ec85c09c06542891429dd8d5", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "javascript"}
// process-pond-textures.py — portiert nach javascript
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

const fs = require('fs');
const path = require('path');
const { createCanvas, loadImage, Image } = require('canvas');

const BASE = "public/media/pond";
const OUT = "public/media/pond/processed";

// Create output directory
fs.mkdirSync(OUT, { recursive: true });

function clamp(value, min, max) {
    return Math.min(Math.max(value, min), max);
}

async function keyOut(filePath, outPath, mode, feather = 2.0) {
    const img = await loadImage(filePath);
    const canvas = createCanvas(img.width, img.height);
    const ctx = canvas.getContext('2d');
    ctx.drawImage(img, 0, 0);

    const imageData = ctx.getImageData(0, 0, canvas.width, canvas.height);
    const data = imageData.data;

    const alphaChannel = new Uint8Array(canvas.width * canvas.height);

    if (mode === "green") {
        // Dark-green background: low overall brightness AND green-dominant-but-dark.
        // Foreground leaf is much brighter / lighter green.
        for (let i = 0; i < data.length; i += 4) {
            const r = data[i];
            const g = data[i + 1];
            const b = data[i + 2];
            const lum = (r + g + b) / 3.0;
            
            // background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
            const isBackground = lum < 40.0;
            alphaChannel[i / 4] = isBackground ? 0 : 255;
        }
    } else if (mode === "white") {
        // White background: near-white, low saturation.
        for (let i = 0; i < data.length; i += 4) {
            const r = data[i];
            const g = data[i + 1];
            const b = data[i + 2];
            const mn = Math.min(r, g, b);
            const mx = Math.max(r, g, b);
            
            // background: bright and low chroma
            const isWhite = (mn > 218.0) && ((mx - mn) < 28.0);
            alphaChannel[i / 4] = isWhite ? 0 : 255;
        }
    } else {
        throw new Error(mode);
    }

    // Apply feathering using a second canvas for Gaussian blur
    const alphaCanvas = createCanvas(canvas.width, canvas.height);
    const alphaCtx = alphaCanvas.getContext('2d');
    const alphaImageData = alphaCtx.createImageData(canvas.width, canvas.height);

    for (let i = 0; i < alphaChannel.length; i++) {
        alphaImageData.data[i * 4] = alphaChannel[i];
        alphaImageData.data[i * 4 + 1] = alphaChannel[i];
        alphaImageData.data[i * 4 + 2] = alphaChannel[i];
        alphaImageData.data[i * 4 + 3] = alphaChannel[i];
    }

    alphaCtx.putImageData(alphaImageData, 0, 0);

    // Create a new canvas for blurred alpha
    const blurCanvas = createCanvas(canvas.width, canvas.height);
    const blurCtx = blurCanvas.getContext('2d');
    
    // Apply blur effect manually since we can't use CSS filter directly
    // This is a simplified blur implementation
    blurCtx.filter = `blur(${feather}px)`;
    blurCtx.drawImage(alphaCanvas, 0, 0);
    
    // Get blurred image data
    const blurredImageData = blurCtx.getImageData(0, 0, blurCanvas.width, blurCanvas.height);
    
    // Update original image with alpha channel
    for (let i = 0; i < data.length; i += 4) {
        const alphaIndex = i / 4;
        // Use blurred alpha value but convert back to 0-255 range properly
        const blurredAlpha = blurredImageData.data[alphaIndex * 4]; // Use red channel which mirrors the grayscale
        data[i + 3] = blurredAlpha;
    }

    ctx.putImageData(imageData, 0, 0);

    // For cropping, we need to find bounding box
    let minX = canvas.width, minY = canvas.height, maxX = 0, maxY = 0;
    
    for (let y = 0; y < canvas.height; y++) {
        for (let x = 0; x < canvas.width; x++) {
            const idx = (y * canvas.width + x) * 4;
            if (data[idx + 3] > 0) { // If pixel has alpha
                minX = Math.min(minX, x);
                minY = Math.min(minY, y);
                maxX = Math.max(maxX, x);
                maxY = Math.max(maxY, y);
            }
        }
    }

    // Crop image if bounding box found
    if (minX <= maxX && minY <= maxY) {
        const width = maxX - minX + 1;
        const height = maxY - minY + 1;
        
        const croppedCanvas = createCanvas(width, height);
        const croppedCtx = croppedCanvas.getContext('2d');
        croppedCtx.drawImage(
            canvas, 
            minX, minY, width, height,
            0, 0, width, height
        );
        
        const buffer = croppedCanvas.toBuffer('image/png');
        fs.writeFileSync(outPath, buffer);
    } else {
        const buffer = canvas.toBuffer('image/png');
        fs.writeFileSync(outPath, buffer);
    }

    console.log(`${path.basename(filePath)} -> ${path.basename(outPath)} (${mode})`);
}

// Process images
(async () => {
    try {
        // Lily pads
        await keyOut(`${BASE}/blaetter/12130585.webp`, `${OUT}/leaf-a.png`, "green");
        await keyOut(`${BASE}/blaetter/48178242.webp`, `${OUT}/leaf-b.png`, "white");

        // Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
        await keyOut(`${BASE}/blueten/78370994.webp`, `${OUT}/blossom-a.png`, "white", 3.0);
        await keyOut(`${BASE}/blueten/70017289.webp`, `${OUT}/blossom-b.png`, "white", 3.0);

        console.log("done");
    } catch (error) {
        console.error(error);
    }
})();
