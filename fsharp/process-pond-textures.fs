// abstraction-provenance: {"artifact_sha256": "af687b8c8bf20eca5c3cdca2213f06b701a96b28878c2dabce4cc99996686454", "source_sha256": "d3cdbbce0dcdb8c5bd1eb13286a0297d8783368acbf6061af1fcdc3f65ae4cf6", "target_language": "fsharp"}
// process-pond-textures.py — portiert nach fsharp
// Quelle: python, Onboarding@main:scripts/process-pond-textures.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open SixLabors.ImageSharp
open SixLabors.ImageSharp.Processing
open SixLabors.ImageSharp.PixelFormats

/// Chroma-key pond textures to add a clean alpha channel.
///
/// The leaf/blossom source webps ship on solid backgrounds (dark green or white)
/// rather than transparency, so `alphaTest` clipping in three.js has nothing to
/// key on. This produces RGBA PNGs with a soft alpha mask so the R3F planes clip
/// to the real silhouette.

let BASE = "public/media/pond"
let OUT = "public/media/pond/processed"

Directory.CreateDirectory(OUT) |> ignore

let key_out path outPath mode feather =
    use image = Image.Load<Rgb24>(path)
    let width, height = image.Width, image.Height
    
    // Create alpha channel
    let alphaData = Array.zeroCreate<byte> (width * height)
    
    match mode with
    | "green" ->
        image.ProcessPixelRows(fun pixelAccessor ->
            for y in 0 .. height - 1 do
                let pixelRow = pixelAccessor.GetRowSpan(y)
                for x in 0 .. pixelRow.Length - 1 do
                    let pixel = pixelRow.[x]
                    let idx = y * width + x
                    let r, g, b = float pixel.R, float pixel.G, float pixel.B
                    let lum = (r + g + b) / 3.0
                    // background pixels: very dark (lum < ~35) — the bg is ~(3,50,0)=17
                    if lum < 40.0 then
                        alphaData.[idx] <- 0uy
                    else
                        alphaData.[idx] <- 255uy
        )
    | "white" ->
        image.ProcessPixelRows(fun pixelAccessor ->
            for y in 0 .. height - 1 do
                let pixelRow = pixelAccessor.GetRowSpan(y)
                for x in 0 .. pixelRow.Length - 1 do
                    let pixel = pixelRow.[x]
                    let idx = y * width + x
                    let r, g, b = float pixel.R, float pixel.G, float pixel.B
                    let mn = min (min r g) b
                    let mx = max (max r g) b
                    // background: bright and low chroma
                    if mn > 218.0 && (mx - mn) < 28.0 then
                        alphaData.[idx] <- 0uy
                    else
                        alphaData.[idx] <- 255uy
        )
    | _ -> failwith mode
    
    // Create alpha image and apply blur
    use alphaImage = Image.WrapMemory(alphaData, width, height)
    alphaImage.Mutate(fun x -> x.GaussianBlur(feather) |> ignore)
    
    // Convert original to RGBA and apply alpha
    use rgbaImage = image.CloneAs<Rgba32>()
    rgbaImage.ProcessPixelRows(fun pixelAccessor ->
        use alphaPixels = alphaImage.Frames.RootFrame.PixelBuffer
        for y in 0 .. height - 1 do
            let pixelRow = pixelAccessor.GetRowSpan(y)
            let alphaRow = alphaPixels.DangerousGetRowSpan(y)
            for x in 0 .. pixelRow.Length - 1 do
                pixelRow.[x].A <- alphaRow.[x].R
    )
    
    // Find bounding box
    let mutable minX = width
    let mutable minY = height
    let mutable maxX = 0
    let mutable maxY = 0
    
    alphaImage.ProcessPixelRows(fun pixelAccessor ->
        for y in 0 .. height - 1 do
            let row = pixelAccessor.GetRowSpan(y)
            for x in 0 .. row.Length - 1 do
                if row.[x].R > 0uy then
                    minX <- min minX x
                    minY <- min minY y
                    maxX <- max maxX x
                    maxY <- max maxY y
    )
    
    // Crop if bounding box found
    let finalImage = 
        if minX <= maxX && minY <= maxY then
            use cropped = rgbaImage.Clone()
            cropped.Mutate(fun x -> x.Crop(Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1)) |> ignore)
            cropped.CloneAs<Rgba32>()
        else
            rgbaImage.CloneAs<Rgba32>()
            
    finalImage.Save(outPath)
    printfn "%s -> %s %dx%d (%s)" (Path.GetFileName(path)) (Path.GetFileName(outPath)) finalImage.Width finalImage.Height mode

// Lily pads
key_out (sprintf "%s/blaetter/12130585.webp" BASE) (sprintf "%s/leaf-a.png" OUT) "green" 2.0f
key_out (sprintf "%s/blaetter/48178242.webp" BASE) (sprintf "%s/leaf-b.png" OUT) "white" 2.0f

// Blossoms with white backgrounds -> clean cutouts (only these two key cleanly)
key_out (sprintf "%s/blueten/78370994.webp" BASE) (sprintf "%s/blossom-a.png" OUT) "white" 3.0f
key_out (sprintf "%s/blueten/70017289.webp" BASE) (sprintf "%s/blossom-b.png" OUT) "white" 3.0f

printfn "done"
