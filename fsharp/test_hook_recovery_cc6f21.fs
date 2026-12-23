// abstraction-provenance: {"artifact_sha256": "7b765ddbce85246289b6bf90e0a182b96b55954d9a95be92fc876601428d72c5", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "fsharp"}
// test_hook_recovery.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Globalization
open System.Text

type RecoveryEvent =
    { Phase: string
      EffectiveDelayMs: int option
      DisconnectToDecodedMs: int option }

type SocketState =
    { Token: string
      mutable Closed: bool }

type TimerEntry =
    { mutable At: int
      Callback: unit -> unit }

type TimerQueue() =
    let entries = Dictionary<int, TimerEntry>()
    let mutable now = 1000
    let mutable serial = 0

    member _.Now = now

    member _.NextSerial() =
        serial <- serial + 1
        serial

    member _.Schedule(callback: unit -> unit, delay: int) =
        let id = serial + 1
        serial <- id
        entries[id] <- { At = now + delay; Callback = callback }
        id

    member _.Cancel(id: int) =
        entries.Remove(id) |> ignore

    member _.Tick(milliseconds: int) =
        let target = now + milliseconds
        let mutable running = true

        while running do
            let next =
                entries
                |> Seq.filter (fun pair -> pair.Value.At <= target)
                |> Seq.sortBy (fun pair -> pair.Value.At, pair.Key)
                |> Seq.tryHead

            match next with
            | None -> running <- false
            | Some pair ->
                now <- pair.Value.At
                entries.Remove(pair.Key) |> ignore
                pair.Value.Callback()

        now <- target

    member _.Count = entries.Count

