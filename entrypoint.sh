#!/bin/sh
set -eu

: "${VMESS_WSPATH:=/vmess}"
: "${VLESS_WSPATH:=/vless}"

if [ -z "${UUID:-}" ]; then
    echo "UUID environment variable is required." >&2
    exit 1
fi

case "$VMESS_WSPATH" in
    /*) ;;
    *) echo "VMESS_WSPATH must start with /" >&2; exit 1 ;;
esac

case "$VLESS_WSPATH" in
    /*) ;;
    *) echo "VLESS_WSPATH must start with /" >&2; exit 1 ;;
esac

if [ "$VMESS_WSPATH" = "$VLESS_WSPATH" ]; then
    echo "WebSocket paths must be different." >&2
    exit 1
fi

export UUID VMESS_WSPATH VLESS_WSPATH

envsubst '${UUID} ${VMESS_WSPATH} ${VLESS_WSPATH}' \
    < /etc/xray/config.json.template > /etc/xray/config.json

envsubst '${VMESS_WSPATH} ${VLESS_WSPATH}' \
    < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

/usr/local/bin/xray/xray run -test -config /etc/xray/config.json
nginx -t

exec "$@"