#!/bin/sh
# Local-only WireGuard and IPv6 test using a disposable peer VNET jail.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
client=bsdrunner-killswitch_test_jail
peer="bsdrunner-ks-peer-$$"
test_table="ks_test_$$"
client_key="/tmp/bsdrunner-ks-private-$$"
peer_key="/tmp/bsdrunner-ks-peer-private-$$"
jail_root=/var/db/bsdrunner/blackship/jails/bsdrunner-killswitch_test_jail
client_if=''
peer_if=''
client_wg=''
peer_wg=''
client_route_added=no
client_route6_added=no
peer_created=no
pf_touched=no
listener=''
listener6=''
forward_listener=''
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-ks-traffic.XXXXXX")
chmod 700 "$work"
injail() { mdo -- jexec "$client" "$@"; }
inpeer() { mdo -- jexec "$peer" "$@"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
cleanup() {
    trap - EXIT HUP INT TERM
    if [ "$pf_touched" = yes ]; then
        injail pfctl -d >/dev/null 2>&1 || printf 'WARNING: could not disable jail PF\n' >&2
        injail pfctl -F rules >/dev/null 2>&1 || printf 'WARNING: could not clear jail rules\n' >&2
        injail pfctl -F nat >/dev/null 2>&1 || printf 'WARNING: could not clear jail translation rules\n' >&2
        if injail pfctl -s Tables 2>/dev/null | grep -Fx "$test_table" >/dev/null; then
            injail pfctl -t "$test_table" -T kill >/dev/null 2>&1 || printf 'WARNING: could not remove the test PF table\n' >&2
        fi
        injail pfctl -F states >/dev/null 2>&1 || printf 'WARNING: could not clear jail states\n' >&2
    fi
    for child in "$listener" "$listener6" "$forward_listener"; do
        [ -n "$child" ] || continue
        parent=$(ps -p "$child" -o ppid= 2>/dev/null | tr -d ' ')
        if [ "$parent" = "$$" ]; then mdo -- kill -TERM "$child" >/dev/null 2>&1 || :; fi
    done
    if [ "$client_route_added" = yes ]; then
        injail route -n delete -host 10.254.253.2 >/dev/null 2>&1 || printf 'WARNING: could not remove the test route\n' >&2
    fi
    if [ "$client_route6_added" = yes ]; then
        injail route -n delete -inet6 -host fd42:726e:7475::2 >/dev/null 2>&1 || printf 'WARNING: could not remove the IPv6 test route\n' >&2
    fi
    [ -z "$client_wg" ] || injail ifconfig "$client_wg" destroy >/dev/null 2>&1 || printf 'WARNING: could not remove client WireGuard interface\n' >&2
    [ -z "$peer_wg" ] || inpeer ifconfig "$peer_wg" destroy >/dev/null 2>&1 || printf 'WARNING: could not remove peer WireGuard interface\n' >&2
    injail rm -f "$client_key" >/dev/null 2>&1 || :
    injail rm -f "$peer_key" >/dev/null 2>&1 || :
    [ -z "$client_if" ] || injail ifconfig "$client_if" destroy >/dev/null 2>&1 || :
    [ -z "$peer_if" ] || mdo -- ifconfig "$peer_if" destroy >/dev/null 2>&1 || :
    [ "$peer_created" = no ] || mdo -- jail -r "$peer" >/dev/null 2>&1 || printf 'WARNING: could not remove test peer jail\n' >&2
    rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
printf '%s\n' 'Checking the isolated test jail...'
[ "$(mdo -- jls -j "$client" -n vnet)" = 'vnet=new' ] || fail 'expected a VNET test jail'
[ "$(mdo -- jls -j "$client" -n path)" = "path=$jail_root" ] || fail 'unexpected test jail root'
[ "$(injail hostname)" = killswitch_test_jail.local ] || fail 'unexpected test jail'
injail pfctl -si | grep -q '^Status: Disabled' || fail 'test jail PF must start disabled'
[ -z "$(injail pfctl -sr 2>/dev/null)" ] || fail 'test jail has filter rules'
[ -z "$(injail pfctl -sn 2>/dev/null)" ] || fail 'test jail has translation rules'
if injail pfctl -s Tables 2>/dev/null | grep -Fx "$test_table" >/dev/null; then fail 'temporary PF table already exists'; fi
[ -z "$(injail pfctl -ss 2>/dev/null)" ] || fail 'test jail has states'
injail test ! -e "$client_key" || fail 'temporary key path already exists'
injail test ! -e "$peer_key" || fail 'temporary peer key path already exists'
injail ifconfig wgkstest >/dev/null 2>&1 && fail 'test interface already exists'

printf '%s\n' 'Creating a temporary peer jail and isolated network...'
mdo -- jail -c name="$peer" host.hostname=bsdrunner-ks-peer persist vnet path="$jail_root" >/dev/null
peer_created=yes
pair=$(mdo -- ifconfig epair create)
case "$pair" in epair[0-9]*a) ;; *) fail 'unexpected epair name' ;; esac
client_if=$pair
peer_if="${pair%a}b"
mdo -- ifconfig "$client_if" vnet "$client"
mdo -- ifconfig "$peer_if" vnet "$peer"
injail ifconfig "$client_if" inet 198.18.254.1/30 up
inpeer ifconfig "$peer_if" inet 198.18.254.2/30 up
injail ifconfig "$client_if" inet6 -ifdisabled
inpeer ifconfig "$peer_if" inet6 -ifdisabled
injail ifconfig "$client_if" inet6 fd42:726e:6567::1/64 alias
inpeer ifconfig "$peer_if" inet6 fd42:726e:6567::2/64 alias
inpeer ifconfig lo0 up