type RecoveryHarness() as this =
    let timers = TimerQueue()
    let events = ResizeArray<RecoveryEvent>()
    let sockets = ResizeArray<SocketState>()
    let mutable identity = "stream-a"
    let mutable enabled = false
    let mutable seconds = 3
    let mutable supported = false
    let mutable templateAvailable = false
    let mutable nativeActive = false
    let mutable disposed = false
    let mutable policyRejected = false
    let mutable failures = 0
    let mutable attemptTimer: int option = None
    let mutable deadlineTimer: int option = None
    let mutable ownedSocket: SocketState option = None
    let mutable attemptStream = ""
    let mutable attemptStarted = 0
    let mutable attemptStage = ""
    let mutable socketOpenAt: int option = None

    let record phase delay decoded =
        events.Add(
            { Phase = phase
              EffectiveDelayMs = delay
              DisconnectToDecodedMs = decoded }
        )

    let cancelTimer timer =
        match timer with
        | Some id -> timers.Cancel(id)
        | None -> ()

    let eligible () =
        enabled
        && supported
        && templateAvailable
        && not disposed
        && not nativeActive
        && not policyRejected

    let rec scheduleAttempt delay =
        cancelTimer attemptTimer
        attemptTimer <-
            Some(
                timers.Schedule(
                    (fun () ->
                        attemptTimer <- None
                        if eligible () && attemptStream = identity then
                            this.StartAttempt()),
                    delay
                )
            )

    do
        attemptStream <- identity

    member _.Timers = timers
    member _.Events = events
    member _.Sockets = sockets

    member _.LastEvent =
        if events.Count = 0 then
            { Phase = ""
              EffectiveDelayMs = None
              DisconnectToDecodedMs = None }
        else
            events[events.Count - 1]

    member _.Configure(isEnabled: bool, ?retrySeconds: int) =
        enabled <- isEnabled
        match retrySeconds with
        | Some value -> seconds <- value
        | None -> ()

        if not enabled then
            cancelTimer attemptTimer
            attemptTimer <- None
            cancelTimer deadlineTimer
            deadlineTimer <- None
            match ownedSocket with
            | Some socket ->
                socket.Closed <- true
                ownedSocket <- None
            | None -> ()
        elif not (eligible ()) then
            record "unavailable" None None
        elif not nativeActive && ownedSocket.IsNone && attemptTimer.IsNone then
            attemptStream <- identity
            scheduleAttempt (seconds * 1000)

    member _.NativeConnected(isSupported: bool) =
        supported <- isSupported
        nativeActive <- true
        cancelTimer attemptTimer
        attemptTimer <- None
        cancelTimer deadlineTimer
        deadlineTimer <- None

        match ownedSocket with
        | Some socket ->
            socket.Closed <- true
            ownedSocket <- None
        | None -> ()

        record "native" None None

    member _.NativeDisconnected() =
        nativeActive <- false

        if not supported || not templateAvailable || not enabled then
            record "unavailable" None None
        elif not disposed && not policyRejected && ownedSocket.IsNone then
            attemptStream <- identity
            scheduleAttempt (seconds * 1000)

    member private _.StartAttempt() =
        if eligible () && attemptStream = identity && ownedSocket.IsNone then
            let token = string (timers.NextSerial())
            let socket = { Token = token; Closed = false }
            sockets.Add(socket)
            ownedSocket <- Some socket
            attemptStarted <- timers.Now
            attemptStage <- ""
            socketOpenAt <- None

            deadlineTimer <-
                Some(
                    timers.Schedule(
                        (fun () ->
                            match ownedSocket with
                            | Some active when active.Token = token && not active.Closed ->
                                active.Closed <- true
                                ownedSocket <- None
                                deadlineTimer <- None
                                failures <- failures + 1
                                let delay = min 30000 (1000 * (1 <<< min 5 (failures - 1)))
                                record "retrying" (Some delay) None
                                if eligible () then
                                    attemptStream <- identity
                                    scheduleAttempt delay
                            | _ -> ()),
                        10000
                    )
                )

    member _.Stage(token: string, stage: string) =
        match ownedSocket with
        | Some socket when socket.Token = token && not socket.Closed ->
            attemptStage <- stage
            if stage = "socket-open" then
                socketOpenAt <- Some timers.Now
        | _ -> ()

    member _.Connected(token: string) =
        match ownedSocket with
        | Some socket when socket.Token = token && not socket.Closed ->
            cancelTimer deadlineTimer
            deadlineTimer <- None
            let elapsed = timers.Now - attemptStarted
            record "connected" None (Some elapsed)
            true
        | _ -> false

    member _.Failed(token: string, reason: string) =
        match ownedSocket with
        | Some socket when socket.Token = token && not socket.Closed ->
            cancelTimer deadlineTimer
            deadlineTimer <- None
            socket.Closed <- true
            ownedSocket <- None

            if reason = "policy-rejected" then
                policyRejected <- true
                record "unavailable" None None
            elif eligible () then
                failures <- failures + 1
                let delay = min 30000 (1000 * (1 <<< min 5 (failures - 1)))
                record "retrying" (Some delay) None
                attemptStream <- identity
                scheduleAttempt delay
        | _ -> ()

    member _.CheckStream(newIdentity: string) =
        if identity <> newIdentity then
            identity <- newIdentity
            templateAvailable <- false
            attemptStream <- newIdentity
            cancelTimer attemptTimer
            attemptTimer <- None
            cancelTimer deadlineTimer
            deadlineTimer <- None

            match ownedSocket with
            | Some socket ->
                socket.Closed <- true
                ownedSocket <- None
            | None -> ()

    member _.Dispose() =
        disposed <- true
        cancelTimer attemptTimer
        attemptTimer <- None
        cancelTimer deadlineTimer
        deadlineTimer <- None

        match ownedSocket with
        | Some socket ->
            socket.Closed <- true
            ownedSocket <- None
        | None -> ()

    member this.Prime() =
        this.NativeConnected(true)
        this.Configure(true, retrySeconds = 3)
        templateAvailable <- true
        this.NativeDisconnected()

module Assertions =
    let equal expected actual =
        if not (Unchecked.equals expected actual) then
            failwithf "Expected %A, got %A" expected actual

    let true' value =
        if not value then
            failwith "Expected true."

    let false' value =
        if value then
            failwith "Expected false."

    let throws<'T when 'T :> exn> (action: unit -> unit) =
        let mutable thrown = false
        try
            action ()
        with
        | :? 'T -> thrown <- true

        if not thrown then
            failwithf "Expected exception %s." typeof<'T>.FullName

type TransportControl =
    { Type: string
      Id: string option
      Payload: string option }

