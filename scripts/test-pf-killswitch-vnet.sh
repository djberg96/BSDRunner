#!/bin/sh
# Run on the host: exercises the rendered policy only inside the named VNET jail.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
jail=bsdrunner-killswitch_test_jail
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
in_jail() { mdo -- jexec "$jail" "$@"; }
printf '%s\n' 'Checking the test jail and PF status...'
[ "$(mdo -- jls -j "$jail" -n vnet)" = 'vnet=new' ] || fail 'expected a VNET test jail'
[ "$(in_jail hostname)" = killswitch_test_jail.local ] || fail 'unexpected jail hostname'
status=$(in_jail pfctl -si 2>&1) || fail 'cannot inspect jail PF'
printf '%s\n' "$status" | grep -q '^Status: Disabled' || fail 'jail PF must start disabled'
[ -z "$(in_jail pfctl -sr 2>/dev/null)" ] || fail 'jail already has filter rules'
[ -z "$(in_jail pfctl -sn 2>/dev/null)" ] || fail 'jail already has translation rules'
[ -z "$(in_jail pfctl -ss 2>/dev/null)" ] || fail 'jail already has states'
route_info=$(in_jail route -n get 198.18.0.1 2>/dev/null) || fail 'no route to test'
gateway=$(printf '%s\n' "$route_info" | awk '$1 == "gateway:" {print $2; exit}')
case "$gateway" in ''|*[!0-9.]*) fail 'no numeric IPv4 gateway' ;; esac
jail_address=$(in_jail ifconfig | awk '$1 == "inet" && $2 !~ /^127\./ {print $2; exit}')
case "$jail_address" in ''|*[!0-9.]*) fail 'no test jail IPv4 address' ;; esac
tmp=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-killswitch-vnet.XXXXXX")
touched=no
cleanup() {
    trap - EXIT HUP INT TERM
    if [ "$touched" = yes ]; then
        in_jail pfctl -d >/dev/null 2>&1 || printf 'WARNING: could not disable jail PF\n' >&2
        in_jail pfctl -F rules >/dev/null 2>&1 || printf 'WARNING: could not clear jail rules\n' >&2
        in_jail pfctl -F states >/dev/null 2>&1 || printf 'WARNING: could not clear jail states\n' >&2
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
printf '%s\n' 'Rendering the test rules...'
printf '%s\n' 'allow_outbound=yes' 'block_unsolicited=yes' 'allow_dhcp=yes' > "$tmp/settings"
sh "$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-profile.sh" "$tmp/settings" > "$tmp/base"
sh "$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-killswitch-profile.sh" "$tmp/base" bsdrunnerwg "$gateway" 9 > "$tmp/protected"
touched=yes
printf '%s\n' 'Loading rules into the test jail...'
in_jail pfctl -f - < "$tmp/protected"
printf '%s\n' 'Enabling PF inside the test jail...'
in_jail pfctl -e >/dev/null
printf '%s\n' 'Checking loaded rules...'
rules=$(in_jail pfctl -sr)
if printf '%s\n' "$rules" | grep '^pass ' | grep -v 'keep state (if-bound' >/dev/null; then
    printf '%s\n' "$rules" | grep '^pass ' | grep -v 'keep state (if-bound' >&2
    fail 'a loaded pass rule does not show interface-bound state'
fi
if printf '%s\n' "$rules" | grep '^anchor ' >/dev/null; then fail 'a dynamic filter anchor is still active'; fi
printf '%s\n' 'Sending the test probes...'
printf x | in_jail nc -u -w 1 "$gateway" 9 >/dev/null 2>&1 || :
printf x | in_jail nc -u -w 1 "$gateway" 10 >/dev/null 2>&1 || :
nc -z -w 1 "$jail_address" 45678 >/dev/null 2>&1 || :
labels=$(in_jail pfctl -s labels)
printf '%s\n' "$labels"
count() { printf '%s\n' "$labels" | awk -v label="$1" '$1 == label {print $3; found=1} END {if (!found) print 0}'; }
[ "$(count bsdrunner_killswitch_endpoint)" -gt 0 ] || fail 'rendered endpoint exception did not match'
[ "$(count bsdrunner_killswitch_block)" -gt 0 ] || fail 'rendered block did not match'
[ "$(count bsdrunner_killswitch_block_in)" -gt 0 ] || fail 'inbound probe did not reach the rendered block'
printf 'PASS: rendered policy allowed the test endpoint and blocked inbound and outbound traffic with the tunnel absent.\n'
printf 'PASS: loaded pass rules show interface-bound state, with no dynamic filter anchors.\n'
printf 'This does not yet test IPv6, tunnel traffic, forwarding, or recovery.\n'
