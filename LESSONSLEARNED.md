# LESSONSLEARNED.md

Tracked durable lessons for `pit-box`.
Unlike `CHATHISTORY.md`, this file should keep only reusable lessons that should change how future sessions work in this repo.

## How To Use

- Read this file after `AGENTS.md` and before `CHATHISTORY.md` when resuming work.
- Add lessons that generalize beyond a single session.
- Keep entries concise and action-oriented.
- Do not use this file for transient status updates or full session logs.

## Lessons

- Tracked example network values must be intentionally non-routable and must
  not match deployment values. Use IANA documentation ranges and enforce that
  boundary in validation; merely choosing a different private-LAN address is
  not a durable safeguard.
- A remote AirPlay control API and remote AirPlay casting are separate paths.
  Keep ADB reachable only by the controller host; route AirPlay media to an
  isolated TV network and reflect mDNS only across the trusted WireGuard and TV
  interfaces. An HTTPS API does not make routed AirPlay discovery work and
  cannot prevent same-LAN guests from contacting the receiver.
- User-run privileged recovery workflows exposed through WebTerm should appear as
  a single guarded home-page button whenever practical. The button should call a
  narrow API endpoint that runs one ordered command and reports its output, not
  require manual command-by-command transcription.
- Before adding a new reverse proxy (nginx, caddy, etc.) for a web service, check what is already listening on port 80/443 with `ss -tlnp | grep ':80\|:443'` and `systemctl list-units --type=service --state=running | grep -iE 'http|web|caddy|apache'`. This machine runs Caddy as the wiring-harness reverse proxy; all new internal services should be wired in via a Caddyfile.d drop-in rather than installing a competing proxy.

- Document the repository around its real execution, curation, or integration flow instead of only the top-level folder list.
- Keep local-only, private, reference-only, or generated boundaries explicit so published or runtime behavior is not confused with offline material or non-committable inputs.
- Re-run repo-appropriate validation after changing generated artifacts, diagrams, workflows, or other CI-facing files so formatting and compatibility issues are caught before push.
- `secrets/`, `build/`, and `dist/` are gitignored runtime outputs — never commit their contents. Only `.gitkeep` and usage documentation inside `secrets/` belong in version control. If any real key or IP address leaks into a commit, treat it as compromised immediately and rotate before anything else.
- When bootstrapping SSH access for a new client (e.g. iPhone), generate a dedicated ed25519 key pair, add the public key to `~/.ssh/authorized_keys`, and transfer the private key to the device via the snowbridge SMB share. Delete the key from the share immediately after import. Never reuse server host keys as client identity keys.
- Apply pit-box SSH hardening (key-only, no password auth, no root login) via `/etc/ssh/sshd_config.d/90-pit-box-hardening.conf` before exposing sshd to any network.
- Prefer generating the custom ttyd web page from the locally installed ttyd assets instead of treating `index.html` as a static artifact. The helper toolbar is sensitive to ttyd's bundled HTML shape, so install/rebuild flows should regenerate `/etc/pit-box/webterm/index.html` against the current ttyd version, with the repo copy only as a safety fallback.
- Applying the shared Clockwork themes to WebTerm requires all three layers to
  stay aligned: the repo-owned Caddy site must import wiring-harness's
  `portfolio_chrome` route, both the dynamic ttyd injection and fallback page
  must load the shared theme assets, and xterm's `options.theme` must be updated
  from the semantic CSS tokens because recoloring the surrounding DOM alone
  does not recolor xterm's canvas.
- In ttyd's generated page, injected scripts can run before ttyd creates
  `#terminal-container`. Toolbar code that wraps or resizes the terminal should
  watch for that DOM node and dispatch a resize event after font-size changes so
  xterm refits to the visible viewport.
- For WebTerm zoom, prefer changing xterm's `fontSize` option through
  `window.term` instead of CSS-transforming `#terminal-container`. Transforming
  the canvas can create side gutters and clipped columns because xterm's fit
  calculation still uses the untransformed layout box.
- For WebTerm page navigation buttons, remember the real service runs inside
  tmux. Drive tmux copy-mode through its key bindings (prefix+PageUp to enter
  copy-mode, PageDown/Escape while in copy-mode, and Ctrl-Up/Ctrl-Down for
  line scrolling) first, then keep xterm line scrolling and DOM viewport sync
  only as fallbacks for non-tmux render tests. xterm scrollback can be empty
  while tmux owns the visible history.
- Distinguish WebTerm browser-client detach from tmux-window kill. When a
  visible-window kill is requested, send tmux's guarded `prefix+&` action
  through that exact browser WebSocket so it targets the window visible in
  that client; do not use `prefix d`, which only detaches the browser client.
  Label the action as a window kill and retain a visible two-tap confirmation.
