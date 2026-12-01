#!/usr/bin/env bash
set -Eeuo pipefail

# Manage the host-side export proxy for MetaCubeXD.
#
# This only writes shell environment variables; it does not change routing,
# apt, Docker or transparent-proxy rules.

APP_DIR=${APP_DIR:-/opt/metacubexd}
PROFILE_DIR=${PROFILE_DIR:-/etc/profile.d}
PROFILE_FILE=${PROFILE_FILE:-$PROFILE_DIR/metacubexd-proxy.sh}
PROXY_PORT=${PROXY_PORT:-7890}
ACTION=${1:-status}

die() {
  echo "error: $*" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage: sudo metacubexd-host-proxy {on|off|status}

  on      Write $PROFILE_FILE
  off     Remove $PROFILE_FILE
  status  Show the current state

Environment:
  APP_DIR       MetaCubeXD install directory (default: $APP_DIR)
  PROFILE_DIR   Profile directory (default: $PROFILE_DIR)
  PROXY_PORT    mihomo mixed port (default: $PROXY_PORT)
EOF
}

read_lan_cidr() {
  local cidr=""
  if [[ -f "$APP_DIR/.env" ]]; then
    cidr=$(sed -n 's/^LAN_CIDR=//p' "$APP_DIR/.env" | tail -n1)
  fi
  printf '%s\n' "${cidr:-192.168.0.0/16}"
}

require_root() {
  # Allow tests to point PROFILE_DIR at a temporary directory.
  if [[ "$PROFILE_DIR" == "/etc/profile.d" && ${EUID:-$(id -u)} -ne 0 ]]; then
    die "run as root: sudo $0 $ACTION"
  fi
}

check_port() {
  if command -v ss >/dev/null 2>&1 &&
    ! ss -lnt 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${PROXY_PORT}$"; then
    echo "warning: mihomo mixed port ${PROXY_PORT} is not listening" >&2
  fi
}

shell_hint() {
  cat <<EOF

New login shells will use the proxy automatically.
For the current shell:

  source $PROFILE_FILE

Disable:

  sudo metacubexd-host-proxy off
  unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
EOF
}

case "$ACTION" in
  on)
    require_root
    lan_cidr=$(read_lan_cidr)
    install -d -m 0755 "$PROFILE_DIR"
    cat >"$PROFILE_FILE" <<EOF
# Managed by MetaCubeXD. Disable with: sudo metacubexd-host-proxy off
export http_proxy="http://127.0.0.1:${PROXY_PORT}"
export https_proxy="http://127.0.0.1:${PROXY_PORT}"
export all_proxy="socks5h://127.0.0.1:${PROXY_PORT}"
export no_proxy="localhost,127.0.0.1,::1,${lan_cidr}"

export HTTP_PROXY="\$http_proxy"
export HTTPS_PROXY="\$https_proxy"
export ALL_PROXY="\$all_proxy"
export NO_PROXY="\$no_proxy"
EOF
    chmod 0644 "$PROFILE_FILE"
    check_port
    echo "Host proxy enabled: $PROFILE_FILE"
    shell_hint
    ;;
  off)
    require_root
    rm -f "$PROFILE_FILE"
    echo "Host proxy disabled: $PROFILE_FILE removed"
    cat <<EOF

For the current shell:

  unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY no_proxy
EOF
    ;;
  status)
    echo "profile: $PROFILE_FILE"
    if [[ -f "$PROFILE_FILE" ]]; then
      echo "state:   enabled"
      grep -E '^(export )?(http_proxy|https_proxy|all_proxy|no_proxy)=' "$PROFILE_FILE" ||
        true
    else
      echo "state:   disabled"
    fi
    echo "port:    $PROXY_PORT"
    if command -v ss >/dev/null 2>&1; then
      ss -lnt 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${PROXY_PORT}$" &&
        echo "listen:  yes" || echo "listen:  no"
    else
      echo "listen:  unknown (ss not installed)"
    fi
    echo "current shell:"
    env | grep -iE '^(http_proxy|https_proxy|all_proxy|no_proxy)=' || true
    ;;
  -h | --help | help)
    usage
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac
