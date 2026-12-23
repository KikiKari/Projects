<?php
// abstraction-provenance: {"artifact_sha256": "613dd258bc116bb849b91c91f8e5d02af62b6041988e5256fd8284136f2fa64f", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "php"}
// system_manager.py — portiert nach php
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
/**
 * System management abstraction for Ubuntu and CentOS 8.
 * Provides command matrix for packages, services, networking.
 */
class SystemCommand
{
    public string $ubuntu;
    public string $centos;
    public string $description;

    public function __construct(string $ubuntu, string $centos, string $description)
    {
        $this->ubuntu = $ubuntu;
        $this->centos = $centos;
        $this->description = $description;
    }
}

class SystemManager
{
    /** Ubuntu vs CentOS 8 command matrix. */
    public const COMMANDS = [
        "install" => [
            "ubuntu" => "apt-get install -y {package}",
            "centos" => "dnf install -y {package}",
            "description" => "Install a package",
        ],
        "remove" => [
            "ubuntu" => "apt-get remove -y {package}",
            "centos" => "dnf remove -y {package}",
            "description" => "Remove a package",
        ],
        "update" => [
            "ubuntu" => "apt-get update && apt-get upgrade -y",
            "centos" => "dnf update -y",
            "description" => "Update all packages",
        ],
        "search" => [
            "ubuntu" => "apt-cache search {package}",
            "centos" => "dnf search {package}",
            "description" => "Search for package",
        ],
        "service_start" => [
            "ubuntu" => "systemctl start {service}",
            "centos" => "systemctl start {service}",
            "description" => "Start a service",
        ],
        "service_stop" => [
            "ubuntu" => "systemctl stop {service}",
            "centos" => "systemctl stop {service}",
            "description" => "Stop a service",
        ],
        "service_enable" => [
            "ubuntu" => "systemctl enable {service}",
            "centos" => "systemctl enable {service}",
            "description" => "Enable service at boot",
        ],
        "service_status" => [
            "ubuntu" => "systemctl status {service}",
            "centos" => "systemctl status {service}",
            "description" => "Check service status",
        ],
        "firewall_allow" => [
            "ubuntu" => "ufw allow {port}/{proto}",
            "centos" => "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
            "description" => "Open firewall port",
        ],
        "firewall_status" => [
            "ubuntu" => "ufw status",
            "centos" => "firewall-cmd --list-all",
            "description" => "Check firewall status",
        ],
        "add_user" => [
            "ubuntu" => "adduser --disabled-password --gecos '' {username}",
            "centos" => "adduser {username}",
            "description" => "Add system user",
        ],
        "add_to_sudo" => [
            "ubuntu" => "usermod -aG sudo {username}",
            "centos" => "usermod -aG wheel {username}",
            "description" => "Add user to sudoers",
        ],
    ];

    /** Package name mappings (same software, different package names). */
    public const PACKAGE_MAP = [
        "apache" => ["ubuntu" => "apache2", "centos" => "httpd"],
        "mysql" => ["ubuntu" => "mysql-server", "centos" => "mysql-server"],
        "php" => ["ubuntu" => "php", "centos" => "php"],
        "nodejs" => ["ubuntu" => "nodejs", "centos" => "nodejs"],
        "nginx" => ["ubuntu" => "nginx", "centos" => "nginx"],
    ];

    private string $os;

    public function __construct(string $osType)
    {
        $this->os = strtolower($osType);
        if (!in_array($this->os, ["ubuntu", "centos"], true)) {
            throw new InvalidArgumentException("Unsupported OS: " . $osType);
        }
    }

    /** Get the command for an action. */
    public function getCommand(string $action, array $kwargs = []): string
    {
        if (!isset(self::COMMANDS[$action])) {
            throw new InvalidArgumentException("Unknown action: " . $action);
        }

        $template = self::COMMANDS[$action][$this->os];

        return preg_replace_callback(
            '/\{([^{}]+)\}/',
            function (array $matches) use ($kwargs): string {
                $key = $matches[1];
                if (!array_key_exists($key, $kwargs)) {
                    throw new InvalidArgumentException("Missing argument: " . $key);
                }
                return (string) $kwargs[$key];
            },
            $template
        );
    }

    /** Get the correct package name for the OS. */
    public function getPackageName(string $software): string
    {
        $mapping = self::PACKAGE_MAP[strtolower($software)] ?? [];
        return $mapping[$this->os] ?? $software;
    }

    /** Auto-detect OS type. */
    public function detectOs(): ?string
    {
        $content = @file_get_contents("/etc/os-release");
        if ($content === false) {
            return null;
        }

        $content = strtolower($content);
        if (strpos($content, "ubuntu") !== false || strpos($content, "debian") !== false) {
            return "ubuntu";
        }
        if (
            strpos($content, "centos") !== false ||
            strpos($content, "rhel") !== false ||
            strpos($content, "fedora") !== false
        ) {
            return "centos";
        }

        return null;
    }

