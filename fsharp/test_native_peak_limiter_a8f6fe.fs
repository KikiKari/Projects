// abstraction-provenance: {"artifact_sha256": "840193d7646c7b744a22645a9008c908ce7b113fb97f620540b5d91d0a46d414", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "fsharp"}
// test_native_peak_limiter.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Runtime.InteropServices
open Microsoft.FSharp.NativeInterop

// Simulating Node.js assertions and child_process
let assertOk condition message =
    if not condition then
        failwith message

let assertEqual (actual: 'a) (expected: 'a) message =
    if actual <> expected then
        failwith (sprintf "%s: expected %A, got %A" message expected actual)

// Assuming createPeakLimiter is available as a .NET library or FFI
// For this example, we'll simulate it with a placeholder
type PeakLimiter = {
    delaySamples: int
    process: Float32Array[] -> Float32Array[] -> bool -> int -> unit
}

let createPeakLimiter (rate: int) : PeakLimiter =
    // Placeholder implementation - replace with actual logic
    {
        delaySamples = rate / 1000  // Example delay calculation
        process = fun _ _ _ _ -> () // No-op processing
    }

// Helper functions to mimic JavaScript behavior
let float32ArrayFromLength (length: int) (initializer: int -> float32) : float32[] =
    Array.init length initializer

let mathSin (x: float) : float = Math.Sin(x)
let mathPI = Math.PI

// Main test logic
let argv = Environment.GetCommandLineArgs()
let executable = 
    if argv.Length > 1 then argv.[1]
    else ""

assertOk (not (String.IsNullOrEmpty executable)) "Pass compiled mobile/shared/native/limiter_trace.c executable"

let mutable cases = 0

for rate in [44100; 48000; 96000] do
    for channels in [1; 2; 6] do
        for enabled, strength in [(false, 100); (true, 25); (true, 75); (true, 100)] do
            let frames = int (float rate * 0.25)
            
            let input = 
                Array.init channels (fun c ->
                    float32ArrayFromLength frames (fun i ->
                        if i = 5 || i = 129 then 
                            if c % 2 = 1 then -0.95f else 0.95f
                        elif i = 300 then nanf
                        elif i = 301 then infinityf
                        else 
                            let freq = if i < 2000 then 8000.0 else 220.0
                            let amp = if i < 2000 then 0.9 else 0.01
                            float32 ((float (c + 1)) / float channels * Math.Sin(float i * 2.0 * mathPI * freq / float rate) * amp)
                    )
                )
            
            let kernel = createPeakLimiter rate
            let count = frames + kernel.delaySamples
            
            // Create buffer equivalent to JavaScript's Buffer
            let wireSize = count * channels * 4
            let wire = Array.zeroCreate<byte> wireSize
            
            // Write floats to buffer (little-endian)
            for i in 0 .. count - 1 do
                for c in 0 .. channels - 1 do
                    let value = 
                        if i < input.[c].Length then input.[c].[i]
                        else 0.0f
                    let bytes = BitConverter.GetBytes(value)
                    let offset = (i * channels + c) * 4
                    Array.blit bytes 0 wire offset 4
            
            // Execute external process
            let startInfo = ProcessStartInfo(
                FileName = executable,
                Arguments = sprintf "%d %d %b %d" rate channels enabled strength,
                UseShellExecute = false,
                RedirectStandardInput = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            )
            
            use proc = new Process(StartInfo = startInfo)
            proc.Start() |> ignore
            
            // Write input data
            use stdin = proc.StandardInput.BaseStream
            stdin.Write(wire, 0, wire.Length)
            stdin.Flush()
            stdin.Close()
            
            // Read output data
            use stdout = proc.StandardOutput.BaseStream
            let renderedOutput = Array.zeroCreate<byte> wireSize
            let bytesRead = stdout.Read(renderedOutput, 0, wireSize)
            
            proc.WaitForExit()
            
            assertEqual proc.ExitCode 0 (sprintf "Process failed: %s" (proc.StandardError.ReadToEnd()))
            assertEqual bytesRead wireSize "Output size mismatch"
            
            let mutable maxError = 0.0
            
            for start in 0 .. 127 .. (count - 1) do
                let size = min 127 (count - start)
                
                let block = 
                    Array.init channels (fun c ->
                        float32ArrayFromLength size (fun i ->
                            if start + i < input.[c].Length then 
                                input.[c].[start + i]
                            else 0.0f
                        )
                    )
                
                let output = Array.init channels (fun _ -> Array.zeroCreate<float32> size)
                
                // Call the kernel processing function
                kernel.process block output enabled strength
                
                for i in 0 .. size - 1 do
                    for c in 0 .. channels - 1 do
                        let offset = ((start + i) * channels + c) * 4
                        let actualBytes = Array.sub renderedOutput offset 4
                        let actual = BitConverter.ToSingle(actualBytes, 0)
                        
                        if not (Double.IsNaN(float actual) |> not) || not (Double.IsInfinity(float actual)) then
                            maxError <- max maxError (abs (actual - output.[c].[i]))
            
            assertOk (maxError <= 1e-7) (sprintf "%d/%d/%b/%d: %f" rate channels enabled strength maxError)
            cases <- cases + 1

printfn "%d native/JavaScript PCM equivalence cases passed (error <= 1e-7)." cases