printf '%s\n' 'Configuring temporary WireGuard peers...'
umask 077
wg genkey > "$work/client.key"
wg pubkey < "$work/client.key" > "$work/client.pub"
wg genkey > "$work/peer.key"
wg pubkey < "$work/peer.key" > "$work/peer.pub"
injail sh -c 'umask 077; cat > "$1"' sh "$client_key" < "$work/client.key"
inpeer sh -c 'umask 077; cat > "$1"' sh "$peer_key" < "$work/peer.key"
client_wg=$(injail ifconfig wg create)
case "$client_wg" in wg[0-9]*) ;; *) fail 'unexpected WireGuard interface name' ;; esac
injail ifconfig "$client_wg" name wgkstest
client_wg=wgkstest
peer_wg=$(inpeer ifconfig wg create)
case "$peer_wg" in wg[0-9]*) ;; *) fail 'unexpected peer WireGuard interface name' ;; esac
injail ifconfig "$client_wg" inet 10.254.253.1/32 up
inpeer ifconfig "$peer_wg" inet 10.254.253.2/32 up
injail ifconfig "$client_wg" inet6 -ifdisabled
inpeer ifconfig "$peer_wg" inet6 -ifdisabled
injail ifconfig "$client_wg" inet6 fd42:726e:7475::1/128 alias
inpeer ifconfig "$peer_wg" inet6 fd42:726e:7475::2/128 alias
injail route -n add -host 10.254.253.2 -interface "$client_wg" >/dev/null
client_route_added=yes
inpeer route -n add -host 10.254.253.1 -interface "$peer_wg" >/dev/null
injail route -n add -inet6 -host fd42:726e:7475::2 -interface "$client_wg" >/dev/null
client_route6_added=yes
inpeer route -n add -inet6 -host fd42:726e:7475::1 -interface "$peer_wg" >/dev/null
injail wg set "$client_wg" listen-port 51871 private-key "$client_key" peer "$(cat "$work/peer.pub")" endpoint 198.18.254.2:51872 allowed-ips 10.254.253.2/32,fd42:726e:7475::2/128
inpeer wg set "$peer_wg" listen-port 51872 private-key "$peer_key" peer "$(cat "$work/client.pub")" endpoint 198.18.254.1:51871 allowed-ips 10.254.253.1/32,fd42:726e:7475::1/128

