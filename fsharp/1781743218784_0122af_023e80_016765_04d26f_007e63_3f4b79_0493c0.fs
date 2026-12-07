// abstraction-provenance: {"artifact_sha256": "97d86963b6e397bb39fbde820832110642ffcb729775073e455525237302fb94", "source_sha256": "284e5f2f38202ef94d3084af492fb72ccc5e6df44d927a7a9180dd4e9130781e", "target_language": "fsharp"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl — portiert nach fsharp
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl
// Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

// NOTE: The original file is JavaScript/TCL hybrid code for a web-based vault editor.
// Since F# is a compiled, statically-typed language typically used for backend or desktop apps,
// and the original code is client-side web UI logic (DOM manipulation, encryption, etc.),
// a direct port to F# is not meaningful without a target platform (e.g., Fable for browser, or Saturn/ASP.NET for server).
// This F# implementation assumes a *desktop* context using Avalonia or WinForms (not provided),
// and thus focuses on the *core logic* (data structures, encryption helpers, editor model),
// while *simulating* the UI behavior via console output and in-memory model.

// For a real F# web port, use Fable + Fable.React + Fable.Crypto (e.g., via WebAssembly).

module VaultEditor

open System
open System.Collections.Generic

// --- Data Models ---

type Vault = {
    Meta: Map<string, string>
    Providers: Map<string, Map<string, string>>
}

// --- Helper Functions ---

// HTML escaping (mimics esc() JS function)
let escapeHtml (s: string) =
    if s = null then ""
    else
        s.Replace("&", "&amp;")
         .Replace("<", "&lt;")
         .Replace(">", "&gt;")
         .Replace("\"", "&quot;")

// Simulated translation function (tr())
let tr (key: string) =
    match key with
    | "del" -> "Delete"
    | "newField" -> "New Field"
    | "newValue" -> "New Value"
    | "addField" -> "Add Field"
    | "needPass" -> "Password required"
    | "noInput" -> "No input provided"
    | "opened" -> "Vault opened"
    | "bad" -> "Decryption failed"
    | "created" -> "Vault created"
    | "needOpen" -> "No vault open"
    | _ -> key

// --- Core Logic (mimics JS functions) ---

// Simulated decryption (placeholder)
let decryptB64 (encryptedBase64: string) (password: string) : Async<Vault> =
    async {
        // In real code, use Fable.Crypto or BouncyCastle
        // For demo, return a default vault
        return {
            Meta = Map.empty.Add("created", DateTime.UtcNow.ToString("yyyy-MM-dd"))
                   .Add("format", "SVPB1")
            Providers = Map.empty
        }
    }

// Simulated encryption (placeholder)
let encryptObj (vault: Vault) (password: string) : Async<string> =
    async {
        // In real code, use Fable.Crypto or BouncyCastle
        // For demo, return a dummy base64 string
        return "dummyEncryptedData"
    }

// Editor state
let mutable VAULT: Vault option = None

// Simulated renderEditor() — prints to console instead of DOM
let renderEditor () =
    match VAULT with
    | None -> printfn "No vault loaded."
    | Some vault ->
        printfn "=== Vault Editor ==="
        printfn "Providers:"
        vault.Providers |> Map.iter (fun name fields ->
            printfn $"  [{escapeHtml name}]"
            fields |> Map.iter (fun k v ->
                printfn $"    {escapeHtml k} = {escapeHtml v}")
            printfn $"    [Add new field: <input placeholder=\"{tr "newField"}\"> <input placeholder=\"{tr "newValue"}\"> <button>{tr "addField"}</button>]"
            printfn $"    <button>{tr "del"}</button>"
        )
        printfn ""

// --- Event Handlers (simulated) ---

let onFileChange (filePath: string) =
    try
        let content = System.IO.File.ReadAllText(filePath)
        VAULT <- Some { Meta = Map.empty; Providers = Map.empty } // placeholder
        printfn "File loaded: %s" (escapeHtml filePath)
    with ex ->
        printfn "Error reading file: %s" (ex.Message)

