#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "bb7cff301e24be5d928165ded0ce72ed2f80f0c901c9c4dcf69c8ef94070b6eb", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "lua"}
-- system_manager.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
-- auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- Abstraktion für Ubuntu und CentOS 8.
-- Stellt eine Befehlsmatrix für Pakete, Dienste und Netzwerk bereit.

local SystemManager = {}
SystemManager.__index = SystemManager

SystemManager.COMMANDS = {
    install = {
        ubuntu = "apt-get install -y {package}",
        centos = "dnf install -y {package}",
        description = "Install a package",
    },
    remove = {
        ubuntu = "apt-get remove -y {package}",
        centos = "dnf remove -y {package}",
        description = "Remove a package",
    },
    update = {
        ubuntu = "apt-get update && apt-get upgrade -y",
        centos = "dnf update -y",
        description = "Update all packages",
    },
    search = {
        ubuntu = "apt-cache search {package}",
        centos = "dnf search {package}",
        description = "Search for package",
    },
    service_start = {
        ubuntu = "systemctl start {service}",
        centos = "systemctl start {service}",
        description = "Start a service",
    },
    service_stop = {
        ubuntu = "systemctl stop {service}",
        centos = "systemctl stop {service}",
        description = "Stop a service",
    },
    service_enable = {
        ubuntu = "systemctl enable {service}",
        centos = "systemctl enable {service}",
        description = "Enable service at boot",
    },
    service_status = {
        ubuntu = "systemctl status {service}",
        centos = "systemctl status {service}",
        description = "Check service status",
    },
    firewall_allow = {
        ubuntu = "ufw allow {port}/{proto}",
        centos = "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
        description = "Open firewall port",
    },
    firewall_status = {
        ubuntu = "ufw status",
        centos = "firewall-cmd --list-all",
        description = "Check firewall status",
    },
    add_user = {
        ubuntu = "adduser --disabled-password --gecos '' {username}",
        centos = "adduser {username}",
        description = "Add system user",
    },
    add_to_sudo = {
        ubuntu = "usermod -aG sudo {username}",
        centos = "usermod -aG wheel {username}",
        description = "Add user to sudoers",
    },
}

-- Paketnamen-Zuordnungen (gleiche Software, unterschiedliche Paketnamen)
SystemManager.PACKAGE_MAP = {
    apache = { ubuntu = "apache2", centos = "httpd" },
    mysql = { ubuntu = "mysql-server", centos = "mysql-server" },
    php = { ubuntu = "php", centos = "php" },
    nodejs = { ubuntu = "nodejs", centos = "nodejs" },
    nginx = { ubuntu = "nginx", centos = "nginx" },
}

function SystemManager.new(os_type)
    local os = string.lower(os_type)
    if os ~= "ubuntu" and os ~= "centos" then
        error("Unsupported OS: " .. tostring(os_type), 2)
    end

    return setmetatable({ os = os }, SystemManager)
end

function SystemManager:get_command(action, kwargs)
    local template = SystemManager.COMMANDS[action]
    if not template then
        error("Unknown action: " .. tostring(action), 2)
    end

    local command = template[self.os]
    kwargs = kwargs or {}

    return (command:gsub("{([%w_]+)}", function(key)
        local value = kwargs[key]
        if value == nil then
            error("Missing format argument: " .. key, 2)
        end
        return tostring(value)
    end))
end

function SystemManager:get_package_name(software)
    local mapping = SystemManager.PACKAGE_MAP[string.lower(software)] or {}
    return mapping[self.os] or software
end

function SystemManager:detect_os()
    local file = io.open("/etc/os-release", "r")
    if not file then
        return nil
    end

    local content = file:read("*a"):lower()
    file:close()

    if content:find("ubuntu", 1, true) or content:find("debian", 1, true) then
        return "ubuntu"
    elseif content:find("centos", 1, true)
        or content:find("rhel", 1, true)
        or content:find("fedora", 1, true) then
        return "centos"
    end

    return nil
