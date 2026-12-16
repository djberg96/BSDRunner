#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
renderer="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-profile.sh"
overlay="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-killswitch-profile.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-pf-killswitch.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
printf '%s\n' 'allow_outbound=yes' 'block_unsolicited=yes' 'allow_dhcp=yes' \
    'jail_nat=yes' 'jail_interface=bastille0' 'jail_ext_if=wlan0' \
    'blackship_nat=yes' 'blackship_subnet=10.17.89.0/24' 'blackship_ext_if=wlan0' \
    'allow_ssh_lan=yes' > "$tmp/settings"
printf '%s\n' 'test|10.0.0.20|tcp|8080|80' > "$tmp/jail-port-forwards.conf"
sh "$renderer" "$tmp/settings" > "$tmp/base"
sh "$overlay" "$tmp/base" proton 203.0.113.10 51820 > "$tmp/protected"
if grep -q '^set state-policy ' "$tmp/protected"; then fail 'changed global state policy'; fi
grep -Fx 'set skip on lo0' "$tmp/protected" >/dev/null || fail 'loopback skip is not restricted to lo0'
if grep -Fx 'set skip on lo' "$tmp/protected" >/dev/null; then fail 'the Bastille loopback group bypasses the switch'; fi
if grep '^pass ' "$tmp/protected" | grep -v 'keep state (if-bound' >/dev/null; then fail 'a pass rule lacks interface-bound state'; fi
grep -F 'keep state (if-bound, max-src-conn ' "$tmp/protected" >/dev/null || fail 'existing state options were not preserved'
grep -F 'to 203.0.113.10 port 51820 label "bsdrunner_killswitch_endpoint"' "$tmp/protected" >/dev/null || fail 'missing specific peer exception'
grep -F 'block drop in quick on ! proton all label "bsdrunner_killswitch_block_in"' "$tmp/protected" >/dev/null || fail 'missing inbound protection against physical-interface states'
grep -F 'rdr on $jail_ext_if inet proto tcp' "$tmp/protected" >/dev/null || fail 'port forwarding was not made subject to filtering'
if grep -Eq '^rdr pass |^rdr-anchor ' "$tmp/protected"; then fail 'a redirect can bypass the filter'; fi
if grep -q '^anchor ' "$tmp/protected"; then fail 'a dynamic filter anchor can create floating states'; fi
block=$(awk '/^block drop out quick on ! proton all label "bsdrunner_killswitch_block"/ {print NR}' "$tmp/protected")
baseline=$(awk '/^block all$/ {print NR}' "$tmp/protected")
[ -n "$block" ] && [ -n "$baseline" ] && [ "$block" -lt "$baseline" ] || fail 'block must precede managed filter rules'
inblock=$(awk '/^block drop in quick on ! proton all label "bsdrunner_killswitch_block_in"/ {print NR}' "$tmp/protected")
[ -n "$inblock" ] && [ "$inblock" -lt "$baseline" ] || fail 'inbound block must precede managed filter rules'
for address in 'example.com' '1.2.3.999' '01.2.3.4' '224.0.0.1'; do
    if sh "$overlay" "$tmp/base" proton "$address" 51820 >/dev/null 2>&1; then fail "accepted invalid endpoint: $address"; fi
done
if sh "$overlay" "$tmp/base" proton 203.0.113.10 99999 >/dev/null 2>&1; then fail 'accepted invalid port'; fi
if sh "$overlay" "$tmp/protected" proton 203.0.113.10 51820 >/dev/null 2>&1; then fail 'accepted an already modified profile'; fi
sed 's/^block_unsolicited=yes$/block_unsolicited=no/' "$tmp/settings" > "$tmp/relaxed-settings"
sh "$renderer" "$tmp/relaxed-settings" > "$tmp/relaxed-base"
sh "$overlay" "$tmp/relaxed-base" proton 203.0.113.10 51820 > "$tmp/relaxed-protected"
grep -Fx 'pass all keep state (if-bound)' "$tmp/relaxed-protected" >/dev/null || fail 'relaxed baseline did not preserve its bound state'
grep -F 'label "bsdrunner_killswitch_block_in"' "$tmp/relaxed-protected" >/dev/null || fail 'relaxed baseline is missing the kill-switch block'
printf 'PASS: kill-switch profile renders ordered rules and rejects invalid input.\n'
