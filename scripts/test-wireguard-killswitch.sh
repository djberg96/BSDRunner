#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-killswitch-test.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
mkdir -p "$work/bin" "$work/pf" "$work/wg"
export BSDRUNNER_KS_TEST_MODE=1 BSDRUNNER_KS_TEST_PROFILE_DIR="$work/pf" BSDRUNNER_KS_TEST_SCRIPT_DIR="$root/dotfiles/.config/bsdrunner/scripts" BSDRUNNER_KS_TEST_MARKER="$work/marker" BSDRUNNER_KS_TEST_PF_CONFIG="$work/pf.conf" BSDRUNNER_KS_TEST_MANIFEST="$work/no-manifest" BSDRUNNER_KS_TEST_PATH="$work/bin"
export BSDRUNNER_WG_TEST_MODE=1 BSDRUNNER_WG_TEST_DIR="$work/wg" BSDRUNNER_WG_TEST_PATH="$root/tests/fixtures/wireguard/bin" BSDRUNNER_WG_TEST_ACTIVE="$work/active" BSDRUNNER_KS_FIXTURE_DIR="$work"
ln -s "$root/tests/fixtures/wireguard/bin/mdo" "$work/bin/mdo"
ln -s "$root/tests/fixtures/wireguard/bin/wg" "$work/bin/wg"
cat > "$work/bin/ifconfig" <<'EOF'
#!/bin/sh
exit 1
EOF
cat > "$work/bin/cp" <<'EOF'
#!/bin/sh
if [ "${BSDRUNNER_KS_FAIL_STAGE:-0}" = 1 ]; then exit 1; fi
exec /bin/cp "$@"
EOF
cat > "$work/bin/pfctl" <<'EOF'
#!/bin/sh
case "$*" in
    '-si') if [ "${BSDRUNNER_KS_FAKE_PF_OFF:-0}" = 1 ]; then printf 'Status: Disabled\n'; else printf 'Status: Enabled\n'; fi ;;
    '-sr')
        cat <<'RULES'
pass out quick on ! proton inet proto udp from any to 203.0.113.9 port = 51820 label "bsdrunner_killswitch_endpoint" keep state (if-bound)
block drop out quick on ! proton all label "bsdrunner_killswitch_block"
pass in quick on ! proton inet proto udp from 203.0.113.9 port = 51820 to any label "bsdrunner_killswitch_peer_in" keep state (if-bound)
block drop in quick on ! proton all label "bsdrunner_killswitch_block_in"
block return all
pass in quick inet proto tcp from 10.0.0.0/8 to any port = 22245 flags S/SA keep state (source-track rule, max-src-conn 50, if-bound, src.track 86400)
RULES
        [ ! -f "$BSDRUNNER_KS_FIXTURE_DIR/changed" ] || printf 'pass out all keep state\n'
        ;;
    '-sn') : ;;
    '-v -s Interfaces') printf 'lo0 (skip)\n'; [ "${BSDRUNNER_KS_FAKE_UPLINK_SKIP:-0}" != 1 ] || printf 'wlan0 (skip)\n' ;;
    '-n -f '*) : ;;
    '-f '*) printf '%s\n' "$*" >> "$BSDRUNNER_KS_FIXTURE_DIR/log" ;;
    '-F states') printf '%s\n' "$*" >> "$BSDRUNNER_KS_FIXTURE_DIR/log"; [ "${BSDRUNNER_KS_FAIL_STATES:-0}" != 1 ] ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$work/bin/pfctl" "$work/bin/ifconfig" "$work/bin/cp"
: > "$work/active"
cat > "$work/wg/proton.conf" <<'EOF'
[Interface]
PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
Address = 10.2.0.2/32
[Peer]
PublicKey = BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=
AllowedIPs = 0.0.0.0/0
Endpoint = 203.0.113.9:51820
EOF
printf '%s\n' 'allow_outbound=yes' 'block_unsolicited=yes' > "$work/pf/profile.conf"
sh "$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-profile.sh" "$work/pf/profile.conf" > "$work/pf.conf"
controller="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-wireguard-killswitch.sh"
mkdir "$work/marker"
sh "$controller" snapshot | jq -e '.state == "off"' >/dev/null || fail 'an empty post-reboot directory must not look like a session'
sh "$controller" snapshot | jq -e '.state == "off"' >/dev/null
export BSDRUNNER_KS_FAIL_STAGE=1
if sh "$controller" enable proton > "$work/result"; then fail 'a recovery-staging failure was accepted'; fi
[ ! -e "$work/marker" ] || fail 'a staging failure left an unrecoverable session'
[ ! -e "$work/log" ] || fail 'staging failure changed PF'
unset BSDRUNNER_KS_FAIL_STAGE
sh "$controller" enable proton | jq -e '.ok' >/dev/null
sh "$controller" snapshot | jq -e '.state == "armed" and .interface == "proton"' >/dev/null
grep -Fx -- '-F states' "$work/log" >/dev/null || fail 'activation failed to clear existing states'
export BSDRUNNER_KS_FAKE_PF_OFF=1
sh "$controller" snapshot | jq -e '.state == "degraded"' >/dev/null || fail 'disabled PF was not reported as degraded'
unset BSDRUNNER_KS_FAKE_PF_OFF
export BSDRUNNER_KS_FAKE_UPLINK_SKIP=1
sh "$controller" snapshot | jq -e '.state == "degraded"' >/dev/null || fail 'a skipped uplink was not reported as degraded'
unset BSDRUNNER_KS_FAKE_UPLINK_SKIP
touch "$work/changed"
sh "$controller" snapshot | jq -e '.state == "degraded"' >/dev/null || fail 'changed live rules were not reported as degraded'
rm "$work/changed"
sh "$controller" disable | jq -e '.ok' >/dev/null
sh "$controller" snapshot | jq -e '.state == "off"' >/dev/null
export BSDRUNNER_KS_FAIL_STATES=1
if sh "$controller" enable proton > "$work/result"; then fail 'state-flush failure was accepted'; fi
sh "$controller" snapshot | jq -e '.state == "degraded"' >/dev/null || fail 'partial activation was not retained for recovery'
unset BSDRUNNER_KS_FAIL_STATES
sh "$controller" disable | jq -e '.ok' >/dev/null
printf '# unmanaged change\n' >> "$work/pf.conf"
if sh "$controller" enable proton > "$work/result"; then fail 'a mismatched installed firewall profile was accepted'; fi
[ ! -d "$work/marker" ] || fail 'a preflight failure created a session marker'
printf 'PASS: activation, live-rule change detection, recovery, and failed state flush.\n'