- Mobile browsers can block direct Clipboard API reads and cannot reliably
  select terminal canvas text. WebTerm clipboard controls should provide a
  native textarea panel backed by xterm scrollback for selection/copy and a
  visible-terminal DOM fallback plus a manual paste/send fallback when
  `navigator.clipboard.readText()` is denied.
- Run mobile WebTerm clipboard reads from the browser's normal `click` event,
  not the toolbar's pointer-up fast path; WebKit can reject asynchronous
  clipboard access outside that event. Keep denied-read paste fallback visibly
  distinct from the select/copy panel so users know to use native paste and
  then send.
- Send tmux prefix shortcuts as one WebTerm input frame. A delay between
  the prefix and command lets other terminal input intervene; the command
  can then land as a literal letter in the foreground app. Verify next/prev
  with the terminal focused as well as with a fresh browser connection.
- Mobile WebTerm toolbar buttons should handle touch/pointer activation in
  addition to normal `click`; terminal canvases and mobile browser chrome can
  make click-only handlers feel intermittent even when the desktop path works.
- Ordinary mobile WebTerm toolbar buttons should prevent focus theft on
  pointer-down and refocus xterm after activation so the phone keyboard stays
  open. Clipboard select/paste panels are exceptions because they manage a
  native textarea.
- Do not auto-focus or auto-select the full WebTerm select/copy fallback
  textarea. Large programmatic textarea selections can make mobile browsers
  zoom aggressively; enforce the intended mobile viewport scale.
- Mobile WebTerm finger scrolling should be an explicit terminal gesture, not
  only native browser scrolling on `.xterm-viewport`. The loopback WebTerm API
  handles scroll for all foreground states: Codex/node gets Ctrl-Up/Ctrl-Down,
  everything else enters tmux copy-mode. Do NOT gate the touch-scroll handler on
  `isXtermMouseEventsActive()` / `.xterm.enable-mouse-events` — `ttyd_session.sh`
  sets `tmux mouse on` unconditionally, which permanently asserts that flag and
  silently disables the entire touch-scroll path. Let the API decide how to scroll.
  Cover both `touch*` and pointer events because mobile browser event delivery
  differs by engine and embedded terminal focus state. Use coordinate-based
  stage hit testing as a fallback because terminal canvas events can be
  retargeted. Keep xterm/DOM viewport synchronization as a fallback for
  generated-page tests.
- In WebTerm touch-scroll handlers, call `event.stopPropagation()` at the very
  start of `moveTerminalTouchScroll` — before the minimum-delta guard — so xterm's
  mouse-event pipeline never receives any terminal touch-move, regardless of
  gesture size. Stopping propagation only after crossing the threshold lets small
  moves reach xterm, which then sends mouse events to tmux; after our API enters
  copy-mode, xterm's `pointerup` mouse-up exits copy-mode and causes the
  frozen/snapping effect. Also stop propagation on `pointerup`/`touchend` when a
  tmux scroll was initiated (`touchScroll.tmuxStarted`) so xterm's pointer-up
  doesn't silently exit copy-mode either.
- When the mobile keyboard opens, always scroll the WebTerm to the terminal bottom,
  even when tmux copy-mode is active. Gate on keyboard inset (`next > 0`) only, not
  on `!tmuxCopyModeLikely`. When copy-mode is active, call `bottomTmuxCopyMode()`
  first and delay `scrollXtermToBottom` by ~300 ms to allow copy-mode exit and
  redraw before the scroll.
- Mobile WebTerm fixed-position layouts should account for the on-screen
  keyboard with `visualViewport`: raise the terminal stage and bottom toolbar by
  the keyboard inset, refit xterm, and scroll the xterm viewport to the bottom
  when not in tmux copy-mode so the current prompt stays visible.
- Mobile WebTerm landscape layout needs its own compact toolbar sizing. A
  portrait-height three-row toolbar can consume nearly the entire screen after
  rotation; switch to a short horizontal-scroller toolbar under low viewport
  heights. Keep each button group horizontal in that compact landscape mode:
  stacking a group vertically inside the short toolbar can push lower controls
  such as the guarded `-win` kill button out of view.
- WebTerm select/copy fallback panels should use a full-screen native textarea
  on phones. Half-height floating panels leave too little usable text area once
  mobile browser chrome, safe areas, and the terminal toolbar are present.
