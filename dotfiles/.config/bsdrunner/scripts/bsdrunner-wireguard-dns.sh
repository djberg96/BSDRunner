#!/bin/sh
# Read-only DNS observations for the WireGuard panel. This does not call the DNS
# backend's "test" action, which persists a last-result record.
set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
dns_backend="$HOME/.config/bsdrunner/scripts/bsdrunner-dns-backend.sh"
if [ "$(id -u)" != 0 ] && [ "${BSDRUNNER_VPN_DNS_TEST_MODE:-}" = 1 ]; then
    PATH="${BSDRUNNER_VPN_DNS_TEST_PATH:?}:$PATH"
    dns_backend="${BSDRUNNER_VPN_DNS_TEST_BACKEND:?}"
fi
error() { jq -cn --arg message "$1" '{ok:false,message:$message}'; exit 1; }
summary() {
    [ -f "$dns_backend" ] || error 'BSDRunner DNS status is unavailable.'
    snapshot="$(sh "$dns_backend" resolver-snapshot 2>/dev/null)" || error 'Unable to read BSDRunner DNS status.'
    printf '%s' "$snapshot" | jq -e '.ok == true and (.resolver | type == "object")' >/dev/null 2>&1 || error 'BSDRunner DNS status was invalid.'
    work="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-vpn-dns.XXXXXXXX")" || error 'Unable to collect DNS status.'
    trap 'rm -rf "$work"' EXIT HUP INT TERM
    printf '%s' "$snapshot" > "$work/dns.json"
    jq -r '(.resolver.nameservers[]? | select(. != "127.0.0.1" and . != "::1")), (if .resolver.local_active and .service.running then .resolver.forwarders[]? | select(.zone == ".") | .targets[]? else empty end)' "$work/dns.json" > "$work/targets"
    : > "$work/routes"
    while IFS= read -r target; do
        [ -n "$target" ] || continue
        address="${target%%@*}"
        address="${address%%#*}"
        interface=""
        case "$address" in
            *[!0123456789abcdefABCDEF.:]*|'') ;;
            *:*) interface="$(route -n get -inet6 "$address" 2>/dev/null | awk '$1 == "interface:" {print $2; exit}')" ;;
            *.*) interface="$(route -n get -inet "$address" 2>/dev/null | awk '$1 == "interface:" {print $2; exit}')" ;;
        esac
        jq -cn --arg target "$target" --arg interface "$interface" '{target:$target,interface:$interface}' >> "$work/routes"
    done < "$work/targets"
    routes="$(jq -sc '.' "$work/routes")"
    jq -c --argjson routes "$routes" '{ok:true,local_active:(.resolver.local_active // false),local_running:(.service.running // false),nameservers:(.resolver.nameservers // []),forwarders:([.resolver.forwarders[]? | select(.zone == ".")]),local_zones:([.resolver.forwarders[]? | select(.zone != ".") | .zone] | unique),routes:$routes}' "$work/dns.json"
}
check_dns() {
    command -v drill >/dev/null 2>&1 || error 'DNS check requires the drill utility.'
    command -v timeout >/dev/null 2>&1 || error 'DNS check requires the timeout utility.'
    work="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-vpn-dns-check.XXXXXXXX")" || error 'Unable to run DNS check.'
    trap 'rm -rf "$work"' EXIT HUP INT TERM
    if ! timeout 8 drill freebsd.org A > "$work/lookup" 2>/dev/null; then
        error 'The system DNS lookup for freebsd.org failed or timed out.'
    fi
    if ! grep -q 'rcode: NOERROR' "$work/lookup" || ! grep -Eq 'ANSWER: [1-9][0-9]*' "$work/lookup"; then
        error 'The system resolver did not return a successful answer for freebsd.org.'
    fi
    jq -cn '{ok:true,message:"System DNS lookup for freebsd.org succeeded. The cache may have answered; this does not check browser DNS or prove leak protection."}'
}
case "${1:-summary}" in
    summary) summary ;;
    check) check_dns ;;
    *) error 'Unknown DNS observation action.' ;;
esac
