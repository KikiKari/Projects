// abstraction-provenance: {"artifact_sha256": "e4d2cda5985e5cd243da743163b527fec51f3909028a722c0bafe240ed2c80db", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "go"}
// process-pond-textures.py — portiert nach go
// Quelle: python, Onboarding@main:scripts/process-pond-textures.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Chroma-key pond textures to add a clean alpha channel.
//
// The leaf/blossom source webps ship on solid backgrounds (dark green or white)
// rather than transparency, so `alphaTest` clipping in three.js has nothing to
// key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
// to the real silhouette.

package main

import (
	"fmt"
	"image"
	"image/color"
	"image/png"
	"math"
	"os"
	"path/filepath"

	"github.com/chai2010/webp"
	"golang.org/x/image/draw"
)

const (
	BASE = "public/media/pond"
	OUT  = "public/media/pond/processed"
)

func main() {
	os.MkdirAll(OUT, 0755)

	// Lily pads
	keyOut(filepath.Join(BASE, "blaetter/12130585.webp"), filepath.Join(OUT, "leaf-a.png"), "green", 2.0)
	keyOut(filepath.Join(BASE, "blaetter/48178242.webp"), filepath.Join(OUT, "leaf-b.png"), "white", 2.0)

	// Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
	keyOut(filepath.Join(BASE, "blueten/78370994.webp"), filepath.Join(OUT, "blossom-a.png"), "white", 3.0)
	keyOut(filepath.Join(BASE, "blueten/70017289.webp"), filepath.Join(OUT, "blossom-b.png"), "white", 3.0)

	fmt.Println("done")
}

func keyOut(path, out, mode string, feather float64) {
	file, err := os.Open(path)
	if err != nil {
		panic(err)
	}
	defer file.Close()

	img, err := webp.Decode(file)
	if err != nil {
		panic(err)
	}

	bounds := img.Bounds()
	width := bounds.Dx()
	height := bounds.Dy()

	// Create an alpha channel
	alpha := image.NewAlpha(bounds)

	for y := 0; y < height; y++ {
		for x := 0; x < width; x++ {
			r, g, b, _ := img.At(bounds.Min.X+x, bounds.Min.Y+y).RGBA()
			r8 := uint8(r >> 8)
			g8 := uint8(g >> 8)
			b8 := uint8(b >> 8)

			var alphaValue uint8

			if mode == "green" {
				// Dark-green background: low overall brightness AND green-dominant-but-dark.
				// Foreground leaf is much brighter / lighter green.
				lum := float64(r8+g8+b8) / 3.0
				// background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
				if lum < 40.0 {
					alphaValue = 0
				} else {
					alphaValue = 255
				}
			} else if mode == "white" {
				// White background: near-white, low saturation.
				mn := minUint8(minUint8(r8, g8), b8)
				mx := maxUint8(maxUint8(r8, g8), b8)
				// background: bright and low chroma
				if mn > 218 && (mx-mn) < 28 {
					alphaValue = 0
				} else {
					alphaValue = 255
				}
			} else {
				panic(fmt.Sprintf("Unknown mode: %s", mode))
			}

			alpha.SetAlpha(bounds.Min.X+x, bounds.Min.Y+y, color.Alpha{A: alphaValue})
		}
	}

	// Apply Gaussian blur for feathering
	featheredAlpha := applyGaussianBlur(alpha, feather)

	// Create RGBA image
	rgba := image.NewRGBA(bounds)
	draw.Draw(rgba, bounds, img, bounds.Min, draw.Src)
	draw.DrawMask(rgba, bounds, rgba, bounds.Min, featheredAlpha, bounds.Min, draw.Src)

	// Get bounding box
	minX, minY, maxX, maxY := getBoundingBox(featheredAlpha)
	if minX < maxX && minY < maxY {
		croppedBounds := image.Rect(minX, minY, maxX, maxY)
		croppedImg := image.NewRGBA(croppedBounds)
		draw.Draw(croppedImg, croppedBounds, rgba, image.Point{minX, minY}, draw.Src)

		outFile, err := os.Create(out)
		if err != nil {
			panic(err)
		}
		defer outFile.Close()

		err = png.Encode(outFile, croppedImg)
		if err != nil {
			panic(err)
		}
		fmt.Printf("%s -> %s %dx%d (%s)\n", filepath.Base(path), filepath.Base(out), croppedBounds.Dx(), croppedBounds.Dy(), mode)
	}
}

func minUint8(a, b uint8) uint8 {
	if a < b {
		return a
	}
	return b
}

func maxUint8(a, b uint8) uint8 {
	if a > b {
		return a
	}
	return b
}

func applyGaussianBlur(src *image.Alpha, sigma float64) *image.Alpha {
	bounds := src.Bounds()
	width := bounds.Dx()
	height := bounds.Dy()
	blurred := image.NewAlpha(bounds)

	kernelSize := int(math.Ceil(sigma*3))*2 + 1
	kernel := make([]float64, kernelSize)
	sum := 0.0
	halfSize := kernelSize / 2

	for i := 0; i < kernelSize; i++ {
		x := float64(i - halfSize)
		val := math.Exp(-(x * x) / (2 * sigma * sigma))
		kernel[i] = val
		sum += val
	}

	for i := range kernel {
		kernel[i] /= sum
	}

	temp := make([][]uint8, height)
	for i := range temp {
		temp[i] = make([]uint8, width)
	}

	// Horizontal pass
	for y := 0; y < height; y++ {
		for x := 0; x < width; x++ {
			var val float64
			for k := 0; k < kernelSize; k++ {
				ix := x + k - halfSize
				if ix >= 0 && ix < width {
					val += float64(src.AlphaAt(bounds.Min.X+ix, bounds.Min.Y+y).A) * kernel[k]
				}
			}
			temp[y][x] = uint8(val)
		}
	}

	// Vertical pass
	for y := 0; y < height; y++ {
		for x := 0; x < width; x++ {
			var val float64
			for k := 0; k < kernelSize; k++ {
				iy := y + k - halfSize
				if iy >= 0 && iy < height {
					val += float64(temp[iy][x]) * kernel[k]
				}
			}
			blurred.SetAlpha(bounds.Min.X+x, bounds.Min.Y+y, color.Alpha{A: uint8(val)})
		}
	}

	return blurred
}

func getBoundingBox(alpha *image.Alpha) (minX, minY, maxX, maxY int) {
	bounds := alpha.Bounds()
	minX = bounds.Max.X
	minY = bounds.Max.Y
	maxX = bounds.Min.X
	maxY = bounds.Min.Y

	for y := bounds.Min.Y; y < bounds.Max.Y; y++ {
		for x := bounds.Min.X; x < bounds.Max.X; x++ {
			a := alpha.AlphaAt(x, y).A
			if a > 0 {
				if x < minX {
					minX = x
				}
				if x > maxX {
					maxX = x
				}
				if y < minY {
					minY = y
				}
				if y > maxY {
					maxY = y
				}
			}
		}
	}

	return minX, minY, maxX + 1, maxY + 1
}
