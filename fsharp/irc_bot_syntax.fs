// abstraction-provenance: {"artifact_sha256": "3daa60f3ae693cdf9a8443dfb74dbc8cc33589f54715f61dfcc75ee1d00b4162", "source_sha256": "e7fd0186c81e698f59895dc87d98d60489bddd55b4ee6f4ba864c23613d06f6b", "target_language": "fsharp"}
// irc_bot_syntax.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/irc_bot_syntax.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/irc_bot_syntax.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

namespace IrcBotSyntax

open System

[<CLIMutable>]
type BotCommand = {
    Bot: string
    Command: string
    Syntax: string
    Example: string
    Description: string
    Permission: string option
}

type IRCBotSyntax() =
    // pbot commands
    static let pbotCommands = 
        [
            ("keyword add", {
                Bot = "pbot"
                Command = "keyword add"
                Syntax = "keyword add <keyword> <text>"
                Example = "keyword add hello Hello, World!"
                Description = "Add a keyword trigger"
                Permission = Some "admin"
            })
            ("fact add", {
                Bot = "pbot"
                Command = "fact add"
                Syntax = "fact add <channel> <subject> <text>"
                Example = "fact add #channel python Python is a programming language"
                Description = "Add a factoid"
                Permission = Some " whitelisted"
            })
            ("ban", {
                Bot = "pbot"
                Command = "ban"
                Syntax = "ban <nick|mask> [duration] [reason]"
                Example = "ban spambot 1h Spamming"
                Description = "Ban a user"
                Permission = Some "op"
            })
        ] |> Map.ofList

    // limnoria commands
    static let limnoriaCommands = 
        [
            ("config channel", {
                Bot = "limnoria"
                Command = "config channel"
                Syntax = "config channel <#channel> <plugin>.<variable> <value>"
                Example = "config channel #bot supybot.plugins.Channel.enabled True"
                Description = "Configure channel-specific settings"
                Permission = Some "admin"
            })
            ("load", {
                Bot = "limnoria"
                Command = "load"
                Syntax = "load <plugin>"
                Example = "load User"
                Description = "Load a plugin"
                Permission = Some "owner"
            })
            ("aka add", {
                Bot = "limnoria"
                Command = "aka add"
                Syntax = "aka add <name> <command>"
                Example = "aka add hi say Hello $nick!"
                Description = "Create command alias"
                Permission = Some "admin"
            })
        ] |> Map.ofList

    // eggdrop commands
    static let eggdropCommands = 
        [
            ("bind", {
                Bot = "eggdrop"
                Command = "bind"
                Syntax = "bind <type> <flags> <keyword> <proc>"
                Example = "bind pub - !hello pub_hello"
                Description = "Bind a command to a Tcl procedure"
                Permission = Some "n/a (script)"
            })
            ("putserv", {
                Bot = "eggdrop"
                Command = "putserv"
                Syntax = "putserv <text>"
                Example = "putserv PRIVMSG #channel :Hello World"
                Description = "Send raw IRC command"
                Permission = Some "n/a (script)"
            })
            ("setudef", {
                Bot = "eggdrop"
                Command = "setudef"
                Syntax = "setudef <type> <name>"
                Example = "setudef str bot_setting"
                Description = "Define user-defined variable"
                Permission = Some "n/a (script)"
            })
        ] |> Map.ofList

    static let allCommands = 
        [
            ("pbot", pbotCommands)
            ("limnoria", limnoriaCommands)
            ("eggdrop", eggdropCommands)
        ] |> Map.ofList

    member _.GetCommand(bot: string, command: string) : BotCommand option =
        let bot = bot.ToLowerInvariant()
        let command = command.ToLowerInvariant()
        match Map.tryFind bot allCommands with
        | Some botCommands -> Map.tryFind command botCommands
        | None -> None

    member _.ListCommands(bot: string option) : Map<string, string list> =
        match bot with
        | Some b ->
            let botKey = b.ToLowerInvariant()
            let commands = 
                match Map.tryFind botKey allCommands with
                | Some cmds -> Map.keys cmds |> List.ofSeq
                | None -> []
            Map.singleton b commands
        | None ->
            allCommands
            |> Map.map (fun _ commands -> Map.keys commands |> List.ofSeq)

    member _.GenerateScriptTemplate(bot: string, purpose: string) : string =
        let botLower = bot.ToLowerInvariant()
        let purposeClean = purpose.Replace(" ", "_")
        let purposeTitle = purpose.Replace(" ", "").ToLowerInvariant() |> CultureInfo.InvariantCulture.TextInfo.ToTitleCase
        let purposeNoSpace = purpose.Replace(" ", "")

        let template =
            match botLower with
            | "pbot" -> 
                $"""# pbot applet - {purpose}
# Place in ~/.pbot/applets/

use strict;
use warnings;

sub {purposeClean} {{
    my ($self, $from, $to, $args) = @_;
    
    # Your code here
    return "Result: $args";
}}

1;
"""
            | "limnoria" ->
                $"""# Limnoria plugin - {purpose}
# Place in plugins/{purposeNoSpace}/

from supybot import utils, plugins, ircutils, callbacks
from supybot.commands import *

class {purposeTitle}(callbacks.Plugin):
    \"\"\"{purpose}\"\"\"
    
    threaded = True
    
    def {purposeClean}(self, irc, msg, args):
        \"\"\"<args>\"\"\"
        irc.reply("Hello from {purpose}!")
    
Class = {purposeTitle}
"""
            | "eggdrop" ->
                $"""# Eggdrop Tcl script - {purpose}
# Add to eggdrop.conf: source scripts/{purposeClean}.tcl

proc {purposeClean} {{nick uhost hand chan arg}} {{
    putserv "PRIVMSG $chan :Hello $nick, this is {purpose}!"
}}

bind pub - !{purposeClean} {purposeClean}
"""
            | _ -> "# Unknown bot"

        template