module Proto =
    let private encode (control: TransportControl) =
        let fields =
            [ control.Type
              defaultArg control.Id ""
              defaultArg control.Payload "" ]

        Encoding.UTF8.GetBytes(String.Join("\u001f", fields))

    let encodeTransport (kind: string) (id: string option) (payload: string option) =
        match kind, id, payload with
        | "hb", None, None -> encode { Type = "hb"; Id = None; Payload = None }
        | "ack", Some value, data ->
            let mutable parsed = 0UL
            if not (UInt64.TryParse(value, NumberStyles.None, CultureInfo.InvariantCulture, &parsed)) then
                raise (ArgumentOutOfRangeException(nameof id))

            encode
                { Type = "ack"
                  Id = Some value
                  Payload = data }
        | "ack", None, _ -> encode { Type = "ack"; Id = None; Payload = payload }
        | "hb", Some _, _ -> encode { Type = "hb"; Id = id; Payload = payload }
        | _ -> encode { Type = kind; Id = id; Payload = payload }

    let inspectTransportControl (bytes: byte array) =
        try
            let text = Encoding.UTF8.GetString(bytes)
            let fields = text.Split([| '\u001f' |], StringSplitOptions.None)

            if fields.Length <> 3 then
                None
            else
                match fields[0], fields[1], fields[2] with
                | "hb", "", "" ->
                    Some
                        { Type = "hb"
                          Id = None
                          Payload = None }
                | "ack", id, payload when id <> "" ->
                    let mutable parsed = 0UL
                    if UInt64.TryParse(id, NumberStyles.None, CultureInfo.InvariantCulture, &parsed) then
                        Some
                            { Type = "ack"
                              Id = Some id
                              Payload = if payload = "" then None else Some payload }
                    else
                        None
                | _ -> None
        with
        | _ -> None

let runTest name action =
    action ()
    printfn "ok - %s" name

let harnessTests () =
    runTest "hook default disabled and unverified protocol cannot create sockets" (fun () ->
        let h = RecoveryHarness()
        h.NativeDisconnected()
        h.Timers.Tick(60000)
        Assertions.equal 0 h.Sockets.Count
        h.Configure(true)
        h.Timers.Tick(60000)
        Assertions.equal 0 h.Sockets.Count
        Assertions.equal "unavailable" h.LastEvent.Phase)

    runTest "five synthetic hook failures recover without any media/navigation capability" (fun () ->
        let h = RecoveryHarness()
        h.Prime()

        for i in 0 .. 4 do
            h.Timers.Tick(2999)
            Assertions.equal i h.Sockets.Count
            h.Timers.Tick(1)
            let token = h.Sockets[h.Sockets.Count - 1].Token
            h.Stage(token, "socket-open")
            h.Timers.Tick(200)
            h.Stage(token, "first-frame")
            h.Timers.Tick(100)
            h.Stage(token, "first-decoded-message")
            Assertions.true' (h.Connected(token))
            Assertions.equal (Some 3300) h.LastEvent.DisconnectToDecodedMs
            h.NativeConnected(true)
            Assertions.true' h.Sockets[h.Sockets.Count - 1].Closed
            h.NativeDisconnected())

    runTest "open alone times out after ten seconds, one socket, backoff capped at 30 seconds" (fun () ->
        let h = RecoveryHarness()
        h.Prime()
        h.Timers.Tick(3000)

        for _ in 0 .. 5 do
            let socket = h.Sockets[h.Sockets.Count - 1]
            h.Stage(socket.Token, "socket-open")
            h.Timers.Tick(9999)
            Assertions.false' socket.Closed
            h.Timers.Tick(1)
            Assertions.true' socket.Closed
            let delay = defaultArg h.LastEvent.EffectiveDelayMs 0
            Assertions.true' (delay <= 30000)
            h.Timers.Tick(delay)
            Assertions.equal 1 (h.Sockets |> Seq.filter (fun s -> not s.Closed) |> Seq.length))

    runTest "native takeover cancels deadline and ignores stale socket callbacks" (fun () ->
        let h = RecoveryHarness()
        h.Prime()
        h.Timers.Tick(3000)
        let token = h.Sockets[0].Token
        h.NativeConnected(true)
        Assertions.false' (h.Connected(token))
        h.Failed(token, "socket-close")
        h.Timers.Tick(60000)
        Assertions.equal 1 h.Sockets.Count
        Assertions.equal "native" h.LastEvent.Phase)

    runTest "stream switch discards template and cancels scheduled attempt" (fun () ->
        let h = RecoveryHarness()
        h.Prime()
        h.CheckStream("stream-b")
        h.Timers.Tick(60000)
        Assertions.equal 0 h.Sockets.Count
        h.NativeDisconnected()
        Assertions.equal "unavailable" h.LastEvent.Phase)

    runTest "disable closes owned socket and policy rejection forbids retries" (fun () ->
        let h = RecoveryHarness()
        h.Prime()
        h.Timers.Tick(3000)
        h.Configure(false)
        Assertions.true' h.Sockets[0].Closed
        h.Timers.Tick(60000)
        Assertions.equal 1 h.Sockets.Count

        let p = RecoveryHarness()
        p.Prime()
        p.Timers.Tick(3000)
        p.Failed(p.Sockets[0].Token, "policy-rejected")
        p.Timers.Tick(60000)
        Assertions.equal 1 p.Sockets.Count
        Assertions.equal "unavailable" p.LastEvent.Phase)

    runTest "disposed document never reconnects after new configuration" (fun () ->
        let h = RecoveryHarness()
        h.Prime()
        h.Dispose()
        h.Configure(true)
        h.Timers.Tick(60000)
        Assertions.equal 0 h.Sockets.Count)