let openVault (password: string) (encryptedData: string) =
    if String.IsNullOrWhiteSpace password then
        printfn "Error: %s" (tr "needPass")
    elif String.IsNullOrWhiteSpace encryptedData then
        printfn "Error: %s" (tr "noInput")
    else
        async {
            try
                let! vault = decryptB64 encryptedData password
                VAULT <- Some vault
                renderEditor()
                printfn "Success: %s" (tr "opened")
            with _ ->
                printfn "Error: %s" (tr "bad")
        } |> Async.StartImmediate

let createNewVault (password: string) =
    if String.IsNullOrWhiteSpace password then
        printfn "Error: %s" (tr "needPass")
    else
        let vault = {
            Meta = Map.empty.Add("created", DateTime.UtcNow.ToString("yyyy-MM-dd"))
                   .Add("format", "SVPB1")
            Providers = Map.empty
        }
        VAULT <- Some vault
        renderEditor()
        printfn "Success: %s" (tr "created")

let addProvider (name: string) =
    match VAULT with
    | None -> printfn "Error: %s" (tr "needOpen")
    | Some vault ->
        let trimmed = name.Trim()
        if String.IsNullOrEmpty trimmed then ()
        else
            let newVault = { vault with
                                Providers = vault.Providers.Add(trimmed, Map.empty) }
            VAULT <- Some newVault
            renderEditor()

let addField (providerName: string) (fieldName: string) (fieldValue: string) =
    match VAULT with
    | None -> printfn "Error: %s" (tr "needOpen")
    | Some vault ->
        let trimmedName = providerName.Trim()
        let trimmedField = fieldName.Trim()
        if String.IsNullOrEmpty trimmedField then ()
        else
            let providerFields =
                match vault.Providers.TryGetValue trimmedName with
                | true, fields -> fields
                | false, _ -> Map.empty
            let newFields = providerFields.Add(trimmedField, fieldValue)
            let newVault = { vault with
                                Providers = vault.Providers.Add(trimmedName, newFields) }
            VAULT <- Some newVault
            renderEditor()

let deleteField (providerName: string) (fieldName: string) =
    match VAULT with
    | None -> printfn "Error: %s" (tr "needOpen")
    | Some vault ->
        let trimmedProv = providerName.Trim()
        let trimmedField = fieldName.Trim()
        if vault.Providers.ContainsKey trimmedProv then
            let providerFields = vault.Providers.[trimmedProv]
            if providerFields.ContainsKey trimmedField then
                let newFields = providerFields.Remove trimmedField
                let newVault = { vault with
                                    Providers = vault.Providers.Add(trimmedProv, newFields) }
                VAULT <- Some newVault
                renderEditor()

let deleteProvider (providerName: string) =
    match VAULT with
    | None -> printfn "Error: %s" (tr "needOpen")
    | Some vault ->
        let trimmed = providerName.Trim()
        if vault.Providers.ContainsKey trimmed then
            let newVault = { vault with
                                Providers = vault.Providers.Remove trimmed }
            VAULT <- Some newVault
            renderEditor()

let encryptAndSave (password: string) =
    match VAULT with
    | None -> printfn "Error: %s" (tr "needOpen")
    | Some vault ->
        if String.IsNullOrWhiteSpace password then
            printfn "Error: %s" (tr "needPass")
        else
            async {
                let! encrypted = encryptObj vault password
                printfn "Encrypted data: %s" (escapeHtml encrypted)
                printfn "Success: %s" (tr "encrypted")
            } |> Async.StartImmediate

// --- Demo Entry Point ---

[<EntryPoint>]
let main _ =
    printfn "Vault Editor (F# port)"
    printfn "Commands:"

    // Simulate user actions via console
    createNewVault "mypassword"
    addProvider "email"
    addField "email" "username" "user@example.com"
    addField "email" "password" "secret123"
    deleteField "email" "password"
    deleteProvider "email"
    encryptAndSave "mypassword"

    0