- The WebTerm select panel textarea must be focused (with `inputmode="none"`) to
  be touch-scrollable on iOS. iOS Safari will not scroll an unfocused textarea
  inside a `position: fixed` container via touch. `inputmode="none"` prevents the
  keyboard from appearing on focus while still enabling touch-scroll and text
  selection. Do not focus without setting `inputmode="none"` first — the prior
  lesson about not auto-focusing still applies (bare focus causes aggressive zoom).
- Do not rely only on native fixed-position textarea scrolling for the WebTerm
  select panel. Install an explicit
  touch-scroll handler on the clip textarea so iOS can scroll the panel even
  when its native fixed-textarea behavior is unreliable.
- WebTerm Home smart deploy must compare the installed terminal page with both
  current dynamic toolbar injection and the fallback HTML. Comparing only the
  home page, tmux wrapper, and service unit misses toolbar-only changes. The
  advanced rebuild ttyd control remains the explicit force-rebuild path.
- When the web terminal uses both static pages and a loopback API, install and rebuild flows must deploy them together. Rebuilding only ttyd leaves the home page and live-terminal state UI stale even if the terminal itself updates.
- When a rebuild script is likely to be run from inside WebTerm, restart
  `ttyd` last. Restarting `ttyd` kills the browser terminal that is running the
  script, so any coupled API restart, service-file copy, or health check placed
  after the ttyd restart will never run.
- After restarting `pit-box-api`, poll the loopback endpoint for readiness
  instead of probing once. systemd can report a successful restart before the
  Python HTTP server has bound the port, producing a transient HTTP `000` even
  though the service is about to become healthy.
- When deriving "live terminals" from tmux, filter grouped sessions by the configured base session group as well as the `pb-` prefix. Shared hosts can have unrelated `pb-*` sessions, and the home page should not report them.
- When browser code falls back between pit-box API endpoints, treat non-2xx `fetch()` responses as failures explicitly. `fetch()` resolves on HTTP 404/500, and the home page can silently render empty state instead of falling back if the code only handles network errors.
- When serving ttyd's generated terminal page from a subpath such as `/term`,
  remember ttyd derives `/token` and `/ws` from `window.location.pathname`.
  The Caddy route must strip the subpath for `/term/token` and `/term/ws`, or
  the browser can render a blank terminal page after the token request 404s.
  Toolbar WebSocket interception should preserve ttyd's chosen base path and
  let Caddy handle the strip-prefix behavior.
- If WebTerm starts opening overlapping `/ws` sockets and dropping the older one while `ttyd.service` stays healthy, treat it as browser-side transport churn first. For this mTLS + WireGuard terminal page, clearing `Alt-Svc` in the WebTerm Caddy route keeps mobile browsers off HTTP/3 and has been more stable than advertising alternate transports.
- When using per-browser grouped tmux sessions, sync the disconnecting session's current window back to the base session before killing it. Otherwise every reconnect starts from the base session's stale default window, usually `0`.
- Per-browser WebTerm grouped tmux sessions must trap `EXIT`, `HUP`, `INT`, and `TERM`, and the `tmux attach-session` line must tolerate a disconnect exit such as SIGHUP. Otherwise `set -e` skips cleanup, stale `pb-*` sessions accumulate, and later browser reconnect behavior becomes unreliable.
- Keep `WEBTERM_TMUX_SESSION` explicit in local `settings.env` and aligned with downstream launchers such as `session-control`. If WebTerm opens a plain shell while another tool created the intended window, inspect the live `ttyd.service` and `pit-box-api.service` `ExecStart` lines; a stale generated unit may still attach browsers/API calls to the old base tmux session.
- The canonical private hostnames for `pit-box` browser/admin surfaces belong in
  the sibling `wiring-harness` site registry. `settings.env` can keep local
  overrides for emergencies, but render/install flows should resolve
  `pit-box-webterm` and `pit-box-cockpit` from the shared registry first so the
  host inventory, DNS, and certificates stay aligned.
- A WebTerm helper for modifier keys must transform printable terminal input
  frames, not send a standalone Shift byte; terminals do not have one. A Shift
  toggle stays active across printable keys until tapped off. Keep the generated
  ttyd injection and fallback HTML in sync, show the on/off state, transform
  ttyd's binary input frames as well as toolbar text frames, and leave control
  sequences and multi-character paste frames untouched.
- When rebuilding a repo-owned Caddy route, recognize both absolute and
  relative `Caddyfile.d` imports. Treat a missing expected drop-in as drift so
  the smart rebuild reinstalls it instead of reporting everything up to date.
