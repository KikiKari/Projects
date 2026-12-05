// abstraction-provenance: {"artifact_sha256": "5c2e56c30d14066a0ad138998014840b85e79f2f0c548cf1b2aceed7f040b7d8", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "fsharp"}
// github_publisher.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

module GithubPublisher

(* Publish queued, provenance-checked artifacts without staging unrelated files. *)

open System
open System.Collections.Generic
open System.IO
open System.Reflection
open System.Security.Cryptography
open System.Text
open System.Text.RegularExpressions
open System.Threading

(* Eigene Abbilder der Python-Ausnahmen, damit die Fehlerbehandlung
   erhalten bleibt. *)
exception ValueException of string
exception UrlException of string
exception HttpException of int

/// JSON-Wert als Summentyp, damit untypisierter Zugriff wie in Python moeglich bleibt.
type Json =
    | JNull
    | JBool of bool
    | JNum of string
    | JStr of string
    | JArr of Json array
    | JObj of (string * Json) array

module Json =

    let private skipWs (text: string) (pos: int ref) =
        while !pos < text.Length && Char.IsWhiteSpace(text.[!pos]) do
            incr pos

    let rec private parseValue (text: string) (pos: int ref) =
        skipWs text pos
        if !pos >= text.Length then
            failwith "unexpected end of JSON input"
        let here = text.[!pos]
        if here = '{' then
            incr pos
            let members = ResizeArray<string * Json>()
            skipWs text pos
            if !pos < text.Length && text.[!pos] = '}' then incr pos
            else
                let finished = ref false
                while not !finished do
                    skipWs text pos
                    if !pos >= text.Length || text.[!pos] <> '"' then
                        failwith "object key expected"
                    let key = parseString text pos
                    skipWs text pos
                    if !pos >= text.Length || text.[!pos] <> ':' then
                        failwith "':' expected"
                    incr pos
                    let value = parseValue text pos
                    members.Add(key, value)
                    skipWs text pos
                    if !pos >= text.Length then failwith "unexpected end of JSON object"
                    if text.[!pos] = ',' then incr pos
                    elif text.[!pos] = '}' then incr pos; finished := true
                    else failwith "',' or '}' expected"
            JObj(members.ToArray())
        elif here = '[' then
            incr pos
            let items = ResizeArray<Json>()
            skipWs text pos
            if !pos < text.Length && text.[!pos] = ']' then incr pos
            else
                let finished = ref false
                while not !finished do
                    items.Add(parseValue text pos)
                    skipWs text pos
                    if !pos >= text.Length then failwith "unexpected end of JSON array"
                    if text.[!pos] = ',' then incr pos
                    elif text.[!pos] = ']' then incr pos; finished := true
                    else failwith "',' or ']' expected"
            JArr(items.ToArray())
        elif here = '"' then
            JStr(parseString text pos)
        elif here = 't' then
            expectLiteral text pos "true"; JBool true
        elif here = 'f' then
            expectLiteral text pos "false"; JBool false
        elif here = 'n' then
            expectLiteral text pos "null"; JNull
        else
            let start = !pos
            while !pos < text.Length && text.[!pos] <> ',' && text.[!pos] <> '}'
                  && text.[!pos] <> ']' && not (Char.IsWhiteSpace text.[!pos]) do
                incr pos
            JNum(text.Substring(start, !pos - start))

    and private parseString (text: string) (pos: int ref) =
        incr pos
        let builder = StringBuilder()
        let finished = ref false
        while not !finished do
            if !pos >= text.Length then failwith "unterminated JSON string"
            let c = text.[!pos]
            if c = '"' then incr pos; finished := true
            elif c = '\\' then
                incr pos
                if !pos >= text.Length then failwith "unterminated JSON escape"
                let e = text.[!pos]
                incr pos
                match e with
                | '"' -> builder.Append('"') |> ignore
                | '\\' -> builder.Append('\\') |> ignore
                | '/' -> builder.Append('/') |> ignore
                | 'b' -> builder.Append('\b') |> ignore
                | 'f' -> builder.Append('\a') |> ignore
                | 'n' -> builder.Append('\n') |> ignore
                | 'r' -> builder.Append('\r') |> ignore
                | 't' -> builder.Append
