#!/bin/sh
[ "${1:-}" = resolver-snapshot ] || exit 1
cat "$BSDRUNNER_VPN_DNS_SNAPSHOT_FILE"
