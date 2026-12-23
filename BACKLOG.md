# BACKLOG.md

Portfolio backlog for this repository. Pending items are candidates for execution —
manually or via crew-chief. Entries sourced from archility audit are tagged
`[archility:YYYY-MM-DD]`; manual entries use `[manual:YYYY-MM-DD]`.

The archility twice-weekly job populates this file automatically via `archility audit --write-backlog`.
To execute a backlog item with crew-chief: `crew-chief agent "Work on item: <item text>"`.
Mark items `[x]` when complete and move them to Done.

## Pending

- [ ] [manual:2026-10-15] **Ask GitHub Support to purge pre-rewrite commits** — this
  repository's published history was rewritten (most recently on 2026-10-15,
  to remove per-commit AI attribution trailers). GitHub keeps serving the old
  commits to anyone with a hash, and through the read-only `refs/pull/*` refs
  of earlier pull requests, until Support garbage-collects them. The request
  is filed once for the whole portfolio from traction-control's backlog; mark
  this done when an old hash returns 404 here. Never push an old clone's
  history back. **Requires human:** file (or confirm filed) the GitHub Support purge request.

## In Progress

- [ ] [manual:2026-06-29] Complete AirPlay tunnel integration: establish the
  US-server-to-home-LAN route, reflect `_airplay._tcp`/`_raop._tcp` mDNS only
  between the WireGuard interface and the isolated TV network, and verify from
  macbook-air, iphone13-mini, and iphone14-pro. An example reflector config is in
  `config/avahi/`. **Requires human:** configure the live route, firewall and reflector with sudo and
  verify from the three devices.

## Done

- [x] [manual:2026-12-23] **Run CI jobs only when relevant files change.** No change needed: CI here is short lint or validation, so a detection job would cost as much as it skips.
