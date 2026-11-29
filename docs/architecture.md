# Architecture

## Primary recommendation

The server acts as the WireGuard endpoint. The iPhone is a remote peer.

```text
iPhone --WireGuard--> home router (UDP 51820) --> Linux server
                                               ├── SSH
                                               ├── optional RDP/xrdp
                                               ├── SMB
                                               ├── optional AirPlay controller
                                               └── optional internal-only web UIs
```

## Why this design

- Only one service needs to be reachable from the internet
- SSH remains private
- Other internal services are reachable only after VPN authentication
- The iPhone can either reach:
  - just the server
  - the entire LAN
  - the full internet via home

## Routing modes

### Server-only
Client routes only to the WireGuard subnet.

### LAN
Client routes to the WireGuard subnet and the home LAN subnet.

### Full-tunnel
Client sends all traffic through the home server. This requires NAT/masquerading on the server.

## Trust boundaries

### Public internet
Only WireGuard UDP listen port should be exposed.

### VPN boundary
SSH, RDP, SMB, and other internal services are reachable only after the VPN is
established.

### Local host
System services remain bound to LAN or all interfaces as configured locally, but exposure is controlled by the firewall and network path.

### Shared browser theme

The WebTerm Caddy site imports wiring-harness's `portfolio_chrome` route and serves
Clockwork's shared theme assets at `/_portfolio/` on the same protected origin. The Home
dashboard uses the shared navigation and theme menu; the terminal keeps its compact toolbar
and maps the selected semantic color tokens into xterm. No theme asset introduces another
listener or bypasses WireGuard and mTLS.

### Android AirPlay receiver

The browser control request terminates at the existing mTLS Caddy endpoint and
is forwarded to the loopback API. Only that API invokes ADB. AirPlay media and
mDNS discovery are separate routed paths; strict tunnel-only casting requires
the TV to reside on an isolated network reachable from WireGuard but denied to
guest and ordinary LAN subnets. See
[`airplay-control-plane.md`](airplay-control-plane.md).

## Components

- WireGuard
- SSH server
- Optional xrdp remote desktop
- Optional Guacamole browser gateway with a systemd DNS health timer
- Optional Cockpit reverse proxy with a managed allowed-origin configuration
- Linux firewall
- Optional SMB server
- Optional internal web UI
- Optional Android AirPlay receiver controller

## Manual external dependencies

- Router port-forward
- Dynamic DNS provider or static public IP
- iPhone WireGuard app
