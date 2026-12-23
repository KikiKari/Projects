#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2f04890070493aee662e8403753b606adb685b8650cd4bb3d19f3b94fc4bd3d4", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "ruby"}
# system_manager.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
# auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# System management abstraction for Ubuntu and CentOS 8.
# Provides command matrix for packages, services, networking.

require "optparse"

SystemCommand = Struct.new(:ubuntu, :centos, :description, keyword_init: true)

class SystemManager
  # Ubuntu vs CentOS 8 command matrix.
  COMMANDS = {
    "install" => SystemCommand.new(
      ubuntu: "apt-get install -y {package}",
      centos: "dnf install -y {package}",
      description: "Install a package"
    ),
    "remove" => SystemCommand.new(
      ubuntu: "apt-get remove -y {package}",
      centos: "dnf remove -y {package}",
      description: "Remove a package"
    ),
    "update" => SystemCommand.new(
      ubuntu: "apt-get update && apt-get upgrade -y",
      centos: "dnf update -y",
      description: "Update all packages"
    ),
    "search" => SystemCommand.new(
      ubuntu: "apt-cache search {package}",
      centos: "dnf search {package}",
      description: "Search for package"
    ),
    "service_start" => SystemCommand.new(
      ubuntu: "systemctl start {service}",
      centos: "systemctl start {service}",
      description: "Start a service"
    ),
    "service_stop" => SystemCommand.new(
      ubuntu: "systemctl stop {service}",
      centos: "systemctl stop {service}",
      description: "Stop a service"
    ),
    "service_enable" => SystemCommand.new(
      ubuntu: "systemctl enable {service}",
      centos: "systemctl enable {service}",
      description: "Enable service at boot"
    ),
    "service_status" => SystemCommand.new(
      ubuntu: "systemctl status {service}",
      centos: "systemctl status {service}",
      description: "Check service status"
    ),
    "firewall_allow" => SystemCommand.new(
      ubuntu: "ufw allow {port}/{proto}",
      centos: "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
      description: "Open firewall port"
    ),
    "firewall_status" => SystemCommand.new(
      ubuntu: "ufw status",
      centos: "firewall-cmd --list-all",
      description: "Check firewall status"
    ),
    "add_user" => SystemCommand.new(
      ubuntu: "adduser --disabled-password --gecos '' {username}",
      centos: "adduser {username}",
      description: "Add system user"
    ),
    "add_to_sudo" => SystemCommand.new(
      ubuntu: "usermod -aG sudo {username}",
      centos: "usermod -aG wheel {username}",
      description: "Add user to sudoers"
    )
  }.freeze

  # Package name mappings (same software, different package names)
  PACKAGE_MAP = {
    "apache" => { "ubuntu" => "apache2", "centos" => "httpd" },
    "mysql" => { "ubuntu" => "mysql-server", "centos" => "mysql-server" },
    "php" => { "ubuntu" => "php", "centos" => "php" },
    "nodejs" => { "ubuntu" => "nodejs", "centos" => "nodejs" },
    "nginx" => { "ubuntu" => "nginx", "centos" => "nginx" }
  }.freeze

  def initialize(os_type)
    @os = os_type.downcase
    raise ArgumentError, "Unsupported OS: #{os_type}" unless %w[ubuntu centos].include?(@os)
  end

  # Get the command for an action.
  def get_command(action, **kwargs)
    cmd_template = COMMANDS[action]
    raise ArgumentError, "Unknown action: #{action}" unless cmd_template

    cmd = @os == "ubuntu" ? cmd_template.ubuntu : cmd_template.centos
    values = kwargs.each_with_object({}) { |(key, value), result| result[key.to_s] = value }

    cmd.gsub(/\{([^{}]+)\}/) do
      key = Regexp.last_match(1)
      raise KeyError, key unless values.key?(key)

      values[key].to_s
    end
  end

  # Get correct package name for OS.
  def get_package_name(software)
    mapping = PACKAGE_MAP.fetch(software.downcase, {})
    mapping.fetch(@os, software)
  end

  # Auto-detect OS type.
  def detect_os
    begin
      content = File.read("/etc/os-release").downcase
      return "ubuntu" if content.include?("ubuntu") || content.include?("debian")
      return "centos" if content.include?("centos") || content.include?("rhel") || content.include?("fedora")
    rescue Errno::ENOENT
      # Ignore a missing os-release file.
    end

    nil
  end

  # Generate a shell script for multiple actions.
  def generate_script(actions)
    lines = ["#!/bin/bash", "set -e", ""]

    actions.each do |action|
      cmd_name = if action.key?("action")
                   action.delete("action")
                 elsif action.key?(:action)
                   action.delete(:action)
                 else
                   raise KeyError, "action"
                 end

      command_info = COMMANDS.fetch(cmd_name)
      lines << "# #{command_info.description}"
      kwargs = action.each_with_object({}) { |(key, value), result| result[key.to_sym] = value }
      lines << get_command(cmd_name, **kwargs)
      lines << ""
    end

    lines.join("\n")
  end
end

def main
  options = { proto: "tcp", generate: false }

  parser = OptionParser.new do |opts|
    opts.banner = "Usage: system_manager.rb --os OS --action ACTION [options]"
    opts.on("--os OS", "Operating system (ubuntu or centos)") { |value| options[:os] = value }
    opts.on("--action ACTION", "Action to perform") { |value| options[:action] = value }
    opts.on("--package PACKAGE", "Package name") { |value| options[:package] = value }
    opts.on("--service SERVICE", "Service name") { |value| options[:service] = value }
    opts.on("--port PORT", "Port number") { |value| options[:port] = value }
    opts.on("--proto PROTO", "Protocol (tcp/udp)") { |value| options[:proto] = value }
    opts.on("--username USERNAME", "Username") { |value| options[:username] = value }
    opts.on("--generate", "Generate script instead of execute") { options[:generate] = true }
  end

  parser.parse!

  unless options[:os]
    warn "system_manager.rb: error: the following arguments are required: --os"
    exit 2
  end
  unless %w[ubuntu centos].include?(options[:os])
    warn "system_manager.rb: error: argument --os: invalid choice: #{options[:os].inspect} (choose from 'ubuntu', 'centos')"
    exit 2
  end
  unless options[:action]
    warn "system_manager.rb: error: the following arguments are required: --action"
    exit 2
  end

  manager = SystemManager.new(options[:os])

  kwargs = {}
  if options[:package] && !options[:package].empty?
    kwargs[:package] = manager.get_package_name(options[:package])
  end
  if options[:service] && !options[:service].empty?
    kwargs[:service] = options[:service]
  end
  if options[:port] && !options[:port].empty?
    kwargs[:port] = options[:port]
    kwargs[:proto] = options[:proto]
  end
  if options[:username] && !options[:username].empty?
    kwargs[:username] = options[:username]
  end

  cmd = manager.get_command(options[:action], **kwargs)

  if options[:generate]
    puts cmd
  else
    puts "Executing: #{cmd}"
    # subprocess.run(cmd, shell=True)  # Uncomment to actually execute
  end
end

main if $PROGRAM_NAME == __FILE__
