#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-ip-test.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
cat > "$work/curl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" > "$BSDRUNNER_WG_IP_TEST_LOG"
[ "${BSDRUNNER_WG_IP_TEST_FAIL:-0}" != 1 ] || exit 1
printf '%s\n' "$BSDRUNNER_WG_IP_TEST_RESPONSE"
EOF
chmod 755 "$work/curl"
export BSDRUNNER_WG_IP_TEST_MODE=1 BSDRUNNER_WG_IP_TEST_PATH="$work" BSDRUNNER_WG_IP_TEST_LOG="$work/calls"
script="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-wireguard-ip.sh"
BSDRUNNER_WG_IP_TEST_RESPONSE='{"ip":"203.0.113.42"}' sh "$script" | jq -e '.ok and .address == "203.0.113.42" and .family == "IPv4"' >/dev/null
grep -Fq -- '--noproxy *' "$work/calls" || { printf 'Proxy bypass missing\n' >&2; exit 1; }
BSDRUNNER_WG_IP_TEST_RESPONSE='{"ip":"2001:db8::123"}' sh "$script" | jq -e '.ok and .family == "IPv6"' >/dev/null
if BSDRUNNER_WG_IP_TEST_RESPONSE='{"ip":"999.1.1.1"}' sh "$script" > "$work/error"; then printf 'Invalid IP accepted\n' >&2; exit 1; fi
jq -e '.ok == false' "$work/error" >/dev/null
if BSDRUNNER_WG_IP_TEST_FAIL=1 BSDRUNNER_WG_IP_TEST_RESPONSE='' sh "$script" > "$work/error"; then printf 'Failed request accepted\n' >&2; exit 1; fi
jq -e '.ok == false' "$work/error" >/dev/null
printf 'External IP observation tests passed.\n'
