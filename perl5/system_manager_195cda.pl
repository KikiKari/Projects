#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "c6c0547138d2436edf802a0f1be250e5c6bf72195a7685df430ed0dcf09a976b", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "perl5"}
# system_manager.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
# auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

package SystemCommand;

sub new {
    my ($class, %args) = @_;
    return bless \%args, $class;
}

package SystemManager;

our %COMMANDS = (
    install => SystemCommand->new(
        ubuntu     => 'apt-get install -y {package}',
        centos     => 'dnf install -y {package}',
        description => 'Install a package',
    ),
    remove => SystemCommand->new(
        ubuntu     => 'apt-get remove -y {package}',
        centos     => 'dnf remove -y {package}',
        description => 'Remove a package',
    ),
    update => SystemCommand->new(
        ubuntu     => 'apt-get update && apt-get upgrade -y',
        centos     => 'dnf update -y',
        description => 'Update all packages',
    ),
    search => SystemCommand->new(
        ubuntu     => 'apt-cache search {package}',
        centos     => 'dnf search {package}',
        description => 'Search for package',
    ),
    service_start => SystemCommand->new(
        ubuntu     => 'systemctl start {service}',
        centos     => 'systemctl start {service}',
        description => 'Start a service',
    ),
    service_stop => SystemCommand->new(
        ubuntu     => 'systemctl stop {service}',
        centos     => 'systemctl stop {service}',
        description => 'Stop a service',
    ),
    service_enable => SystemCommand->new(
        ubuntu     => 'systemctl enable {service}',
        centos     => 'systemctl enable {service}',
        description => 'Enable service at boot',
    ),
    service_status => SystemCommand->new(
        ubuntu     => 'systemctl status {service}',
        centos     => 'systemctl status {service}',
        description => 'Check service status',
    ),
    firewall_allow => SystemCommand->new(
        ubuntu     => 'ufw allow {port}/{proto}',
        centos     => 'firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload',
        description => 'Open firewall port',
    ),
    firewall_status => SystemCommand->new(
        ubuntu     => 'ufw status',
        centos     => 'firewall-cmd --list-all',
        description => 'Check firewall status',
    ),
    add_user => SystemCommand->new(
        ubuntu     => q{adduser --disabled-password --gecos '' {username}},
        centos     => 'adduser {username}',
        description => 'Add system user',
    ),
    add_to_sudo => SystemCommand->new(
        ubuntu     => 'usermod -aG sudo {username}',
        centos     => 'usermod -aG wheel {username}',
        description => 'Add user to sudoers',
    ),
);

# Paketnamen-Zuordnungen (gleiche Software, unterschiedliche Paketnamen)
our %PACKAGE_MAP = (
    apache => { ubuntu => 'apache2', centos => 'httpd' },
    mysql  => { ubuntu => 'mysql-server', centos => 'mysql-server' },
    php    => { ubuntu => 'php', centos => 'php' },
    nodejs => { ubuntu => 'nodejs', centos => 'nodejs' },
    nginx  => { ubuntu => 'nginx', centos => 'nginx' },
);

sub new {
    my ($class, $os_type) = @_;
    my $os = lc($os_type);

    die "Unsupported OS: $os_type\n"
        unless $os eq 'ubuntu' || $os eq 'centos';

    return bless { os => $os }, $class;
}

sub get_command {
    my ($self, $action, %kwargs) = @_;
    my $cmd_template = $COMMANDS{$action};

    die "Unknown action: $action\n" unless $cmd_template;

    my $cmd = $cmd_template->{$self->{os}};
    $cmd =~ s/\{([A-Za-z_][A-Za-z0-9_]*)\}/
        exists $kwargs{$1}
            ? (defined $kwargs{$1} ? $kwargs{$1} : '')
            : die("Missing format argument: $1\n")
    /ge;

    return $cmd;
}

sub get_package_name {
    my ($self, $software) = @_;
    my $mapping = $PACKAGE_MAP{lc($software)};

    return $mapping && exists $mapping->{$self->{os}}
        ? $mapping->{$self->{os}}
        : $software;
}

sub detect_os {
    my ($self) = @_;

    if (open my $fh, '<', '/etc/os-release') {
        local $/;
        my $content = lc(<$fh> // '');
        close $fh;

        return 'ubuntu'
            if index($content, 'ubuntu') >= 0 || index($content, 'debian') >= 0;
        return 'centos'
            if index($content, 'centos') >= 0
                || index($content, 'rhel') >= 0
                || index($content, 'fedora') >= 0;
    }

    return undef;
}

sub generate_script {
    my ($self, $actions) = @_;
    my @lines = ('#!/bin/bash', 'set -e', '');

    for my $action (@{$actions}) {
        my $cmd_name = delete $action->{action};
        die "Unknown action: " . (defined $cmd_name ? $cmd_name : '')
            . "\n" unless defined $cmd_name && exists $COMMANDS{$cmd_name};

        push @lines, "# $COMMANDS{$cmd_name}{description}";
        push @lines, $self->get_command($cmd_name, %{$action});
        push @lines, '';
    }

    return join("\n", @lines);
}

package main;

use Getopt::Long qw(GetOptions);

sub main {
    my ($os, $action, $package, $service, $port, $proto, $username);
    my $generate = 0;
    $proto = 'tcp';

    my $parsed = GetOptions(
        'os=s'       => \$os,
        'action=s'   => \$action,
        'package=s'  => \$package,
        'service=s'  => \$service,
        'port=s'     => \$port,
        'proto=s'    => \$proto,
        'username=s' => \$username,
        'generate'   => \$generate,
    );

    unless ($parsed) {
        print STDERR "Invalid command-line arguments\n";
        return 2;
    }

    unless (defined $os) {
        print STDERR "Error: --os is required (choices: ubuntu, centos)\n";
        return 2;
    }
    unless ($os eq 'ubuntu' || $os eq 'centos') {
        print STDERR "Error: invalid choice for --os: $os (choose from ubuntu, centos)\n";
        return 2;
    }
    unless (defined $action) {
        print STDERR "Error: --action is required\n";
        return 2;
    }

    my $manager = SystemManager->new($os);

    my %kwargs;
    $kwargs{package} = $manager->get_package_name($package)
        if defined $package && length $package;
    $kwargs{service} = $service
        if defined $service && length $service;
    if (defined $port && length $port) {
        $kwargs{port} = $port;
        $kwargs{proto} = $proto;
    }
    $kwargs{username} = $username
        if defined $username && length $username;

    my $cmd = $manager->get_command($action, %kwargs);

    if ($generate) {
        print "$cmd\n";
    } else {
        print "Executing: $cmd\n";
    }

    return 0;
}

exit main() unless caller;
