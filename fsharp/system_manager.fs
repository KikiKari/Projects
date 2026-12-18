// abstraction-provenance: {"artifact_sha256": "d6936688ac02f2bccbf43ec66d186ef36c1fb6cb9f5b4f01f0c92b9e562a50ca", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "fsharp"}
// system_manager.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

namespace SystemManager

open System
open System.IO

/// Represents a system command with OS-specific variants
type SystemCommand = {
    Ubuntu: string
    CentOS: string
    Description: string
}

/// System management abstraction for Ubuntu and CentOS 8
type SystemManager(osType: string) =
    // Package name mappings (same software, different package names)
    static let packageMap = 
        Map [
            ("apache", Map [("ubuntu", "apache2"); ("centos", "httpd")])
            ("mysql", Map [("ubuntu", "mysql-server"); ("centos", "mysql-server")])
            ("php", Map [("ubuntu", "php"); ("centos", "php")])
            ("nodejs", Map [("ubuntu", "nodejs"); ("centos", "nodejs")])
            ("nginx", Map [("ubuntu", "nginx"); ("centos", "nginx")])
        ]

    // Command matrix
    static let commands = 
        Map [
            ("install", { 
                Ubuntu = "apt-get install -y {package}"
                CentOS = "dnf install -y {package}"
                Description = "Install a package"
            })
            ("remove", { 
                Ubuntu = "apt-get remove -y {package}"
                CentOS = "dnf remove -y {package}"
                Description = "Remove a package"
            })
            ("update", { 
                Ubuntu = "apt-get update && apt-get upgrade -y"
                CentOS = "dnf update -y"
                Description = "Update all packages"
            })
            ("search", { 
                Ubuntu = "apt-cache search {package}"
                CentOS = "dnf search {package}"
                Description = "Search for package"
            })
            ("service_start", { 
                Ubuntu = "systemctl start {service}"
                CentOS = "systemctl start {service}"
                Description = "Start a service"
            })
            ("service_stop", { 
                Ubuntu = "systemctl stop {service}"
                CentOS = "systemctl stop {service}"
                Description = "Stop a service"
            })
            ("service_enable", { 
                Ubuntu = "systemctl enable {service}"
                CentOS = "systemctl enable {service}"
                Description = "Enable service at boot"
            })
            ("service_status", { 
                Ubuntu = "systemctl status {service}"
                CentOS = "systemctl status {service}"
                Description = "Check service status"
            })
            ("firewall_allow", { 
                Ubuntu = "ufw allow {port}/{proto}"
                CentOS = "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload"
                Description = "Open firewall port"
            })
            ("firewall_status", { 
                Ubuntu = "ufw status"
                CentOS = "firewall-cmd --list-all"
                Description = "Check firewall status"
            })
            ("add_user", { 
                Ubuntu = "adduser --disabled-password --gecos '' {username}"
                CentOS = "adduser {username}"
                Description = "Add system user"
            })
            ("add_to_sudo", { 
                Ubuntu = "usermod -aG sudo {username}"
                CentOS = "usermod -aG wheel {username}"
                Description = "Add user to sudoers"
            })
        ]

    // OS type (normalized to lowercase)
    let os = osType.ToLower()

    // Validate OS type
    do 
        if os <> "ubuntu" && os <> "centos" then
            raise (ArgumentException($"Unsupported OS: {osType}"))

    /// Get the command for an action
    member this.GetCommand(action: string, ?kwargs: Map<string, string>) =
        match commands.TryFind action with
        | Some cmdTemplate ->
            let cmd = 
                if os = "ubuntu" then cmdTemplate.Ubuntu
                else cmdTemplate.CentOS
            
            // Format with arguments
            let args = defaultArg kwargs Map.empty
            cmd.Replace("{package}", args.TryGetValue("package", "")) 
               .Replace("{service}", args.TryGetValue("service", ""))
               .Replace("{port}", args.TryGetValue("port", ""))
               .Replace("{proto}", args.TryGetValue("proto", ""))
               .Replace("{username}", args.TryGetValue("username", ""))
        | None -> raise (ArgumentException($"Unknown action: {action}"))

    /// Get correct package name for OS
    member this.GetPackageName(software: string) =
        let softwareLower = software.ToLower()
        match packageMap.TryFind softwareLower with
        | Some mapping -> 
            match mapping.TryFind os with
            | Some name -> name
            | None -> software
        | None -> software

    /// Auto-detect OS type
    member this.DetectOS() =
        try
            let content = File.ReadAllText("/etc/os-release").ToLower()
            if content.Contains("ubuntu") || content.Contains("debian") then
                Some "ubuntu"
            elif content.Contains("centos") || content.Contains("rhel") || content.Contains("fedora") then
                Some "centos"
            else
                None
        with
        | :? FileNotFoundException -> None

    /// Generate a shell script for multiple actions
    member this.GenerateScript(actions: list<Map<string, string>>) =
        let lines = [
            "#!/bin/bash"
            "set -e"
            ""
        ]
        
        for action in actions do
            match action.TryGetValue("action") with
            | true, cmdName ->
                match commands.TryFind cmdName with
                | Some cmdTemplate ->
                    lines.Add($"# {cmdTemplate.Description}") |> ignore
                    let kwargs = action |> Map.remove "action"
                    lines.Add(this.GetCommand(cmdName, Some kwargs)) |> ignore
                    lines.Add("") |> ignore
                | None -> 
                    raise (ArgumentException($"Unknown action: {cmdName}"))
            | false, _ -> 
                raise (ArgumentException("Each action must have an 'action' key"))
        
        String.Join("\n", lines)

