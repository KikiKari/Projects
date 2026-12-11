# abstraction-provenance: {"artifact_sha256": "6566c78c70538896f3dfe8426ac090d908a1bfecfe4554fe4b4e96553b39f7e9", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "tcl"}
# system_manager.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
# auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

matches argparse behavior. And SystemManager.__init__ also validates. Constructor lowercases then validates. argparse already restricts to lowercase. OK.

Now main:

```tcl
proc main {argv} {
    set opts [parse_args $argv]
    set manager [SystemManager new [dict get $opts os]]
    
    # Build kwargs from args
    set kwargs [dict create]
    if {[dict get $opts package] ne ""} {
        dict set kwargs package [$manager get_package_name [dict get $opts package]]
    }
    if {[dict get $opts service] ne ""} {
        dict set kwargs service [dict get $opts service]
    }
    if {[dict get $opts port] ne ""} {
        dict set kwargs port [dict get $opts port]
        dict set kwargs proto [dict get $opts proto]
    }
    if {[dict get $opts username] ne ""} {
        dict set kwargs username [dict get $opts username]
    }
    
    set cmd [$manager get_command [dict get $opts action] $kwargs]
    
    if {[dict get $opts generate]} {
        puts $cmd
    } else {
        puts "Executing: $cmd"
        # exec /bin/sh -c $cmd 2>@stderr ; # Uncomment to actually execute
    }
}
```

Wait: Python main prints `Executing: {cmd}` and the subprocess.run line is commented out. So we keep it as a comment in Tcl too, sinngemäß.

Note: `$manager get_command ...` — TclOO method call syntax: `$manager get_command action kwargs`. With my method signature `get_command {action {kwargs {}}}`. Fine.

Also `SystemManager new` — TclOO: `SystemManager create objname` or `SystemManager new` returns auto-named object. Use `new`. Or use `create` with fixed name. `new` is fine.

But the class name resolution: if `main` is defined in global namespace and class `SystemManager` in global, fine. I decided earlier maybe put everything in namespace `::systemmanager`? For a standalone script, global namespace is fine and simpler. But cleaner style for a "module": wrap in namespace. Let me wrap in namespace `::systemmanager` and export commands; main at global or in namespace with invocation at bottom.

Structure:

```tcl
#!/usr/bin/tclsh
package require Tcl 8.6

namespace eval ::systemmanager {
    variable COMMANDS
    variable PACKAGE_MAP
}

namespace eval ::systemmanager {
    # Equivalent of the SystemCommand dataclass: dict with
    # fields "ubuntu", "centos" and "description".
    proc SystemCommand {ubuntu centos description} {
        return [dict create ubuntu $ubuntu centos $centos description $description]
    }
}

namespace eval ::systemmanager {
    variable COMMANDS [dict create \
        install [SystemCommand \
            "apt-get install -y {package}" \
            "dnf install -y {package}" \
            "Install a package"] \
        ...]
}
```

Hmm, that's getting verbose with multiple namespace evals. Simplify: one big `namespace eval ::systemmanager { ... }` block containing proc SystemCommand, variables, class, main. That's clean.

But careful: inside `namespace eval`, `variable COMMANDS [dict create ...]` — `variable` command returns... `variable name value` sets value; using it as command within namespace eval body: `variable COMMANDS [dict create ...]` sets the namespace variable. Works.

Now, inside TclOO methods (class created inside `namespace eval ::systemmanager`), the method body executes in the class's namespace. Where is the class's namespace? `oo::class create` inside `namespace eval ::systemmanager` creates the class object named `::systemmanager::SystemManager`; its namespace is `::systemmanager::SystemManager`? Class objects have namespaces? TclOO objects each have a namespace `::systemmanager::SystemManager`? Hmm, object namespaces are typically `::oo::ObjN` unless created with `create` which gives the object a command name but the namespace is still `::oo::ObjN`? Actually I think object namespaces are separate from their command names.

This is getting complicated. Regardless, the safe approach inside methods: use fully qualified names `$::systemmanager::COMMANDS` — always works. Or `variable ::systemmanager::COMMANDS`? Hmm, `variable` with fully qualified name inside a method — TclOO might intercept `variable`... In method bodies, `variable` is the standard Tcl `variable` command unless TclOO changes it. TclOO doesn't redefine `variable`; instance variables are accessed either by class-declared `variable` (auto-linked)
