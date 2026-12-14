#!/bin/sh
[ "${1:-}" = snapshot ] || exit 1
cat "$BSDRUNNER_VPN_DNS_SNAPSHOT_FILE"
