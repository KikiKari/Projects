// abstraction-provenance: {"artifact_sha256": "7adac2b5019192b7c2b37e9c82b4edfe838bb436621d340491b67d8198d4d649", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "fsharp"}
// test_issue_controls.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#r "nuget: Jint"

module TestIssueControls =

    open System
    open System.Collections.Generic
    open System.IO
    open System.Text.RegularExpressions
    open System.Threading.Tasks
    open Jint
    open Jint.Native
    open Jint.Native.Object
    open Jint.Runtime

    let private here = AppContext.BaseDirectory

    let private sourcePath =
        let mutable dir = here
        let mutable found = null
        while isNull found && not (isNull dir) do
            let candidate = Path.Combine(dir, "browser-extension", "sidepanel.js")
            if File.Exists(candidate) then found <- candidate
            else
                let parent = Path.GetDirectoryName(dir)
                if parent = dir then dir <- null else dir <- parent
        if isNull found then
            failwith "browser-extension/sidepanel.js nicht gefunden"
        found

    let private source = File.ReadAllText(sourcePath)

    let private corePath = Path.Combine(Path.GetDirectoryName(sourcePath), "content-core.js")

    let private fragment (startMarker: string) (endMarker: string) : string =
        let a = source.IndexOf(startMarker, StringComparison.Ordinal)
        let b =
            if a < 0 then -1
            else source.IndexOf(endMarker, a + startMarker.Length, StringComparison.Ordinal)
        if a < 0 || b <= a then failwithf "Fragment-Marker nicht gefunden: %s ... %s" startMarker endMarker
        source.Substring(a, b - a)

    let private assertOk (condition: bool) : unit =
        if not condition then failwith "Assertion failed"

    let private assertEqual (actual: 'a) (expected: 'a) : unit =
        if not (Unchecked.equals actual expected) then
            failwithf "Expected %A, got %A" expected actual

    let private assertMatch (actual: string) (pattern: string) : unit =
        if isNull (Regex.Match(actual, pattern).Value) || not (Regex.IsMatch(actual, pattern)) then
            failwithf "Value %s does not match pattern %s" actual pattern

    let private assertFail (message: string) : 'a = failwith message

    let private toJs (engine: Engine) (value: obj) : JsValue =
        JsValue.FromObject(engine, value)

    let private fromJs (engine: Engine) (value: JsValue) : obj =
        value.ToObject()

    let private evaluate (engine: Engine) (code: string) : unit =
        engine.Execute(code) |> ignore

    let private evaluateTo (engine: Engine) (code: string) : JsValue =
        engine.Evaluate(code)

    let private globalValue (engine: Engine) (name: string) : JsValue =
        engine.GetValue(name)

    let private setGlobal (engine: Engine) (name: string) (value: JsValue) : unit =
        engine.SetValue(name, value)

    let private invoke (engine: Engine) (fn: JsValue) ([<ParamArray>] args: JsValue[]) : JsValue =
        engine.Invoke(fn, args)

    let private await (engine: Engine) (value: JsValue) : unit =
        let promise = value.AsPromise()
        let mutable result = Unchecked.defaultof<JsValue>
        let completed =
            promise.TryAwait(
                (fun r -> result <- r; true),
                (fun _ -> false),
                engine)
        if not completed then
            failwith "Promise not completed synchronously"

    let private loadCommonJsModule (engine: Engine) (filePath: string) : JsValue =
        let code = File.ReadAllText(filePath)
        let dir = Path.GetDirectoryName(filePath)
        let name = Path.GetFileName(filePath)
        let wrapper =
            "(function (module, exports, require, __filename, __dirname) {\n"
            + code
            + "\n})"
        let moduleFn = evaluateTo engine wrapper
        let moduleObj = evaluateTo engine "({ exports: {} })"
        let exportsObj = invoke engine (invoke engine (globalValue engine "Object") (JsValue.String "getPrototypeOf") ) (moduleObj) |> ignore
        let exports = invoke engine (evaluateTo engine "(function (m) { return m.exports; })") (moduleObj)
        let requireFn = JsValue.FromObject(engine, Func<string, JsValue>(fun _ -> JsValue.Undefined))
        invoke engine moduleFn [| moduleObj; exports; requireFn; JsValue.String name; JsValue.String dir |] |> ignore
        invoke engine (evaluateTo engine "(function (m) { return m.exports; })") (moduleObj)

    let private controls (engine: Engine) : JsValue =
        evaluateTo engine