/// Main entry point for command-line interface
[<EntryPoint>]
let main argv =
    let mutable osArg = ""
    let mutable actionArg = ""
    let mutable packageArg = ""
    let mutable serviceArg = ""
    let mutable portArg = ""
    let mutable protoArg = "tcp"
    let mutable usernameArg = ""
    let mutable generateArg = false

    // Simple argument parsing
    let rec parseArgs args =
        match args with
        | [] -> ()
        | "--os" :: value :: rest ->
            osArg <- value
            parseArgs rest
        | "--action" :: value :: rest ->
            actionArg <- value
            parseArgs rest
        | "--package" :: value :: rest ->
            packageArg <- value
            parseArgs rest
        | "--service" :: value :: rest ->
            serviceArg <- value
            parseArgs rest
        | "--port" :: value :: rest ->
            portArg <- value
            parseArgs rest
        | "--proto" :: value :: rest ->
            protoArg <- value
            parseArgs rest
        | "--username" :: value :: rest ->
            usernameArg <- value
            parseArgs rest
        | "--generate" :: rest ->
            generateArg <- true
            parseArgs rest
        | _ :: rest ->
            parseArgs rest

    parseArgs argv

    // Validate required arguments
    if osArg = "" || actionArg = "" then
        printfn "Usage: SystemManager --os ubuntu|centos --action <action> [options]"
        printfn "Actions: install, remove, update, search, service_start, service_stop,"
        printfn "         service_enable, service_status, firewall_allow, firewall_status,"
        printfn "         add_user, add_to_sudo"
        printfn "Options: --package, --service, --port, --proto, --username, --generate"
        1
    else
        try
            let manager = SystemManager(osArg)
            
            // Build kwargs from args
            let kwargs = 
                Map.empty
                |> fun m -> if packageArg <> "" then m.Add("package", manager.GetPackageName(packageArg)) else m
                |> fun m -> if serviceArg <> "" then m.Add("service", serviceArg) else m
                |> fun m -> if portArg <> "" then m.Add("port", portArg) else m
                |> fun m -> if protoArg <> "" then m.Add("proto", protoArg) else m
                |> fun m -> if usernameArg <> "" then m.Add("username", usernameArg) else m

            let cmd = manager.GetCommand(actionArg, Some kwargs)
            
            if generateArg then
                printfn "%s" cmd
            else
                printfn "Executing: %s" cmd
                // Uncomment to actually execute:
                // System.Diagnostics.Process.Start("bash", $"-c \"{cmd}\"") |> ignore
            0
        with
        | exn ->
            printfn "Error: %s" exn.Message
            1