end

function SystemManager:generate_script(actions)
    local lines = { "#!/bin/bash", "set -e", "" }

    for _, action in ipairs(actions) do
        local command_name = action.action
        action.action = nil
        local command_info = SystemManager.COMMANDS[command_name]
        if not command_info then
            error("Unknown action: " .. tostring(command_name), 2)
        end

        lines[#lines + 1] = "# " .. command_info.description
        lines[#lines + 1] = self:get_command(command_name, action)
        lines[#lines + 1] = ""
    end

    return table.concat(lines, "\n")
end

local function usage()
    return [[usage: system_manager.lua --os {ubuntu,centos} --action ACTION [--package PACKAGE] [--service SERVICE] [--port PORT] [--proto PROTO] [--username USERNAME] [--generate]

System management for Ubuntu/CentOS

options:
  -h, --help         show this help message and exit
  --os {ubuntu,centos}
  --action ACTION    Action to perform
  --package PACKAGE  Package name
  --service SERVICE  Service name
  --port PORT        Port number
  --proto PROTO      Protocol (tcp/udp)
  --username USERNAME
                     Username
  --generate         Generate script instead of execute]]
end

local function parse_args(argv)
    local parsed = {
        proto = "tcp",
        generate = false,
    }
    local value_options = {
        ["--os"] = "os",
        ["--action"] = "action",
        ["--package"] = "package",
        ["--service"] = "service",
        ["--port"] = "port",
        ["--proto"] = "proto",
        ["--username"] = "username",
    }

    local i = 1
    while i <= #argv do
        local token = argv[i]

        if token == "-h" or token == "--help" then
            print(usage())
            os.exit(0)
        elseif token == "--generate" then
            parsed.generate = true
        else
            local option, inline_value = token:match("^(%-%-[%w%-]+)=(.*)$")
            if not option then
                option = token
            end

            local field = value_options[option]
            if not field then
                io.stderr:write(usage(), "\n")
                io.stderr:write("system_manager.lua: error: unrecognized argument: ", token, "\n")
                os.exit(2)
            end

            local value = inline_value
            if value == nil then
                i = i + 1
                value = argv[i]
                if value == nil then
                    io.stderr:write(usage(), "\n")
                    io.stderr:write("system_manager.lua: error: argument ", option, ": expected one argument\n")
                    os.exit(2)
                end
            end
            parsed[field] = value
        end

        i = i + 1
    end

    if not parsed.os then
        io.stderr:write(usage(), "\n")
        io.stderr:write("system_manager.lua: error: the following arguments are required: --os\n")
        os.exit(2)
    end
    if parsed.os ~= "ubuntu" and parsed.os ~= "centos" then
        io.stderr:write(usage(), "\n")
        io.stderr:write("system_manager.lua: error: argument --os: invalid choice: '", parsed.os, "' (choose from 'ubuntu', 'centos')\n")
        os.exit(2)
    end
    if not parsed.action then
        io.stderr:write(usage(), "\n")
        io.stderr:write("system_manager.lua: error: the following arguments are required: --action\n")
        os.exit(2)
    end

    return parsed
end

local function main()
    local args = parse_args(arg)
    local manager = SystemManager.new(args.os)

    -- Optionen zu Argumenten zusammenstellen
    local kwargs = {}
    if args.package and args.package ~= "" then
        kwargs.package = manager:get_package_name(args.package)
    end
    if args.service and args.service ~= "" then
        kwargs.service = args.service
    end
    if args.port and args.port ~= "" then
        kwargs.port = args.port
        kwargs.proto = args.proto
    end
    if args.username and args.username ~= "" then
        kwargs.username = args.username
    end

    local command = manager:get_command(args.action, kwargs)

    if args.generate then
        print(command)
    else
        print("Executing: " .. command)
        -- subprocess.run(cmd, shell=True)  # Zum tatsächlichen Ausführen einkommentieren
    end
end

main()
