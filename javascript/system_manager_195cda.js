#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "8133808718e6dda3c2fb6b13d2cf7a49dd3bc1c4f4fa7ffa6283b49655a62812", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "javascript"}
// system_manager.py — portiert nach javascript
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

"use strict";

const fs = require("node:fs");
const { parseArgs } = require("node:util");

class SystemCommand {
  constructor(ubuntu, centos, description) {
    this.ubuntu = ubuntu;
    this.centos = centos;
    this.description = description;
  }
}

class SystemManager {
  static COMMANDS = {
    install: new SystemCommand(
      "apt-get install -y {package}",
      "dnf install -y {package}",
      "Install a package"
    ),
    remove: new SystemCommand(
      "apt-get remove -y {package}",
      "dnf remove -y {package}",
      "Remove a package"
    ),
    update: new SystemCommand(
      "apt-get update && apt-get upgrade -y",
      "dnf update -y",
      "Update all packages"
    ),
    search: new SystemCommand(
      "apt-cache search {package}",
      "dnf search {package}",
      "Search for package"
    ),
    service_start: new SystemCommand(
      "systemctl start {service}",
      "systemctl start {service}",
      "Start a service"
    ),
    service_stop: new SystemCommand(
      "systemctl stop {service}",
      "systemctl stop {service}",
      "Stop a service"
    ),
    service_enable: new SystemCommand(
      "systemctl enable {service}",
      "systemctl enable {service}",
      "Enable service at boot"
    ),
    service_status: new SystemCommand(
      "systemctl status {service}",
      "systemctl status {service}",
      "Check service status"
    ),
    firewall_allow: new SystemCommand(
      "ufw allow {port}/{proto}",
      "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
      "Open firewall port"
    ),
    firewall_status: new SystemCommand(
      "ufw status",
      "firewall-cmd --list-all",
      "Check firewall status"
    ),
    add_user: new SystemCommand(
      "adduser --disabled-password --gecos '' {username}",
      "adduser {username}",
      "Add system user"
    ),
    add_to_sudo: new SystemCommand(
      "usermod -aG sudo {username}",
      "usermod -aG wheel {username}",
      "Add user to sudoers"
    ),
  };

  // Package name mappings (same software, different package names)
  static PACKAGE_MAP = {
    apache: { ubuntu: "apache2", centos: "httpd" },
    mysql: { ubuntu: "mysql-server", centos: "mysql-server" },
    php: { ubuntu: "php", centos: "php" },
    nodejs: { ubuntu: "nodejs", centos: "nodejs" },
    nginx: { ubuntu: "nginx", centos: "nginx" },
  };

  constructor(osType) {
    this.os = osType.toLowerCase();
    if (this.os !== "ubuntu" && this.os !== "centos") {
      throw new Error(`Unsupported OS: ${osType}`);
    }
  }

  getCommand(action, kwargs = {}) {
    if (!Object.hasOwn(SystemManager.COMMANDS, action)) {
      throw new Error(`Unknown action: ${action}`);
    }

    const cmdTemplate = SystemManager.COMMANDS[action];
    const cmd = this.os === "ubuntu" ? cmdTemplate.ubuntu : cmdTemplate.centos;

    return cmd.replace(/\{(\w+)\}/g, (match, key) => {
      if (!Object.hasOwn(kwargs, key)) {
        throw new Error(`Missing argument: ${key}`);
      }
      return String(kwargs[key]);
    });
  }

  getPackageName(software) {
    const key = software.toLowerCase();
    const mapping = Object.hasOwn(SystemManager.PACKAGE_MAP, key)
      ? SystemManager.PACKAGE_MAP[key]
      : {};
    return Object.hasOwn(mapping, this.os) ? mapping[this.os] : software;
  }

  detectOs() {
    try {
      const content = fs.readFileSync("/etc/os-release", "utf8").toLowerCase();
      if (content.includes("ubuntu") || content.includes("debian")) {
        return "ubuntu";
      } else if (
        content.includes("centos") ||
        content.includes("rhel") ||
        content.includes("fedora")
      ) {
        return "centos";
      }
    } catch (err) {
      if (err.code !== "ENOENT") {
        throw err;
      }
    }
    return null;
  }

  generateScript(actions) {
    const lines = ["#!/bin/bash", "set -e", ""];

    for (const action of actions) {
      const cmdName = action.action;
      delete action.action;
      lines.push(`# ${SystemManager.COMMANDS[cmdName].description}`);
      lines.push(this.getCommand(cmdName, action));
      lines.push("");
    }

    return lines.join("\n");
  }
}

function main() {
  const options = {
    os: { type: "string" },
    action: { type: "string" },
    package: { type: "string" },
    service: { type: "string" },
    port: { type: "string" },
    proto: { type: "string", default: "tcp" },
    username: { type: "string" },
    generate: { type: "boolean" },
    help: { type: "boolean", short: "h" },
  };

  let values;
  try {
    ({ values } = parseArgs({ options, allowPositionals: false }));
  } catch (err) {
    console.error(err.message);
    process.exit(2);
  }

  if (values.help) {
    console.log(
      "usage: system_manager.js --os {ubuntu,centos} --action ACTION [--package PACKAGE] [--service SERVICE] [--port PORT] [--proto PROTO] [--username USERNAME] [--generate]"
    );
    process.exit(0);
  }

  if (!values.os) {
    console.error("the following arguments are required: --os");
    process.exit(2);
  }
  if (!values.action) {
    console.error("the following arguments are required: --action");
    process.exit(2);
  }
  if (values.os !== "ubuntu" && values.os !== "centos") {
    console.error(
      `argument --os: invalid choice: '${values.os}' (choose from 'ubuntu', 'centos')`
    );
    process.exit(2);
  }

  const manager = new SystemManager(values.os);

  const kwargs = {};
  if (values.package) {
    kwargs.package = manager.getPackageName(values.package);
  }
  if (values.service) {
    kwargs.service = values.service;
  }
  if (values.port) {
    kwargs.port = values.port;
    kwargs.proto = values.proto;
  }
  if (values.username) {
    kwargs.username = values.username;
  }

  const cmd = manager.getCommand(values.action, kwargs);

  if (values.generate) {
    console.log(cmd);
  } else {
    console.log(`Executing: ${cmd}`);
    // subprocess.run(cmd, shell=True)  // Uncomment to actually execute
  }
}

if (require.main === module) {
  main();
}