    /** Generate a shell script for multiple actions. */
    public function generateScript(array &$actions): string
    {
        $lines = ["#!/bin/bash", "set -e", ""];

        foreach ($actions as &$action) {
            if (!array_key_exists("action", $action)) {
                throw new InvalidArgumentException("Missing action");
            }

            $commandName = $action["action"];
            unset($action["action"]);

            if (!isset(self::COMMANDS[$commandName])) {
                throw new InvalidArgumentException("Unknown action: " . $commandName);
            }

            $lines[] = "# " . self::COMMANDS[$commandName]["description"];
            $lines[] = $this->getCommand($commandName, $action);
            $lines[] = "";
        }
        unset($action);

        return implode("\n", $lines);
    }
}

function printHelp(): void
{
    $help = <<<HELP
usage: system_manager.php --os {ubuntu,centos} --action ACTION [--package PACKAGE] [--service SERVICE] [--port PORT] [--proto PROTO] [--username USERNAME] [--generate]

System management for Ubuntu/CentOS

options:
  -h, --help            show this help message and exit
  --os {ubuntu,centos}
  --action ACTION       Action to perform
  --package PACKAGE     Package name
  --service SERVICE     Service name
  --port PORT           Port number
  --proto PROTO         Protocol (tcp/udp)
  --username USERNAME   Username
  --generate            Generate script instead of execute

HELP;
    fwrite(STDOUT, $help);
}

function argumentError(string $message): void
{
    fwrite(STDERR, "system_manager.php: error: " . $message . PHP_EOL);
    exit(2);
}

function main(array $argv): void
{
    $options = [
        "os" => null,
        "action" => null,
        "package" => null,
        "service" => null,
        "port" => null,
        "proto" => "tcp",
        "username" => null,
        "generate" => false,
    ];

    $valueOptions = ["os", "action", "package", "service", "port", "proto", "username"];
    $arguments = array_slice($argv, 1);

    for ($i = 0; $i < count($arguments); $i++) {
        $argument = $arguments[$i];

        if ($argument === "--help" || $argument === "-h") {
            printHelp();
            return;
        }

        if (strpos($argument, "--") !== 0) {
            argumentError("unrecognized arguments: " . $argument);
        }

        $option = substr($argument, 2);
        $value = null;

        if (strpos($option, "=") !== false) {
            [$option, $value] = explode("=", $option, 2);
        }

        if ($option === "generate") {
            if ($value !== null) {
                argumentError("option --generate does not take an argument");
            }
            $options["generate"] = true;
            continue;
        }

        if (!in_array($option, $valueOptions, true)) {
            argumentError("unrecognized arguments: " . $argument);
        }

        if ($value === null) {
            if (!isset($arguments[$i + 1]) || strpos($arguments[$i + 1], "--") === 0) {
                argumentError("argument --" . $option . ": expected one argument");
            }
            $value = $arguments[++$i];
        }

        $options[$option] = $value;
    }

    foreach (["os", "action"] as $required) {
        if ($options[$required] === null) {
            argumentError("the following arguments are required: --" . $required);
        }
    }

    if (!in_array($options["os"], ["ubuntu", "centos"], true)) {
        argumentError("argument --os: invalid choice: '" . $options["os"] . "' (choose from 'ubuntu', 'centos')");
    }

    $manager = new SystemManager($options["os"]);

    $kwargs = [];
    if ($options["package"] !== null && $options["package"] !== "") {
        $kwargs["package"] = $manager->getPackageName($options["package"]);
    }
    if ($options["service"] !== null && $options["service"] !== "") {
        $kwargs["service"] = $options["service"];
    }
    if ($options["port"] !== null && $options["port"] !== "") {
        $kwargs["port"] = $options["port"];
        $kwargs["proto"] = $options["proto"];
    }
    if ($options["username"] !== null && $options["username"] !== "") {
        $kwargs["username"] = $options["username"];
    }

    $command = $manager->getCommand($options["action"], $kwargs);

    if ($options["generate"]) {
        fwrite(STDOUT, $command . PHP_EOL);
    } else {
        fwrite(STDOUT, "Executing: " . $command . PHP_EOL);
        // subprocess.run(cmd, shell=True)  # Uncomment to actually execute
    }
}

if (
    PHP_SAPI === "cli" &&
    isset($_SERVER["SCRIPT_FILENAME"]) &&
    realpath($_SERVER["SCRIPT_FILENAME"]) === __FILE__
) {
    main($argv);
}
