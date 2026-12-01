// abstraction-provenance: {"artifact_sha256": "c0bb0aa133e5e4b937eeb11df663379b417dd82d99e3055111bbb78e4e008882", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "fsharp"}
// test_peak_limiter.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

module TestPeakLimiter

open System
open NUnit.Framework
open FsUnitTyped

// Assuming these functions are available from a referenced library or implementation
// You might need to adjust the namespace/module based on your actual F# implementation
type PeakLimiter = {
    DelaySamples: int
    Process: float32[][] -> float32[][] -> bool -> int -> unit
}

let createPeakLimiter (rate: int): PeakLimiter =
    // This would be implemented according to your PeakLimiter logic
    failwith "Implement createPeakLimiter"

let limiterStrengthToDbfs (strength: int): float =
    // Convert strength to dBFS as per original JS implementation
    // Example conversion (you should replace this with correct formula):
    float strength * -0.3 // Placeholder; use actual conversion if different

let render (signal: float32[][]) (strength: int) (rate: int) (enabled: bool) =
    let kernel = createPeakLimiter rate
    let outputLength = signal.[0].Length + kernel.DelaySamples
    let output = Array.init signal.Length (fun _ -> Array.zeroCreate outputLength)
    
    let blockSize = 128
    for start in 0 .. blockSize .. outputLength - 1 do
        let length = min blockSize (outputLength - start)
        let input = 
            signal 
            |> Array.map (fun channel ->
                [| for i in 0 .. length - 1 ->
                    if start + i < channel.Length then channel.[start + i]
                    else 0.0f |])
        
        let outputSlices = 
            output 
            |> Array.map (fun channel -> 
                let sliceStart = start
                let sliceEnd = start + length
                channel.[sliceStart..sliceEnd-1])
                
        kernel.Process(input, outputSlices, enabled, strength)
    
    {| Output = output; Delay = kernel.DelaySamples |}

let peak (channel: float32[]): float32 =
    channel |> Array.fold (fun result value -> max result (abs value)) 0.0f

[<Test>]
let ``Isolated and high-frequency peaks are bounded`` () =
    for rate in [44100; 48000; 96000] do
        let signal = Array.zeroCreate rate
        signal.[1] <- 1.0f
        signal.[127] <- -1.0f
        
        for i in 1000..1099 do
            signal.[i] <- float32 <| sin(2.0 * Math.PI * 8000.0 * float i / float rate)
            
        let mutable previous = 1.0
        for strength in [25; 75; 100] do
            let result = render [|signal|] strength rate true
            let measured = peak result.Output.[0]
            let ceiling = 10.0 ** (limiterStrengthToDbfs(strength) / 20.0)
            
            Assert.That(float measured <= ceiling + 1e-7, sprintf "%f exceeds %f" (float measured) ceiling)
            Assert.That(float measured < previous, "Higher strength must attenuate more")
            Assert.That(float result.Delay / float rate <= 0.01)
            previous <- float measured

[<Test>]
let ``Bypass preserves every sample with the documented delay`` () =
    let signal = 
        [| for i in 0..9999 -> 
            float32 <| sin(float i * 0.7) * 0.8 |]
    
    let result = render [|signal|] 100 48000 false
    let delayedSignal = signal[result.Delay..]
    Assert.AreEqual(delayedSignal, result.Output.[0].[result.Delay..])

[<Test>]
let ``Quiet speech-band signal is not permanently attenuated`` () =
    let signal = 
        [| for i in 0..47999 -> 
            float32 <| 0.01 * sin(float i * 2.0 * Math.PI * 200.0 / 48000.0) |]
    
    let result = render [|signal|] 100 48000 true
    let delayedSignal = signal[result.Delay..]
    Assert.AreEqual(delayedSignal, result.Output.[0].[result.Delay..])

[<Test>]
let ``Linked stereo gain preserves balance and limits either channel`` () =
    let left = Array.zeroCreate 1000
    left.[127] <- 0.5f
    
    let right = Array.zeroCreate 1000
    right.[127] <- 1.0f
    
    let result = render [|left; right|] 100 48000 true
    
    let leftVal = result.Output.[0].[127 + result.Delay]
    let rightVal = result.Output.[1].[127 + result.Delay]
    
    Assert.AreEqual(leftVal * 2.0f, rightVal)
    Assert.That(float (peak result.Output.[1]) <= 10.0 ** (-30.0 / 20.0) + 1e-7)

[<Test>]
let ``Gain recovers after a transient and invalid samples cannot poison the graph`` () =
    let signal = Array.zeroCreate 48000
    signal.[10] <- 1.0f
    signal.[100] <- nanf
    signal.[200] <- infinityf
    
    for i in 24000..signal.Length-1 do
        signal.[i] <- 0.01f
        
    let result = render [|signal|] 100 48000 true
    
    Assert.IsTrue(Array.forall (fun x -> not(Double.IsNaN(float x)) && not(Double.IsInfinity(float x))) result.Output.[0])
    Assert.That(float result.Output.[0].[40000] > 0.00999)

[<Test>]
let ``Empty input drains delayed audio and then returns to silence`` () =
    let kernel = createPeakLimiter 48000
    let block = Array.create 128 0.01f
    let out = Array.zeroCreate 128
    
    // First process some audio
    kernel.Process([|block|], [|out|], true, 100)
    
    // Then drain with empty inputs
    for _ in 0..3 do
        kernel.Process([||], [|out|], true, 100)
        
    Assert.AreEqual(0.0f, peak out)
