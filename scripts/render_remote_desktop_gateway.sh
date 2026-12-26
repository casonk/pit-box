#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SETTINGS_FILE="$ROOT_DIR/settings.env"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --settings)
      SETTINGS_FILE="$2"
      [[ "$SETTINGS_FILE" = /* ]] || SETTINGS_FILE="$ROOT_DIR/$SETTINGS_FILE"
      shift 2
      ;;
    *) echo "Unknown argument: $1" >&2; exit 1;;
  esac
done

# shellcheck source=/dev/null
source "$ROOT_DIR/scripts/site_registry.sh"

require_var() {
  local v="$1"
  [[ -n "${!v:-}" ]] || { echo "Missing required variable: $v" >&2; exit 1; }
}

xml_escape() {
  local value="$1"
  value="${value//&/&amp;}"
  value="${value//</&lt;}"
  value="${value//>/&gt;}"
  value="${value//\"/&quot;}"
  value="${value//\'/&apos;}"
  printf '%s' "$value"
}

[[ -f "$SETTINGS_FILE" ]] || { echo "Missing settings file: $SETTINGS_FILE" >&2; exit 1; }
# shellcheck source=/dev/null
source "$SETTINGS_FILE"

WEBTERM_ENV_SUFFIX="${WEBTERM_ENV_SUFFIX:-}"
BUILD_DIR="$ROOT_DIR/build/remote-desktop${WEBTERM_ENV_SUFFIX}"
GUAC_HOME="$BUILD_DIR/guacamole-home"

: "${REMOTE_DESKTOP_WEB_ENABLED:?Missing REMOTE_DESKTOP_WEB_ENABLED}"

if [[ "$REMOTE_DESKTOP_WEB_ENABLED" != "true" ]]; then
  echo "REMOTE_DESKTOP_WEB_ENABLED is not 'true'. Skipping Safari remote desktop render."
  exit 0
fi

if [[ -z "${REMOTE_DESKTOP_WEB_HOSTNAME:-}" ]]; then
  populate_site_hostname "$ROOT_DIR" "pit-box-remote-desktop" REMOTE_DESKTOP_WEB_HOSTNAME
fi
if [[ -z "${REMOTE_DESKTOP_HOSTNAME:-}" ]]; then
  if registry_hostname="$(resolve_registry_hostname "$ROOT_DIR" "pit-box-rdp" 2>/dev/null)" && [[ -n "$registry_hostname" ]]; then
    REMOTE_DESKTOP_HOSTNAME="$registry_hostname"
    export REMOTE_DESKTOP_HOSTNAME
  fi
fi

for var in CADDY_CERTS_DIR REMOTE_DESKTOP_WEB_HOSTNAME REMOTE_DESKTOP_WEB_PORT REMOTE_DESKTOP_PORT WG_SERVER_TUNNEL_IP; do
  require_var "$var"
done

REMOTE_DESKTOP_BIND_ADDRESS="${REMOTE_DESKTOP_BIND_ADDRESS:-$WG_SERVER_TUNNEL_IP}"
REMOTE_DESKTOP_GUACAMOLE_IMAGE="${REMOTE_DESKTOP_GUACAMOLE_IMAGE:-docker.io/guacamole/guacamole:1.6.0}"
REMOTE_DESKTOP_GUACD_IMAGE="${REMOTE_DESKTOP_GUACD_IMAGE:-docker.io/guacamole/guacd:1.6.0}"
REMOTE_DESKTOP_WEB_SESSION_TIMEOUT_MINUTES="${REMOTE_DESKTOP_WEB_SESSION_TIMEOUT_MINUTES:-1440}"

if [[ ! "$REMOTE_DESKTOP_WEB_SESSION_TIMEOUT_MINUTES" =~ ^[1-9][0-9]*$ ]]; then
  echo "REMOTE_DESKTOP_WEB_SESSION_TIMEOUT_MINUTES must be a positive integer." >&2
  exit 1
fi

credential_exports="$(
  "$ROOT_DIR/scripts/resolve_remote_desktop_password.py" \
    --entry "${REMOTE_DESKTOP_WEB_PASSWORD_KEEPASS_ENTRY:-}" \
    --profile "${REMOTE_DESKTOP_WEB_PASSWORD_KEEPASS_PROFILE:-}" \
    --env-file "${REMOTE_DESKTOP_WEB_AUTO_PASS_ENV_FILE:-}" \
    --user "${REMOTE_DESKTOP_WEB_USER:-}" \
    --fallback-password "${REMOTE_DESKTOP_WEB_PASSWORD:-}"
)"
eval "$credential_exports"

password_hash="$REMOTE_DESKTOP_WEB_PASSWORD_HASH"

mkdir -p "$GUAC_HOME"
chmod 700 "$BUILD_DIR" "$GUAC_HOME"

cat > "$GUAC_HOME/guacamole.properties" <<EOF
guacd-hostname: pit-box-guacd${WEBTERM_ENV_SUFFIX}
guacd-port: 4822
api-session-timeout: ${REMOTE_DESKTOP_WEB_SESSION_TIMEOUT_MINUTES}
user-mapping: /etc/guacamole/user-mapping.xml
EOF

user_escaped="$(xml_escape "$REMOTE_DESKTOP_WEB_USER")"
host_escaped="$(xml_escape "$REMOTE_DESKTOP_BIND_ADDRESS")"
port_escaped="$(xml_escape "$REMOTE_DESKTOP_PORT")"

cat > "$GUAC_HOME/user-mapping.xml" <<EOF
<user-mapping>
  <authorize username="${user_escaped}" password="${password_hash}" encoding="sha256">
    <connection name="Pit Box Desktop">
      <protocol>rdp</protocol>
      <param name="hostname">${host_escaped}</param>
      <param name="port">${port_escaped}</param>
      <param name="security">any</param>
      <param name="ignore-cert">true</param>
    </connection>
  </authorize>
</user-mapping>
EOF
chmod 600 "$GUAC_HOME/user-mapping.xml"

cat > "$BUILD_DIR/docker-compose.yml" <<EOF
services:
  guacd:
    image: ${REMOTE_DESKTOP_GUACD_IMAGE}
    restart: unless-stopped

  guacamole:
    image: ${REMOTE_DESKTOP_GUACAMOLE_IMAGE}
    depends_on:
      - guacd
    restart: unless-stopped
    environment:
      GUACD_HOSTNAME: guacd
      GUACD_PORT: "4822"
      GUACAMOLE_HOME: /etc/guacamole
      WEBAPP_CONTEXT: ROOT
    volumes:
      - ./guacamole-home:/etc/guacamole:ro,Z
    ports:
      - "127.0.0.1:${REMOTE_DESKTOP_WEB_PORT}:8080"
EOF

cat > "$BUILD_DIR/pit-box-guacamole${WEBTERM_ENV_SUFFIX}.network" <<EOF
[Network]
NetworkName=pit-box-guacamole${WEBTERM_ENV_SUFFIX}
EOF

cat > "$BUILD_DIR/pit-box-guacd${WEBTERM_ENV_SUFFIX}.container" <<EOF
[Unit]
Description=Guacamole Daemon (guacd)${WEBTERM_ENV_SUFFIX}
After=network-online.target

[Container]
Image=${REMOTE_DESKTOP_GUACD_IMAGE}
ContainerName=pit-box-guacd${WEBTERM_ENV_SUFFIX}
Network=pit-box-guacamole${WEBTERM_ENV_SUFFIX}.network

[Service]
Restart=on-failure
TimeoutStartSec=60

[Install]
WantedBy=multi-user.target
EOF

cat > "$BUILD_DIR/pit-box-guacamole${WEBTERM_ENV_SUFFIX}.container" <<EOF
[Unit]
Description=Apache Guacamole${WEBTERM_ENV_SUFFIX}
Requires=pit-box-guacd${WEBTERM_ENV_SUFFIX}.service
After=pit-box-guacd${WEBTERM_ENV_SUFFIX}.service network-online.target

[Container]
Image=${REMOTE_DESKTOP_GUACAMOLE_IMAGE}
ContainerName=pit-box-guacamole${WEBTERM_ENV_SUFFIX}
Environment=GUACD_HOSTNAME=pit-box-guacd${WEBTERM_ENV_SUFFIX}
Environment=GUACD_PORT=4822
Environment=GUACAMOLE_HOME=/etc/guacamole
Environment=WEBAPP_CONTEXT=ROOT
Volume=/etc/pit-box${WEBTERM_ENV_SUFFIX}/remote-desktop/guacamole-home:/etc/guacamole:ro,Z
PublishPort=127.0.0.1:${REMOTE_DESKTOP_WEB_PORT}:8080
Network=pit-box-guacamole${WEBTERM_ENV_SUFFIX}.network

[Service]
Restart=on-failure
TimeoutStartSec=120

[Install]
WantedBy=multi-user.target
EOF

cat > "$BUILD_DIR/pit-box-guacamole-health${WEBTERM_ENV_SUFFIX}.service" <<EOF
[Unit]
Description=Guacamole gateway health check${WEBTERM_ENV_SUFFIX}
Wants=pit-box-guacd${WEBTERM_ENV_SUFFIX}.service pit-box-guacamole${WEBTERM_ENV_SUFFIX}.service
After=pit-box-guacd${WEBTERM_ENV_SUFFIX}.service pit-box-guacamole${WEBTERM_ENV_SUFFIX}.service

[Service]
Type=oneshot
Environment=GUACD_SERVICE=pit-box-guacd${WEBTERM_ENV_SUFFIX}.service
Environment=GUACAMOLE_SERVICE=pit-box-guacamole${WEBTERM_ENV_SUFFIX}.service
Environment=GUACAMOLE_CONTAINER=pit-box-guacamole${WEBTERM_ENV_SUFFIX}
Environment=GUACD_HOSTNAME=pit-box-guacd${WEBTERM_ENV_SUFFIX}
ExecStart=/usr/local/libexec/pit-box-check-guacamole
TimeoutStartSec=90
EOF

cat > "$BUILD_DIR/pit-box-guacamole-health${WEBTERM_ENV_SUFFIX}.timer" <<EOF
[Unit]
Description=Periodically verify Guacamole gateway DNS${WEBTERM_ENV_SUFFIX}

[Timer]
OnBootSec=3min
OnUnitActiveSec=2min
RandomizedDelaySec=15s
AccuracySec=30s
Persistent=true
Unit=pit-box-guacamole-health${WEBTERM_ENV_SUFFIX}.service

[Install]
WantedBy=timers.target
EOF

cat > "$BUILD_DIR/caddy-guacamole${WEBTERM_ENV_SUFFIX}.caddy" <<EOF
https://${REMOTE_DESKTOP_WEB_HOSTNAME} {
	tls ${CADDY_CERTS_DIR}/server.crt ${CADDY_CERTS_DIR}/server.key {
		client_auth {
			mode require_and_verify
			trust_pool file ${CADDY_CERTS_DIR}/ca.crt
		}
	}

	encode zstd gzip
	import portfolio_access_log
	reverse_proxy 127.0.0.1:${REMOTE_DESKTOP_WEB_PORT}

	header {
		X-Content-Type-Options "nosniff"
		X-Frame-Options "SAMEORIGIN"
		Referrer-Policy "no-referrer"
	}
}
EOF

echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/docker-compose.yml"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/guacamole-home/guacamole.properties"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/guacamole-home/user-mapping.xml"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/caddy-guacamole${WEBTERM_ENV_SUFFIX}.caddy"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/pit-box-guacamole${WEBTERM_ENV_SUFFIX}.network"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/pit-box-guacd${WEBTERM_ENV_SUFFIX}.container"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/pit-box-guacamole${WEBTERM_ENV_SUFFIX}.container"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/pit-box-guacamole-health${WEBTERM_ENV_SUFFIX}.service"
echo "Rendered build/remote-desktop${WEBTERM_ENV_SUFFIX}/pit-box-guacamole-health${WEBTERM_ENV_SUFFIX}.timer"
echo "Desktop URL: https://${REMOTE_DESKTOP_WEB_HOSTNAME}/"
echo "Credential source: ${REMOTE_DESKTOP_WEB_PASSWORD_SOURCE:-settings.env}"
