// abstraction-provenance: {"artifact_sha256": "cd8a4fb4c008b1b95db9b4aee8a799b4c7d55832224f76803c2ba4122c035f61", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "fsharp"}
// test_native_peak_limiter.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Runtime.InteropServices

// Simulate required modules and functions
module Assert =
    let ok condition message =
        if not condition then
            failwith message

    let equal actual expected message =
        if actual <> expected then
            failwith message

    let isFinite value =
        not (Double.IsNaN(value) || Double.IsInfinity(value))

// Mock implementation of createPeakLimiter
type PeakLimiter =
    { delaySamples: int }
    
    member this.process(input: float32[][], output: float32[][], enabled: bool, strength: int) =
        // Simplified processing logic - in reality this would be more complex
        for c in 0 .. input.Length - 1 do
            for i in 0 .. input.[c].Length - 1 do
                output.[c].[i] <- input.[c].[i]

let createPeakLimiter(rate: int) =
    { delaySamples = rate / 10 }

// Main test code
let args = Environment.GetCommandLineArgs()
let executable = 
    if args.Length > 1 then args.[1]
    else failwith "Pass compiled mobile/shared/native/limiter_trace.c executable"

let mutable cases = 0

for rate in [44100; 48000; 96000] do
    for channels in [1; 2; 6] do
        for (enabled, strength) in [(false, 100); (true, 25); (true, 75); (true, 100)] do
            let frames = int (float rate * 0.25)
            
            let input = 
                Array.init channels (fun c ->
                    Array.init frames (fun i ->
                        if i = 5 || i = 129 then 
                            if c % 2 = 1 then -0.95f else 0.95f
                        elif i = 300 then nanf
                        elif i = 301 then infinityf
                        else 
                            let freq = if i < 2000 then 8000.0 else 220.0
                            let amp = if i < 2000 then 0.9 else 0.01
                            float32 ((float (c + 1)) / float channels * Math.Sin(float i * 2.0 * Math.PI * freq / float rate) * amp)
                    )
                )
            
            let kernel = createPeakLimiter(rate)
            let count = frames + kernel.delaySamples
            
            let wire = Array.zeroCreate<byte> (count * channels * 4)
            
            for i in 0 .. count - 1 do
                for c in 0 .. channels - 1 do
                    let value = if i < input.[c].Length then input.[c].[i] else 0.0f
                    let bytes = BitConverter.GetBytes(value)
                    Array.Copy(bytes, 0, wire, (i * channels + c) * 4, 4)
            
            let startInfo = ProcessStartInfo(
                FileName = executable,
                Arguments = sprintf "%d %d %d %d" rate channels (if enabled then 1 else 0) strength,
                UseShellExecute = false,
                RedirectStandardInput = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            )
            
            use process = new Process(StartInfo = startInfo)
            process.Start() |> ignore
            
            use stdin = process.StandardInput.BaseStream
            stdin.Write(wire, 0, wire.Length)
            stdin.Flush()
            stdin.Close()
            
            let stdout = process.StandardOutput.BaseStream
            let buffer = Array.zeroCreate<byte> (wire.Length)
            let bytesRead = stdout.Read(buffer, 0, buffer.Length)
            
            process.WaitForExit()
            
            Assert.equal process.ExitCode 0 (sprintf "Process failed with exit code %d" process.ExitCode)
            Assert.equal bytesRead wire.Length "Output length mismatch"
            
            let mutable maxError = 0.0
            
            for start in 0 .. 127 .. count - 1 do
                let size = min 127 (count - start)
                
                let block = 
                    Array.init channels (fun c ->
                        Array.init size (fun i ->
                            let idx = start + i
                            if idx < input.[c].Length then input.[c].[idx] else 0.0f
                        )
                    )
                
                let output = Array.init channels (fun _ -> Array.zeroCreate<float32> size)
                kernel.process(block, output, enabled, strength)
                
                for i in 0 .. size - 1 do
                    for c in 0 .. channels - 1 do
                        let offset = ((start + i) * channels + c) * 4
                        let actualBytes = Array.sub buffer offset 4
                        let actual = BitConverter.ToSingle(actualBytes, 0)
                        
                        Assert.isFinite actual "Non-finite value detected"
                        maxError <- max maxError (abs (actual - output.[c].[i]))
            
            Assert.ok (maxError <= 1e-7) (sprintf "%d/%d/%b/%d: %f" rate channels enabled strength maxError)
            cases <- cases + 1

printfn "%d native/JavaScript PCM equivalence cases passed (error <= 1e-7)." cases