- When a browser surface moves from a repo-owned Caddy drop-in to
  `wiring-harness-caddy`, remove the old `/etc/caddy/Caddyfile.d/*.caddy`
  snippet before validating or reloading Caddy. Duplicate site blocks can block
  unrelated Caddy rebuilds, such as a WebTerm route refresh.
- The official Apache Guacamole Docker image runs as UID/GID `1001:1001`.
  On Fedora/Podman with SELinux, bind-mounted Guacamole config should use a
  private container label such as `:Z` and be owned by that container UID/GID
  rather than root-only permissions.
- Service login credentials introduced in `pit-box` should resolve through the
  sibling `auto-pass` repo where possible. Keep direct password settings as
  ignored emergency fallbacks, not the normal source of truth.
- The WebTerm select/copy clip panel must not cover the toolbar. `#pb-clip-panel`
  uses `inset: 0` by default, which places it over the toolbar and blocks toolbar
  buttons (zoom, font size, etc.) even though `pb-sel-mode` is active. Fix:
  constrain the clip panel's bottom to `calc(var(--pb-toolbar-h) + var(--pb-keyboard-offset) + env(safe-area-inset-bottom))`
  and raise `#pb-toolbar` z-index above the panel so toolbar controls remain
  reachable in all overlay states. Including `env(safe-area-inset-bottom)` is
  essential — the toolbar's `padding-bottom: max(6px, env(safe-area-inset-bottom))`
  makes its actual rendered height exceed `--pb-toolbar-h` on iPhones with a home
  bar, so the clip panel would overlap the first toolbar row (where A-/A+ live)
  if the safe area offset is omitted.
- The WebTerm select panel textarea must use the terminal font size exactly, both
  on open and in `applyFontSize`. A `Math.max(16, ...)` floor there makes `A-`
  appear dead over most of the 6-30pt range. Select mode prevents iOS focus zoom
  with `maximum-scale=1.0` (re-applied even when replacing a paste panel); keep
  the 16px floor only in paste mode, which unlocks viewport zoom. While the select
  panel is open, toolbar taps must not refocus the hidden terminal.
- WebTerm font size has two inputs, the toolbar buttons and pinch. Verify both in
  both the terminal and the select panel; a fix tested only through the buttons
  can leave pinch dead.
- WebTerm control selectors must not use attribute names the shared theme sets.
  `theme.js` puts `data-font` on `<html>`, so `closest('[data-font]')` matched
  every tap, set the font size to `NaN`, swallowed the event, and disabled touch
  scrolling. Browser checks of themed pages must serve the real `/_portfolio/`
  assets and tap non-control areas; with those assets 404ing the bug is invisible.
- When validating scripts that support `WEBTERM_ENV_SUFFIX`, check the
  suffix-aware service/container variables or rendered-name construction rather
  than only prod literals. Dev/prod Quadlet names such as
  `pit-box-guacamole${WEBTERM_ENV_SUFFIX}.service` should remain verifiable
  without causing false validation failures.
- A Webterm host switcher should navigate to the selected host's own Home
  dashboard, not open raw ttyd or create an implicit SSH hop. Render its
  labels and mTLS URLs from the shared Wiring Harness service registry so the
  selector, DNS, and certificate inventory cannot drift.
- `render_configs.sh` / `generate_keys.sh` only support one WireGuard client
  peer. A break-glass backup peer does not require refactoring that pipeline
  into multi-peer support: generate a standalone keypair (`wg genkey`/`wg
  pubkey`, no root needed) into `secrets/backup.*`, hand-render its client
  `.conf` from the existing server pubkey/endpoint/settings, and document the
  allocated tunnel IP in `secrets/README.md` instead of wiring it into the
  tracked render pipeline. It still must be activated as a live server peer
  (`wg set` / edit `/etc/wireguard/wg0.conf`, requires sudo) *before* it's
  needed — a backup peer that is only staged, not active, is useless once the
  primary client is actually lost, since there is then no remote path to add
  a peer to the live server.
- The `guacamole-home` directory (`/etc/pit-box/remote-desktop/guacamole-home/`)
  must be installed by `install_remote_desktop_gateway.sh` (or
  `pit-box-rebuild-guacamole`). Without it the bind-mount into the container is
  empty, Guacamole cannot write `guacamole.properties` (volume is read-only), and
  it falls back to the default `guacd` hostname instead of `pit-box-guacd`,
  causing all desktop connections to fail with `UnknownHostException: guacd`.
