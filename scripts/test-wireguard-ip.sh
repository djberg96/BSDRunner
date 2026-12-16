#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-wg-ip-test.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
cat > "$work/curl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$BSDRUNNER_WG_IP_TEST_LOG"
case " $* " in
    *' -4 '*) [ "${BSDRUNNER_WG_IP_TEST_FAIL4:-0}" != 1 ] || exit 1; printf '%s\n' "$BSDRUNNER_WG_IP_TEST_IPV4" ;;
    *' -6 '*) [ "${BSDRUNNER_WG_IP_TEST_FAIL6:-0}" != 1 ] || exit 1; printf '%s\n' "$BSDRUNNER_WG_IP_TEST_IPV6" ;;
    *) exit 1 ;;
esac
EOF
chmod 755 "$work/curl"
export BSDRUNNER_WG_IP_TEST_MODE=1 BSDRUNNER_WG_IP_TEST_PATH="$work" BSDRUNNER_WG_IP_TEST_LOG="$work/calls"
script="$root/dotfiles/.config/bsdrunner/scripts/bsdrunner-wireguard-ip.sh"
export BSDRUNNER_WG_IP_TEST_IPV4='{"ip":"203.0.113.42"}' BSDRUNNER_WG_IP_TEST_IPV6='{"ip":"2001:db8::123"}'
sh "$script" | jq -e '.ok and .ipv4 == "203.0.113.42" and .ipv6 == "2001:db8::123"' >/dev/null
grep -Fq -- '--noproxy *' "$work/calls" || { printf 'Proxy bypass missing\n' >&2; exit 1; }
BSDRUNNER_WG_IP_TEST_FAIL6=1 sh "$script" | jq -e '.ok and .ipv4 == "203.0.113.42" and .ipv6 == ""' >/dev/null
BSDRUNNER_WG_IP_TEST_FAIL4=1 sh "$script" | jq -e '.ok and .ipv4 == "" and .ipv6 == "2001:db8::123"' >/dev/null
BSDRUNNER_WG_IP_TEST_IPV4='{"ip":"999.1.1.1"}' BSDRUNNER_WG_IP_TEST_IPV6='{"ip":"203.0.113.42"}' sh "$script" | jq -e '.ok and .ipv4 == "" and .ipv6 == ""' >/dev/null
BSDRUNNER_WG_IP_TEST_FAIL4=1 BSDRUNNER_WG_IP_TEST_FAIL6=1 sh "$script" | jq -e '.ok and .ipv4 == "" and .ipv6 == ""' >/dev/null
printf 'External IP observation tests passed.\n'
