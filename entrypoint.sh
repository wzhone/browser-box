#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:1}"
export VNC_PORT="${VNC_PORT:-5901}"
export WEBSOCKIFY_PORT="${WEBSOCKIFY_PORT:-6081}"
export WIDTH="${WIDTH:-1440}"
export HEIGHT="${HEIGHT:-900}"
export DEPTH="${DEPTH:-24}"
export START_URL="${START_URL:-https://example.com}"
export BASIC_AUTH_USER="${BASIC_AUTH_USER:-browser}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-browser}"
export DBUS_SESSION_BUS_ADDRESS="unix:path=${XDG_RUNTIME_DIR}/bus"
export NO_AT_BRIDGE=1

APP_DIR="${APP_DIR:-/home/browser/.config/browser-box}"
TLS_DIR="${TLS_DIR:-${APP_DIR}/tls}"
AUTH_DIR="${AUTH_DIR:-${APP_DIR}/auth}"
AUTH_FILE="${AUTH_FILE:-${AUTH_DIR}/.htpasswd}"

fail() {
  echo "$*" >&2
  exit 1
}

require_positive_int() {
  local name="$1"
  local value="$2"

  if [[ ! "$value" =~ ^[1-9][0-9]*$ ]]; then
    fail "${name} must be a positive integer."
  fi
}

require_port() {
  local name="$1"
  local value="$2"

  require_positive_int "$name" "$value"

  if (( value > 65535 )); then
    fail "${name} must be between 1 and 65535."
  fi
}

case "$BASIC_AUTH_USER" in
  *:* | *$'\n'* | *$'\r'*)
    echo "BASIC_AUTH_USER must not contain colon or newline characters." >&2
    exit 1
    ;;
esac

case "${TLS_CN:-localhost}" in
  *$'\n'* | *$'\r'* | */*)
    fail "TLS_CN must not contain slash or newline characters."
    ;;
esac

require_port "VNC_PORT" "$VNC_PORT"
require_port "WEBSOCKIFY_PORT" "$WEBSOCKIFY_PORT"
require_positive_int "WIDTH" "$WIDTH"
require_positive_int "HEIGHT" "$HEIGHT"
require_positive_int "DEPTH" "$DEPTH"
require_positive_int "TLS_DAYS" "${TLS_DAYS:-3650}"

mkdir -p \
  "$XDG_RUNTIME_DIR" \
  "$TLS_DIR" \
  "$AUTH_DIR" \
  /home/browser/profile \
  /tmp/.X11-unix \
  /tmp/.ICE-unix \
  /tmp/nginx/client_body \
  /tmp/nginx/proxy \
  /tmp/nginx/fastcgi \
  /tmp/nginx/uwsgi \
  /tmp/nginx/scgi

chmod 1777 /tmp/.X11-unix /tmp/.ICE-unix
chmod 700 "$XDG_RUNTIME_DIR" "$TLS_DIR" "$AUTH_DIR"

if [[ ! -s "${TLS_DIR}/server.crt" || ! -s "${TLS_DIR}/server.key" ]]; then
  openssl req -x509 -nodes -newkey rsa:2048 \
    -days "${TLS_DAYS:-3650}" \
    -subj "/CN=${TLS_CN:-localhost}" \
    -keyout "${TLS_DIR}/server.key" \
    -out "${TLS_DIR}/server.crt"
fi

chmod 600 "${TLS_DIR}/server.key"

if [[ -z "${BASIC_AUTH_PASSWORD:-}" ]]; then
  BASIC_AUTH_PASSWORD="$(openssl rand -base64 18)"
  export BASIC_AUTH_PASSWORD
  cat <<EOF

============================================================
Browser Box login
------------------------------------------------------------
Username : ${BASIC_AUTH_USER}
Password : ${BASIC_AUTH_PASSWORD}
============================================================

EOF
fi

PASSWORD_HASH="$(openssl passwd -apr1 "$BASIC_AUTH_PASSWORD")"
printf '%s:%s\n' "$BASIC_AUTH_USER" "$PASSWORD_HASH" > "$AUTH_FILE"
chmod 600 "$AUTH_FILE"
chmod 600 "${TLS_DIR}/server.key"

nginx -t -c /etc/nginx/nginx.conf

exec /usr/bin/supervisord -c /etc/supervisor/supervisord.conf
