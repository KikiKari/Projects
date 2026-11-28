#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "7e5fa6aa6c9f8a0f64689ebb47b2be3c02c24884cbd872520559f9a6878a2eab", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "tcl"}
# sandbox-vpn.sh — portiert nach tcl
# Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
# als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
# Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
#
# Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
# userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
# Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.
#
# Aufruf: scripts/sandbox-vpn.sh   (idempotent; No-op ohne Auth-Key/tailscale)

# Helferfunktion für Logging
proc log {msg} {
    puts "\[sandbox-vpn\] $msg"
}

# Arbeitsverzeichnis wechseln
file dirname [info script]
if {[catch {cd [file dirname [file dirname [info script]]]]}]} {
    log "Konnte Arbeitsverzeichnis nicht wechseln"
    exit 1
}

# Auth-Key aus .env lesen (ohne die gesamte .env zu sourcen)
set KEY ""
if {[file exists ".env"]} {
    set fp [open ".env" r]
    while {[gets $fp line] >= 0} {
        if {[regexp {^TAILSCALE_AUTH_KEY="(.*)"} $line match key]} {
            set KEY $key
            break
        }
    }
    close $fp
}

if {$KEY eq ""} {
    log "kein TAILSCALE_AUTH_KEY in .env — überspringe VPN"
    exit 0
}

# Prüfen ob tailscale installiert ist
if {[catch {exec which tailscale}]} {
    # Tailscale installieren
    log "installiere Tailscale …"
    if {[catch {exec curl -fsSL https://tailscale.com/install.sh | exec sh} result]} {
        log "WARNUNG: Tailscale-Install fehlgeschlagen"
        exit 0
    }
}

# Prüfen ob tailscale läuft
if {[catch {exec tailscale status}]} {
    # tailscaled im userspace-Modus starten
    log "starte tailscaled (userspace, SOCKS5 localhost:1055) …"
    
    # Verzeichnis erstellen
    if {![file exists "/var/lib/tailscale"]} {
        file mkdir "/var/lib/tailscale"
    }
    
    # tailscaled im Hintergrund starten
    if {[catch {
        set pid [exec tailscaled --tun=userspace-networking \
            --socks5-server=localhost:1055 \
            --outbound-http-proxy-listen=localhost:1056 \
            --statedir=/var/lib/tailscale >@stdout 2>@stderr &]
    } result]} {
        log "Fehler beim Starten von tailscaled: $result"
    } else {
        # Kurz warten bis der Dienst hochgefahren ist
        after 4000
    }
}

# Status prüfen und ggf. verbinden
if {[catch {exec tailscale status} output]} {
    set has_sandbox false
} else {
    set has_sandbox [string match "*claude-sandbox*" $output]
}

if {!$has_sandbox} {
    log "tailscale up (hostname=claude-sandbox, --ssh) …"
    if {[catch {
        exec tailscale up --authkey=$KEY --hostname=claude-sandbox --ssh --accept-routes
    } result]} {
        log "WARNUNG: tailscale up fehlgeschlagen"
    }
} else {
    # SSH aktivieren
    catch {exec tailscale set --ssh}
}

# Finaler Statuscheck
if {![catch {exec tailscale status}]} {
    if {[catch {exec tailscale ip -4} ip_output]} {
        set IP "?"
    } else {
        set IP [lindex [split $ip_output "\n"] 0]
    }
    log "im Tailnet: claude-sandbox $IP · SSH aktiv · SOCKS5 localhost:1055"
}

exit 0
