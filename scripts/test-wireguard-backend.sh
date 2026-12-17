#!/bin/sh
set -eu
repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-wireguard-backend.sh"
work="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-tests.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/profiles"
export BSDRUNNER_WG_TEST_MODE=1 BSDRUNNER_WG_TEST_DIR="$work/profiles" BSDRUNNER_WG_TEST_PATH="$repo_root/tests/fixtures/wireguard/bin" BSDRUNNER_WG_TEST_ACTIVE="$work/active" BSDRUNNER_WG_TEST_LOG="$work/log"
: > "$BSDRUNNER_WG_TEST_ACTIVE"
: > "$BSDRUNNER_WG_TEST_LOG"
cat > "$work/source.conf" <<'CONFIG'
[Interface]
PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
Address = 10.2.0.2/32, 2a07:b944::2:2/128
DNS = 10.2.0.1, 2a07:b944::2:1
[Peer]
PublicKey = BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=
AllowedIPs = 0.0.0.0/0, ::/0
Endpoint = 203.0.113.9:51820
PersistentKeepalive = 25
CONFIG
sh "$backend" import "$work/source.conf" proton | jq -e '.ok' >/dev/null
[ "$(stat -f '%Lp' "$work/profiles/proton.conf")" = 600 ]
sh "$backend" snapshot > "$work/status"
sh "$backend" _killswitch-params proton | jq -e '.ok and .interface == "proton" and .address == "203.0.113.9" and .port == "51820"' >/dev/null
jq -e '.ok and (.profiles | length == 1) and .profiles[0].safe and (.profiles[0].name == "proton") and (.profiles[0].active == false) and (.profiles[0].routes | contains("::/0"))' "$work/status" >/dev/null
if grep -q 'AAAAAAAAAAAAAAAA' "$work/status"; then echo 'Private key leaked into status' >&2; exit 1; fi
if sh "$backend" import "$work/source.conf" proton > "$work/reject"; then echo 'Existing profile was overwritten' >&2; exit 1; fi
jq -e '.ok == false' "$work/reject" >/dev/null
cp "$work/source.conf" "$work/hooks.conf"
sed -i '' '/^DNS =/a\
PostUp = touch /tmp/should-not-run
' "$work/hooks.conf"
if sh "$backend" import "$work/hooks.conf" evil > "$work/reject"; then echo 'Hook was accepted' >&2; exit 1; fi
[ ! -e "$work/profiles/evil.conf" ]
cp "$work/source.conf" "$work/table.conf"
sed -i '' '/^DNS =/a\
Table = off
' "$work/table.conf"
if sh "$backend" import "$work/table.conf" unsupported > "$work/reject"; then echo 'Unsupported table option was accepted' >&2; exit 1; fi
BSDRUNNER_WG_TEST_FAIL=up
export BSDRUNNER_WG_TEST_FAIL
if sh "$backend" connect proton > "$work/reject"; then echo 'A failed connection reported success' >&2; exit 1; fi
jq -e '.ok == false and (.message | contains("denied"))' "$work/reject" >/dev/null
if grep -q 'fixture-secret-must-not-leak' "$work/reject"; then echo 'Raw command output leaked' >&2; exit 1; fi
unset BSDRUNNER_WG_TEST_FAIL
sh "$backend" connect proton | jq -e '.ok' >/dev/null
sh "$backend" snapshot | jq -e '.profiles[0].active and .profiles[0].handshake == 1700000000 and .profiles[0].received == 1200' >/dev/null
if sh "$backend" connect proton > "$work/reject"; then echo 'Duplicate connection accepted' >&2; exit 1; fi
sh "$backend" restart proton | jq -e '.ok' >/dev/null
sh "$backend" disconnect proton | jq -e '.ok' >/dev/null
printf 'other\n' > "$BSDRUNNER_WG_TEST_ACTIVE"
if sh "$backend" connect proton > "$work/reject"; then echo 'Concurrent tunnel accepted' >&2; exit 1; fi
jq -e '.ok == false and (.message | contains("Another WireGuard"))' "$work/reject" >/dev/null
sh "$backend" import "$work/source.conf" second | jq -e '.ok' >/dev/null
printf 'proton\n' > "$BSDRUNNER_WG_TEST_ACTIVE"
sh "$backend" switch second proton | jq -e '.ok and (.message | contains("proton to second"))' >/dev/null
[ "$(cat "$BSDRUNNER_WG_TEST_ACTIVE")" = second ]
if sh "$backend" switch proton proton > "$work/reject"; then echo 'Stale switch was accepted' >&2; exit 1; fi
[ "$(cat "$BSDRUNNER_WG_TEST_ACTIVE")" = second ]
touch "$work/killswitch-session"
if sh "$backend" switch proton second > "$work/reject"; then echo 'Switch with kill switch armed was accepted' >&2; exit 1; fi
[ "$(cat "$BSDRUNNER_WG_TEST_ACTIVE")" = second ]
rm "$work/killswitch-session"
if BSDRUNNER_WG_TEST_FAIL=up sh "$backend" switch proton second > "$work/reject"; then echo 'Failed switch reported success' >&2; exit 1; fi
jq -e '.ok == false and (.message | contains("VPN may be disconnected"))' "$work/reject" >/dev/null
[ ! -s "$BSDRUNNER_WG_TEST_ACTIVE" ]
sh "$backend" random-connect | jq -e '.ok and (.profile == "proton" or .profile == "second")' >/dev/null
active_before="$(cat "$BSDRUNNER_WG_TEST_ACTIVE")"
if sh "$backend" random-connect > "$work/reject"; then echo 'Random connection replaced an active tunnel' >&2; exit 1; fi
[ "$(cat "$BSDRUNNER_WG_TEST_ACTIVE")" = "$active_before" ]
printf 'WireGuard backend tests passed.\n'
