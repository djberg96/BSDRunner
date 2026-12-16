#!/bin/sh
set -eu
repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-wireguard-dns.sh"
work="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-vpn-dns-tests.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT HUP INT TERM
fixture="$repo_root/tests/fixtures/wireguard-dns"
export BSDRUNNER_VPN_DNS_TEST_MODE=1 BSDRUNNER_VPN_DNS_TEST_PATH="$fixture/bin" BSDRUNNER_VPN_DNS_TEST_BACKEND="$fixture/dns-backend.sh" BSDRUNNER_VPN_DNS_SNAPSHOT_FILE="$work/snapshot.json"
cat > "$BSDRUNNER_VPN_DNS_SNAPSHOT_FILE" <<'JSON'
{"ok":true,"service":{"running":true},"resolver":{"local_active":true,"nameservers":["127.0.0.1"],"forwarders":[{"zone":".","tls":true,"targets":["1.1.1.1@853#cloudflare-dns.com","8.8.8.8@853#dns.google","2001:db8::53@853#dns.example"]},{"zone":"home.arpa.","tls":false,"targets":["192.0.2.53"]}]}}
JSON
sh "$backend" summary | jq -e '.ok and .local_active and .local_running and (.forwarders | length == 1) and (.routes | length == 3) and all(.routes[]; .interface == "proton") and (.local_zones | index("home.arpa.") != null)' >/dev/null
cat > "$BSDRUNNER_VPN_DNS_SNAPSHOT_FILE" <<'JSON'
{"ok":true,"service":{"running":true},"resolver":{"local_active":false,"nameservers":["192.0.2.53"],"forwarders":[{"zone":".","tls":true,"targets":["1.1.1.1@853#cloudflare-dns.com"]}]}}
JSON
sh "$backend" summary | jq -e '(.local_active | not) and (.routes | length == 1) and .routes[0].interface == "wlan0"' >/dev/null
cat > "$BSDRUNNER_VPN_DNS_SNAPSHOT_FILE" <<'JSON'
{"ok":true,"service":{"running":true},"resolver":{"local_active":true,"nameservers":["127.0.0.1"],"forwarders":[{"zone":".","tls":true,"targets":["dns.example@853"]}]}}
JSON
sh "$backend" summary | jq -e '.routes[0].interface == ""' >/dev/null
sh "$backend" check | jq -e '.ok and (.message | contains("does not check browser DNS"))' >/dev/null
if BSDRUNNER_VPN_DNS_TEST_LOOKUP=nxdomain sh "$backend" check > "$work/error"; then echo 'NXDOMAIN was incorrectly accepted' >&2; exit 1; fi
jq -e '.ok == false' "$work/error" >/dev/null
if BSDRUNNER_VPN_DNS_TEST_LOOKUP=empty sh "$backend" check > "$work/error"; then echo 'An empty answer was incorrectly accepted' >&2; exit 1; fi
printf 'WireGuard DNS observation tests passed.\n'
