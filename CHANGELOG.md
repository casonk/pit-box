# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Changed

- Rendered Caddy sites import `portfolio_access_log`, so wiring-harness records their requests.
  Apply wiring-harness first: it defines the snippet.

- WebTerm sizes the terminal to the toolbar's rendered height, removing the blank band below the buttons.
- `ttyd` and `pit-box-api` units use `Restart=always` so a clean SIGTERM no longer leaves WebTerm down.

### Added

- An untested example avahi reflector configuration for AirPlay discovery across the tunnel.
- Optional xrdp/RDP remote-desktop setup for phone access over WireGuard.
- Optional Guacamole browser gateway for iPhone Safari remote-desktop access.
- auto-pass-backed Guacamole credential resolution and export helper.
- Managed Cockpit reverse-proxy origin configuration.
- Guacamole internal-DNS health timer with paired automatic recovery.
- Configurable Guacamole login-token inactivity timeout, defaulting to 24 hours.

## [0.1.0] - 2026-01-01

### Added

- Initial WireGuard + SSH hardened remote-access setup scaffold.
- `settings.env`-driven config rendering flow via `scripts/render_configs.sh`.
- Server/client WireGuard config templates in `configs/`.
- SSH hardening snippet and `sshd_config` template.
- Install scripts for Ubuntu and Fedora.
- Firewall configuration scripts for UFW and firewalld.
- `scripts/validate.sh` for end-to-end output validation.
- `scripts/package_client.sh` for bundling client distribution artifacts.
- Key generation helper in `scripts/`.
- `secrets/` directory (gitignored) with `.gitkeep` and usage `README.md`.
- Architecture, security-model, and troubleshooting docs in `docs/`.
