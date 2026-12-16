#!/bin/sh
# Host-side end-to-end test. All PF changes and temporary files are inside the
# disposable VNET jail; it must start with PF disabled and no rules or states.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
jail=bsdrunner-killswitch_test_jail
stage="/tmp/bsdrunner-ks-integration-$$"
wgfile=/usr/local/etc/wireguard/kscheck.conf
injail() { mdo -- jexec "$jail" "$@"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
printf '%s\n' 'Checking the test jail and PF status...'
[ "$(mdo -- jls -j "$jail" -n vnet)" = 'vnet=new' ] || fail 'expected a VNET test jail'
[ "$(injail hostname)" = killswitch_test_jail.local ] || fail 'unexpected jail hostname'
injail pfctl -si | grep -q '^Status: Disabled' || fail 'jail PF must start disabled'
[ -z "$(injail pfctl -sr 2>/dev/null)" ] || fail 'jail has filter rules'
[ -z "$(injail pfctl -sn 2>/dev/null)" ] || fail 'jail has translation rules'
[ -z "$(injail pfctl -ss 2>/dev/null)" ] || fail 'jail has states'
injail test ! -e /var/run/bsdrunner-killswitch || fail 'jail already has a kill-switch session'
injail test ! -e "$wgfile" || fail 'test profile already exists'
injail test ! -e "$stage" || fail 'test staging path already exists'
injail mkdir -p "$stage/bin" "$stage/lib" "$stage/home/.config/bsdrunner/scripts" "$stage/home/.config/bsdrunner/pf"
had_pf=no
if injail test -e /etc/pf.conf; then injail cp /etc/pf.conf "$stage/pf.conf.original"; had_pf=yes; fi
touched=no
test_loop=''
cleanup() {
    trap - EXIT HUP INT TERM
    if [ "$touched" = yes ]; then
        injail pfctl -d >/dev/null 2>&1 || printf 'WARNING: could not disable jail PF\n' >&2
        injail pfctl -F rules >/dev/null 2>&1 || printf 'WARNING: could not clear jail rules\n' >&2
        injail pfctl -F nat >/dev/null 2>&1 || printf 'WARNING: could not clear jail translation rules\n' >&2
        injail pfctl -F states >/dev/null 2>&1 || printf 'WARNING: could not clear jail states\n' >&2
        if [ "$had_pf" = yes ]; then injail cp "$stage/pf.conf.original" /etc/pf.conf || printf 'WARNING: could not restore jail pf.conf\n' >&2
        else injail rm -f /etc/pf.conf || printf 'WARNING: could not remove test pf.conf\n' >&2; fi
        injail rm -f "$wgfile" || printf 'WARNING: could not remove test profile\n' >&2
        injail rm -rf /var/run/bsdrunner-killswitch || printf 'WARNING: could not remove jail test marker\n' >&2
    fi
    if [ -n "$test_loop" ]; then injail ifconfig "$test_loop" destroy >/dev/null 2>&1 || printf 'WARNING: could not remove test loopback\n' >&2; fi
    injail rm -rf "$stage" || printf 'WARNING: could not remove jail test files\n' >&2
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
printf '%s\n' 'Staging the controller and its dependencies in the test jail...'
copy_in() { injail sh -c 'cat > "$1"' sh "$2" < "$1"; }
copy_in /usr/local/bin/jq "$stage/bin/jq"
copy_in /usr/local/lib/libjq.so.1 "$stage/lib/libjq.so.1"
copy_in /usr/local/lib/libonig.so.5 "$stage/lib/libonig.so.5"
injail chmod 755 "$stage/bin/jq"
for script in bsdrunner-pf-profile.sh bsdrunner-pf-killswitch-profile.sh bsdrunner-wireguard-backend.sh bsdrunner-wireguard-killswitch.sh; do
    copy_in "$root/dotfiles/.config/bsdrunner/scripts/$script" "$stage/home/.config/bsdrunner/scripts/$script"
done
injail sh -c 'printf "#!/bin/sh\nexit 0\n" > "$1"; chmod 755 "$1"' sh "$stage/bin/wg"
touched=yes
route_info=$(injail route -n get 198.18.0.1 2>/dev/null) || fail 'jail has no IPv4 test route'
uplink=$(printf '%s\n' "$route_info" | awk '$1 == "interface:" {print $2; exit}')
case "$uplink" in ''|*[!A-Za-z0-9_.-]*) fail 'invalid jail test interface' ;; esac
test_loop=$(injail ifconfig lo create) || fail 'could not create a disposable loopback in the test jail'
case "$test_loop" in lo[0-9]*) ;; *) fail 'unexpected loopback interface name' ;; esac
injail mkdir -p /usr/local/etc/wireguard
injail sh -c 'umask 077; cat > "$1"' sh "$wgfile" <<'EOF'
[Interface]
PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
Address = 10.2.0.2/32
[Peer]
PublicKey = BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=
AllowedIPs = 0.0.0.0/0
Endpoint = 203.0.113.9:51820
EOF
injail sh -c 'printf "%s\n" "allow_outbound=yes" "block_unsolicited=yes" "dns_leak_protection=no" "allow_ssh_lan=yes" "allow_ssh_tarpit=yes" "ssh_real_port=22245" "jail_nat=yes" "jail_interface=$2" "jail_ext_if=$3" > "$1"' sh "$stage/home/.config/bsdrunner/pf/profile.conf" "$test_loop" "$uplink"
injail sh -c 'sh "$1" "$2" > /etc/pf.conf' sh "$stage/home/.config/bsdrunner/scripts/bsdrunner-pf-profile.sh" "$stage/home/.config/bsdrunner/pf/profile.conf"
printf '%s\n' 'Loading the test jail baseline...'
injail pfctl -f /etc/pf.conf
injail pfctl -e >/dev/null
injail pfctl -v -s Interfaces 2>/dev/null | grep -F "$test_loop (skip)" >/dev/null || fail 'baseline did not skip the disposable loopback'
controller="$stage/home/.config/bsdrunner/scripts/bsdrunner-wireguard-killswitch.sh"
run_controller() { injail env HOME="$stage/home" LD_LIBRARY_PATH="$stage/lib" PATH="$stage/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" sh "$controller" "$@"; }
printf '%s\n' 'Arming the kill switch in the test jail...'
run_controller _enable kscheck
printf '%s\n' 'Verifying the live test jail rules...'
run_controller _snapshot | injail env LD_LIBRARY_PATH="$stage/lib" "$stage/bin/jq" -e '.state == "armed" and .interface == "kscheck"' >/dev/null || fail 'live policy was not verified as armed'
printf '%s\n' 'Restoring the test jail firewall...'
run_controller _disable
injail pfctl -v -s Interfaces 2>/dev/null | grep -F "$test_loop (skip)" >/dev/null || fail 'recovery did not restore the baseline loopback skip'
run_controller _snapshot | injail env LD_LIBRARY_PATH="$stage/lib" "$stage/bin/jq" -e '.state == "off"' >/dev/null || fail 'recovery did not clear the session'
printf 'PASS: real PF activation, live verification, and recovery completed in the VNET jail.\n'