module Program =
    open System.CommandLine
    open System.CommandLine.Invocation

    [<EntryPoint>]
    let main args =
        let rootCommand = 
            Command(
                "irc_bot_syntax",
                description = "IRC Bot command syntax reference"
            )

        let botOption = 
            Option(
                ["--bot"],
                description = "Target bot (pbot, limnoria, eggdrop)",
                isRequired = true
            )
        botOption.AddValidator(fun result ->
            let bot = result.GetValueOrDefault<string>()
            if not ["pbot"; "limnoria"; "eggdrop"] |> List.contains bot.ToLowerInvariant() then
                result.ErrorMessage <- "Bot must be one of: pbot, limnoria, eggdrop"
        )

        let commandOption = 
            Option(
                ["--command"],
                description = "Command to look up"
            )

        let listOption = 
            Option(
                ["--list"],
                description = "List all commands"
            )

        let templateOption = 
            Option(
                ["--template"],
                description = "Generate script template for purpose"
            )

        rootCommand.AddOption(botOption)
        rootCommand.AddOption(commandOption)
        rootCommand.AddOption(listOption)
        rootCommand.AddOption(templateOption)

        rootCommand.SetHandler(fun context ->
            let bot = context.ParseResult.GetValueForOption(botOption)
            let command = context.ParseResult.GetValueForOption(commandOption)
            let list = context.ParseResult.GetValueForOption(listOption)
            let template = context.ParseResult.GetValueForOption(templateOption)

            let syntax = IRCBotSyntax()

            if list then
                let commands = syntax.ListCommands(Some bot)
                let json = Newtonsoft.Json.JsonConvert.SerializeObject(commands, Newtonsoft.Json.Formatting.Indented)
                printfn "%s" json
            elif not (String.IsNullOrEmpty command) then
                match syntax.GetCommand(bot, command) with
                | Some cmd ->
                    printfn "Bot: %s" cmd.Bot
                    printfn "Command: %s" cmd.Command
                    printfn "Syntax: %s" cmd.Syntax
                    printfn "Example: %s" cmd.Example
                    printfn "Description: %s" cmd.Description
                    match cmd.Permission with
                    | Some p -> printfn "Permission: %s" p
                    | None -> ()
                | None ->
                    printfn "Command not found: %s" command
                    printfn "Available commands:"
                    let cmds = syntax.ListCommands(Some bot)
                    let json = Newtonsoft.Json.JsonConvert.SerializeObject(cmds, Newtonsoft.Json.Formatting.Indented)
                    printfn "%s" json
            elif not (String.IsNullOrEmpty template) then
                let script = syntax.GenerateScriptTemplate(bot, template)
                printfn "%s" script
            else
                printfn "No action specified. Use --list, --command, or --template."
        ) |> ignore

        rootCommand.Invoke(args)
        0