printf '%s\n' 'Loading the temporary kill-switch rules...'
printf '%s\n' 'allow_outbound=yes' 'block_unsolicited=yes' 'dns_leak_protection=no' 'jail_nat=yes' 'jail_interface=lo0' "jail_ext_if=$client_if" > "$work/settings"
printf '%s\n' 'test|198.18.254.1|tcp|45680|45681' > "$work/jail-port-forwards.conf"
sh "$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-profile.sh" "$work/settings" > "$work/base-original"
sed "s/<jails>/<$test_table>/g" "$work/base-original" > "$work/base"
sh "$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-killswitch-profile.sh" "$work/base" "$client_wg" 198.18.254.2 51872 > "$work/protected"
pf_touched=yes
printf '%s\n' 'Checking the test port forward before protection...'
injail pfctl -f - < "$work/base"
injail pfctl -e >/dev/null
mdo -- jexec "$client" timeout 8 nc -l 45681 </dev/null >/dev/null 2>&1 &
forward_listener=$!
sleep 1
inpeer nc -z -w 4 198.18.254.1 45680 >/dev/null 2>&1 || fail 'the baseline port forward was not reachable'
wait "$forward_listener" || :
forward_listener=''
printf '%s\n' 'Enabling protection and retesting the port forward...'
injail pfctl -f - < "$work/protected"
injail pfctl -F states >/dev/null
mdo -- jexec "$client" timeout 8 nc -l 45681 </dev/null >/dev/null 2>&1 &
forward_listener=$!
sleep 1
in_before=$(injail pfctl -s labels | awk '$1=="bsdrunner_killswitch_block_in" {print $3; exit}')
if inpeer nc -z -w 2 198.18.254.1 45680 >/dev/null 2>&1; then fail 'the port forward bypassed the protected policy'; fi
in_after=$(injail pfctl -s labels | awk '$1=="bsdrunner_killswitch_block_in" {print $3; exit}')
[ "${in_after:-0}" -gt "${in_before:-0}" ] || fail 'the port-forward probe did not reach the inbound block'
wait "$forward_listener" || :
forward_listener=''
mdo -- jexec "$peer" timeout 20 nc -l 45678 </dev/null >/dev/null 2>&1 &
listener=$!
sleep 1
printf '%s\n' 'Checking an actual WireGuard connection...'
injail nc -z -w 4 10.254.253.2 45678 >/dev/null 2>&1 || fail 'TCP traffic could not pass through the isolated WireGuard tunnel'
injail wg show "$client_wg" latest-handshakes | awk '$2 ~ /^[0-9]+$/ && $2 > 0 {ok=1} END {exit !ok}' || fail 'no WireGuard handshake was recorded'
printf '%s\n' 'Checking IPv6 through the WireGuard tunnel...'
mdo -- jexec "$peer" timeout 20 nc -6 -l 45679 </dev/null >/dev/null 2>&1 &
listener6=$!
sleep 1
injail nc -6 -z -w 4 fd42:726e:7475::2 45679 >/dev/null 2>&1 || fail 'IPv6 traffic could not pass through the isolated WireGuard tunnel'

printf '%s\n' 'Checking direct IPv4 and IPv6 traffic is blocked...'
before=$(injail pfctl -s labels | awk '$1=="bsdrunner_killswitch_block" {print $3; exit}')
printf x | injail nc -u -w 1 198.18.254.2 9 >/dev/null 2>&1 || :
middle=$(injail pfctl -s labels | awk '$1=="bsdrunner_killswitch_block" {print $3; exit}')
[ "${middle:-0}" -gt "${before:-0}" ] || fail 'direct IPv4 probe did not hit the block'
printf x | injail nc -6 -u -w 1 fd42:726e:6567::2 9 >/dev/null 2>&1 || :
after=$(injail pfctl -s labels | awk '$1=="bsdrunner_killswitch_block" {print $3; exit}')
[ "${after:-0}" -gt "${middle:-0}" ] || fail 'direct IPv6 probe did not hit the block; check IPv6 readiness'
printf 'PASS: IPv4 and IPv6 WireGuard tunnel traffic succeeded; direct IPv4, IPv6, and the test port forward were blocked.\n'