- The `pit-box-guacamole` Podman network uses aardvark-dns for container name
  resolution. If `pit-box-guacamole` is restarted independently of `pit-box-guacd`
  (e.g. by the install script), aardvark-dns can lose the `pit-box-guacd` DNS
  record without the guacd container exiting — the guacd process stays alive but
  becomes unresolvable. Symptom: `UnknownHostException: pit-box-guacd` (note:
  the resolved hostname, not the default `guacd`). Fix: `sudo systemctl restart
  pit-box-guacd.service pit-box-guacamole.service` to re-register both containers
  with aardvark-dns. The netavark WARN `UNKNOWN_SOURCE: '10.89.2.0/24' is not in
  any zone` during teardown is benign — it reflects the hardened firewalld zone
  layout and does not indicate a real fault.
- A reverse-proxied Cockpit login page returning HTTP 200 does not verify the
  authenticated session path. Cockpit separately validates the browser Origin
  on its WebSocket handshake, so a missing `/etc/cockpit/cockpit.conf` can let
  login succeed and then immediately show a connection failure with
  `received request from bad Origin` in the Cockpit journal. Authorize the
  external HTTPS hostname under `[WebService] Origins`, set
  `ProtocolHeader = X-Forwarded-Proto` and
  `ForwardedForHeader = X-Forwarded-For`, then verify an actual post-login
  WebSocket session rather than only fetching the HTML shell.
- `Restart=on-failure` is insufficient for Guacamole's lost-aardvark-DNS mode:
  both containers remain active while new connections fail. Monitor name
  resolution from inside the Guacamole container and restart guacd plus
  Guacamole together only when that check fails; a healthy-session-safe probe
  must not use unconditional periodic restarts.
- A guacd `User is not responding` disconnect on mobile Safari is a client
  heartbeat failure, not Guacamole's authentication-token expiry. Safari may
  suspend the page while backgrounded, and the server cannot safely extend
  that fixed liveness exchange. Preserve the xrdp desktop across disconnects,
  make the Guacamole `api-session-timeout` separately configurable, and verify
  reconnection reaches the same xrdp display before treating the desktop as
  logged out.
- Guacamole's `InMemoryAuthenticationFailureTracker` logs the direct TCP
  connection IP, not the `X-Forwarded-For` header. All browser traffic reaches the
  Guacamole container through Caddy → Podman NAT, so failed-auth entries always
  show `10.89.2.1` (the `pit-box-guacamole` Podman bridge gateway) regardless of
  the real client. Correlate against the success-auth event format
  `authenticated from [<real-client-ip>, 10.89.2.1]` to identify the true source.
  A single failure entry at 1/5 from `10.89.2.1` with no corresponding success
  means a mistyped password from whatever VPN/LAN client last logged in — not an
  external LAN probe.
- Files installed into `/etc` inherit `etc_t`, and SELinux denies `{ entrypoint }`
  on that type, so xrdp cannot exec a custom session wrapper there. Label the
  wrapper `bin_t` with `semanage fcontext` plus `restorecon` in the installer. The
  symptom is a login that succeeds followed by "disconnected", with `errno: 13`
  in the xrdp-sesman journal; read that log before suspecting credentials.
- Rendered Guacamole config carries a hash of the auto-pass password. After
  rotating that credential, re-render and reinstall the gateway or the web login
  fails with correct credentials.

- `Restart=on-failure` does not restart a unit that exits cleanly on SIGTERM.
  A user-wide SIGTERM took down ttyd, pit-box-api, the user manager and tmux
  four times in one hour on 2026-11-02 and left WebTerm dead until started by
  hand. WebTerm units use `Restart=always` (the units are generated by
  `scripts/render_configs.sh`, not copied from `configs/webterm/*.example`);
  `scripts/validate.sh` enforces both. tmux sessions run as the same user and
  still die with a user-wide kill.
- To find who sends an unexplained SIGTERM, run a canary as the affected user
  that blocks SIGTERM and logs `siginfo.si_pid` plus the sender's parent chain
  (`signal.sigtimedwait`); the journal and audit log do not record the sender.
  Here the sender was a test or mutation run whose mocked process had
  `pid == 1`: `os.killpg(1, sig)` is `kill(-1, sig)` and signals every process
  the user owns (`int(MagicMock())` is 1). Guard any `killpg(proc.pid)` so a
  pid of 1 or less, or a non-`int`, is never signalled (fixed in crew-chief
  #87).
- Size the WebTerm stage from the toolbar's rendered border-box height, not a
  hard-coded value or `min-height`. A fixed reservation left blank rows under
  the buttons, and ttyd's content-box sizing made the generated toolbar taller
  than the reservation, covering the terminal's bottom edge.
- When a WebTerm panel covers the terminal, check every toolbar control against
  that mode. The page buttons kept driving the hidden terminal while the select
  panel was open.
