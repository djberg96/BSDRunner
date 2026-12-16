#!/bin/sh
# Run inside the disposable BSDRunner VNET test jail, never on the host.
set -eu

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || fail 'root is required'
[ "$(hostname)" = killswitch_test_jail.local ] || fail 'unexpected jail hostname'
[ "$(sysctl -n security.jail.jailed)" = 1 ] || fail 'not inside a jail'
[ "$(sysctl -n security.jail.vnet)" = 1 ] || fail 'not inside a VNET jail'
status=$(pfctl -si 2>&1) || fail 'cannot inspect jail PF'
printf '%s\n' "$status" | grep -q '^Status: Disabled' || fail 'jail PF must start disabled'
[ -z "$(pfctl -sr 2>/dev/null)" ] || fail 'jail already has filter rules'
[ -z "$(pfctl -sn 2>/dev/null)" ] || fail 'jail already has translation rules'
[ -z "$(pfctl -ss 2>/dev/null)" ] || fail 'jail already has firewall states'

route_info=$(route -n get 198.18.0.1 2>/dev/null) || fail 'jail has no usable IPv4 route'
gateway=$(printf '%s\n' "$route_info" | awk '$1 == "gateway:" { print $2; exit }')
iface=$(printf '%s\n' "$route_info" | awk '$1 == "interface:" { print $2; exit }')
case "$gateway" in ''|*[!0-9.]*) fail 'route has no numeric IPv4 gateway' ;; esac
case "$iface" in ''|*[!A-Za-z0-9_.-]*) fail 'route has no valid interface' ;; esac

cleanup() {
    trap - EXIT HUP INT TERM
    pfctl -d >/dev/null 2>&1 || printf 'WARNING: could not disable jail PF\n' >&2
    pfctl -F rules >/dev/null 2>&1 || printf 'WARNING: could not clear jail PF rules\n' >&2
    pfctl -F states >/dev/null 2>&1 || printf 'WARNING: could not clear jail PF states\n' >&2
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

# The last rule simulates an existing broad quick pass; the earlier block must
# win. Both probes target the jail gateway, not an internet service.
pfctl -f - <<EOF
pass out quick on $iface inet proto udp to $gateway port 9 label "bsdrunner_test_allow" keep state (if-bound)
block drop out quick on $iface all label "bsdrunner_test_block"
pass out quick on $iface all label "bsdrunner_test_existing_pass" keep state
EOF
pfctl -e >/dev/null || fail 'could not enable jail PF'
printf x | nc -u -w 1 "$gateway" 9 >/dev/null 2>&1 || :
printf x | nc -u -w 1 "$gateway" 10 >/dev/null 2>&1 || :
labels=$(pfctl -s labels) || fail 'could not read jail PF counters'
printf '%s\n' "$labels"
count() { printf '%s\n' "$labels" | awk -v label="$1" '$1 == label { print $3; found=1 } END { if (!found) print 0 }'; }
[ "$(count bsdrunner_test_allow)" -gt 0 ] || fail 'allowed endpoint rule saw no traffic'
[ "$(count bsdrunner_test_block)" -gt 0 ] || fail 'blocking rule saw no traffic'
[ "$(count bsdrunner_test_existing_pass)" -eq 0 ] || fail 'later broad pass saw traffic'
printf 'PASS: endpoint exception and earlier quick block were evaluated as expected.\n'

# Establish a UDP state, then install a block and send the identical flow.
# A fixed source port makes the second packet match the existing PF state.
pfctl -F states >/dev/null
pfctl -f - <<EOF
pass out quick on $iface inet proto udp to $gateway port 9 keep state
EOF
printf x | nc -u -p 45879 -w 1 "$gateway" 9 >/dev/null 2>&1 || :
pfctl -ss | grep -F '45879' >/dev/null || fail 'could not establish the UDP test state'
pfctl -f - <<EOF
block drop out quick on $iface all label "bsdrunner_test_existing_state"
EOF
printf x | nc -u -p 45879 -w 1 "$gateway" 9 >/dev/null 2>&1 || :
labels=$(pfctl -s labels)
[ "$(count bsdrunner_test_existing_state)" -eq 0 ] || fail 'the established state did not bypass the new block as expected'
pfctl -F states >/dev/null
printf x | nc -u -p 45879 -w 1 "$gateway" 9 >/dev/null 2>&1 || :
labels=$(pfctl -s labels)
[ "$(count bsdrunner_test_existing_state)" -gt 0 ] || fail 'the block did not see traffic after states were flushed'
printf 'PASS: existing UDP state bypassed the new block until jail states were flushed.\n'

# A vanished tunnel must not turn the negated-interface block into a no-op.
if ifconfig bsdrunnerwg >/dev/null 2>&1; then
    fail 'the simulated missing tunnel interface unexpectedly exists'
fi
pfctl -F states >/dev/null
pfctl -f - <<EOF
block drop out quick on ! bsdrunnerwg all label "bsdrunner_test_missing_tunnel"
pass out quick on $iface all label "bsdrunner_test_fallback_pass" keep state
EOF
printf x | nc -u -w 1 "$gateway" 10 >/dev/null 2>&1 || :
labels=$(pfctl -s labels)
[ "$(count bsdrunner_test_missing_tunnel)" -gt 0 ] || fail 'missing tunnel did not result in a block'
[ "$(count bsdrunner_test_fallback_pass)" -eq 0 ] || fail 'traffic reached the fallback pass with the tunnel missing'
printf 'PASS: traffic remained blocked when the tunnel interface did not exist.\n'
printf 'These preliminary tests do not establish complete leak protection.\n'