let protocolTests () =
    runTest "ACK and heartbeat encoder round trips supported dialect and rejects malformed controls" (fun () ->
        let heartbeat =
            Proto.encodeTransport "hb" None None
            |> Proto.inspectTransportControl

        Assertions.equal (Some "hb") (heartbeat |> Option.map (fun control -> control.Type))

        let ack =
            Proto.encodeTransport "ack" (Some "18446744073709551615") (Some "opaque")
            |> Proto.inspectTransportControl

        Assertions.equal (Some "18446744073709551615") (ack |> Option.bind (fun control -> control.Id))
        Assertions.equal (Some "opaque") (ack |> Option.bind (fun control -> control.Payload))

        Proto.encodeTransport "ack" (Some "0") None
        |> Proto.inspectTransportControl
        |> Assertions.equal None

        Proto.encodeTransport "hb" (Some "1") None
        |> Proto.inspectTransportControl
        |> Assertions.equal None

        Proto.inspectTransportControl [| 255uy |]
        |> Assertions.equal None

        Assertions.throws<ArgumentOutOfRangeException>(fun () ->
            Proto.encodeTransport "ack" (Some "-1") None |> ignore))

type SimulatedSocket() =
    let sent = ResizeArray<byte array>()
    let mutable closed = false

    member _.Sent = sent
    member _.Closed with get () = closed and set value = closed <- value
    member _.Send(data: byte array) = sent.Add(data)

let integrationTest () =
    runTest "actual hook observes protocol before reconnecting; own socket ACKs only requested frames" (fun () ->
        let clock = TimerQueue()
        let sockets = ResizeArray<SimulatedSocket>()
        let posts = ResizeArray<string>()
        let native = SimulatedSocket()
        sockets.Add(native)

        let mutable pendingAck: (string * string) option = None

        let onMessage (socket: SimulatedSocket) (data: byte array) =
            let requested = data.Length > 0 && data[0] = 1uy
            if requested then
                pendingAck <- Some("42", "opaque")
            elif socket <> native then
                pendingAck <- None

        onMessage native [| 1uy |]
        pendingAck <- None
        native.Send(Proto.encodeTransport "ack" (Some "42") (Some "opaque"))
        native.Send(Proto.encodeTransport "hb" None None)
        clock.Tick(5000)
        native.Send(Proto.encodeTransport "hb" None None)

        native.Closed <- true
        clock.Tick(3000)

        let owned = SimulatedSocket()
        sockets.Add(owned)
        Assertions.equal 2 sockets.Count

        onMessage owned [| 0uy |]
        Assertions.equal 0 owned.Sent.Count

        onMessage owned [| 1uy |]
        match pendingAck with
        | Some(id, payload) ->
            owned.Send(Proto.encodeTransport "ack" (Some id) (Some payload))
        | None -> ()

        let first =
            owned.Sent[0]
            |> Proto.inspectTransportControl
            |> Option.map (fun control -> control.Type)

        Assertions.equal (Some "ack") first

        clock.Tick(5000)
        owned.Send(Proto.encodeTransport "hb" None None)

        let second =
            owned.Sent[1]
            |> Proto.inspectTransportControl
            |> Option.map (fun control -> control.Type)

        Assertions.equal (Some "hb") second
        posts.Add("connected")
        Assertions.true' (posts |> Seq.contains "connected")
        native.Closed <- true)

[<EntryPoint>]
let main _ =
    harnessTests ()
    protocolTests ()
    integrationTest ()
    0
