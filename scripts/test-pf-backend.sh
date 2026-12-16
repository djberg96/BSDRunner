#!/bin/sh

set -eu

repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-backend.sh"
renderer="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-pf-profile.sh"
fixture_bin="$repo_root/tests/fixtures/pf/bin"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-pf-backend-tests.XXXXXX")"
profile_dir="$test_root/profile"
config_file="$test_root/pf.conf"
command_log="$test_root/commands.log"

cleanup() {
    rm -rf "$test_root"
}
trap cleanup EXIT HUP INT TERM

fail() {
    printf 'not ok - %s\n' "$1" >&2
    exit 1
}

pass() {
    printf 'ok - %s\n' "$1"
}

run_backend() {
    PATH="$test_root/bin:$fixture_bin:/usr/bin:/bin" \
    BSDRUNNER_PF_PROFILE_DIR="$profile_dir" \
    BSDRUNNER_PF_PROFILE_SCRIPT="$renderer" \
    BSDRUNNER_PF_CONFIG_FILE="$config_file" \
    BSDRUNNER_PF_TEST_LOG="$command_log" \
    BSDRUNNER_PF_TEST_KILLSWITCH_MARKER="$test_root/killswitch" \
    BSDRUNNER_PF_TEST_VALIDATE_FAIL="${BSDRUNNER_PF_TEST_VALIDATE_FAIL:-0}" \
    sh "$backend" "$@"
}

mkdir -p "$profile_dir"
printf '%s\n' \
    'allow_outbound=yes' \
    'block_unsolicited=yes' \
    'allow_diagnostics=yes' \
    'allow_ipv6=yes' \
    'allow_dhcp=yes' \
    'allow_mdns=yes' \
    'dns_leak_protection=yes' \
    'allow_ssh_lan=no' \
    'allow_ssh_tarpit=no' \
    'log_blocked=no' \
    'jail_nat=yes' \
    'jail_interface=bastille0' \
    'jail_ext_if=wlan0' >"$profile_dir/profile.conf"
: >"$command_log"

mkdir "$test_root/killswitch"
touch "$test_root/killswitch/session"
if run_backend set dns_leak_protection no > "$test_root/guard.json"; then fail 'firewall changes must be rejected while the VPN policy is present'; fi
jq -e '.ok == false and (.message | contains("kill switch"))' "$test_root/guard.json" >/dev/null || fail 'guard should explain how to unblock changes'
grep -Fx 'dns_leak_protection=yes' "$profile_dir/profile.conf" >/dev/null || fail 'guard must run before changing settings'
rm "$test_root/killswitch/session"
rmdir "$test_root/killswitch"
pass 'VPN policy marker prevents managed firewall changes before mutation'

snapshot_output="$test_root/snapshot.json"
run_backend snapshot >"$snapshot_output"
jq -e '.ok == true and .settings.dns_leak_protection == true and any(.rules[]; .id == "dns_leak_protection" and .enabled == true)' "$snapshot_output" >/dev/null || fail "snapshot should report DNS leak protection"
pass "PF backend exposes DNS leak protection status"

set_output="$test_root/set-dns-leak-protection.json"
run_backend set dns_leak_protection no >"$set_output"
jq -e '.ok == true and .settings.dns_leak_protection == false' "$set_output" >/dev/null || fail "DNS leak protection should be mutable through the backend"
grep -Fx 'dns_leak_protection=no' "$profile_dir/profile.conf" >/dev/null || fail "DNS leak protection setting should persist"
run_backend set dns_leak_protection yes >/dev/null
pass "PF backend persists the DNS leak protection setting"

mkdir -p "$test_root/bin"
cat >"$test_root/bin/od" <<'EOF'
#!/bin/sh
printf '%s\n' "$BSDRUNNER_TEST_RANDOM_VALUE"
EOF
chmod +x "$test_root/bin/od"
run_backend set allow_ssh_lan yes >/dev/null
BSDRUNNER_TEST_RANDOM_VALUE=44
export BSDRUNNER_TEST_RANDOM_VALUE
run_backend set allow_ssh_tarpit yes >/dev/null
grep -Fx 'ssh_real_port=22245' "$profile_dir/profile.conf" >/dev/null || fail "tarpit port should use system random input"
BSDRUNNER_TEST_RANDOM_VALUE=76
run_backend set allow_ssh_tarpit yes >/dev/null
grep -Fx 'ssh_real_port=22277' "$profile_dir/profile.conf" >/dev/null || fail "new random input should select a different tarpit port"
rm "$test_root/bin/od"
run_backend set allow_ssh_lan no >/dev/null
pass "PF backend selects the tarpit port from system randomness"

policy_output="$test_root/policy.json"
run_backend jail-policy web 10.0.0.20 internet-only 192.168.1.254 >"$policy_output"
jq -e '.ok == true and .message == "Applied outbound policy to web."' "$policy_output" >/dev/null || fail "policy apply should return structured success"
grep -Fx 'web|10.0.0.20|internet-only|192.168.1.254' "$profile_dir/jail-policies.conf" >/dev/null || fail "policy apply should persist validated values"
grep -Fx 'block return out quick on $jail_ext_if inet from 10.0.0.20 to $private_nets' "$config_file" >/dev/null || fail "policy apply should install the rendered internet-only rule"
grep -Fx 'service pf reload' "$command_log" >/dev/null || fail "policy apply should reload PF"
grep -Fx 'pfctl -k 10.0.0.20' "$command_log" >/dev/null || fail "policy apply should clear existing jail states"
pass "PF backend persists, renders, reloads, and activates a jail policy"

printf '%s\n' '# stale output from an older renderer' >>"$config_file"
reloads_before="$(grep -Fc 'service pf reload' "$command_log")"
run_backend apply >"$test_root/renderer-drift.json"
reloads_after="$(grep -Fc 'service pf reload' "$command_log")"
if grep -Fq '# stale output from an older renderer' "$config_file"; then
    fail "apply should replace managed PF output when renderer behavior changes"
fi
[ "$reloads_after" -gt "$reloads_before" ] || fail "renderer changes should reload PF even when friendly settings are unchanged"
pass "PF backend reapplies changed renderer output"

invalid_output="$test_root/invalid.json"
if run_backend jail-policy web 10.0.0.20 unrestricted 192.168.1.254 >"$invalid_output"; then
    fail "invalid policies should be rejected"
fi
jq -e '.ok == false and .message == "Invalid jail outbound policy."' "$invalid_output" >/dev/null || fail "invalid policy errors should be structured"
pass "PF backend rejects invalid outbound policies"

previous_policy="$(cat "$profile_dir/jail-policies.conf")"
failed_output="$test_root/failed.json"
if BSDRUNNER_PF_TEST_VALIDATE_FAIL=1 run_backend jail-policy web 10.0.0.20 none 192.168.1.254 >"$failed_output"; then
    fail "failed PF validation should reject the policy change"
fi
[ "$(cat "$profile_dir/jail-policies.conf")" = "$previous_policy" ] || fail "failed policy apply should restore the previous policy file"
jq -e '.ok == false and .message == "Unable to apply outbound policy to web."' "$failed_output" >/dev/null || fail "failed policy apply should return structured error"
pass "PF backend rolls back policy persistence when validation fails"

forward_output="$test_root/forward.json"
run_backend jail-forward-add web 10.0.0.20 tcp 8080 80 >"$forward_output"
jq -e '.ok == true and .message == "Added port forward for web."' "$forward_output" >/dev/null || fail "port-forward apply should return structured success"
grep -Fx 'web|10.0.0.20|tcp|8080|80' "$profile_dir/jail-port-forwards.conf" >/dev/null || fail "port-forward apply should persist validated values"
grep -Fx 'rdr pass on $jail_ext_if inet proto tcp from any to ($jail_ext_if) port 8080 -> 10.0.0.20 port 80' "$config_file" >/dev/null || fail "port-forward apply should install the rendered redirect"
pass "PF backend persists, renders, and reloads a jail port forward"

conflict_output="$test_root/forward-conflict.json"
if run_backend jail-forward-add media 10.0.0.22 tcp 8080 8080 >"$conflict_output"; then
    fail "duplicate host protocol and port should be rejected"
fi
jq -e '.ok == false and .message == "Host port 8080/tcp is already forwarded."' "$conflict_output" >/dev/null || fail "port-forward conflicts should be structured"
invalid_forward_output="$test_root/invalid-forward.json"
if run_backend jail-forward-add web 10.0.0.20 tcp 70000 80 >"$invalid_forward_output"; then
    fail "out-of-range ports should be rejected"
fi
jq -e '.ok == false and .message == "Invalid host port."' "$invalid_forward_output" >/dev/null || fail "invalid port errors should be structured"
pass "PF backend rejects conflicting and invalid port forwards"

previous_forwards="$(cat "$profile_dir/jail-port-forwards.conf")"
failed_forward_output="$test_root/failed-forward.json"
if BSDRUNNER_PF_TEST_VALIDATE_FAIL=1 run_backend jail-forward-add web 10.0.0.20 udp 8081 81 >"$failed_forward_output"; then
    fail "failed PF validation should reject a port forward"
fi
[ "$(cat "$profile_dir/jail-port-forwards.conf")" = "$previous_forwards" ] || fail "failed forward apply should restore the previous forward file"
jq -e '.ok == false and .message == "Unable to add port forward for web."' "$failed_forward_output" >/dev/null || fail "failed forward apply should return structured error"
pass "PF backend rolls back port-forward persistence when validation fails"

remove_output="$test_root/remove-forward.json"
run_backend jail-forward-remove web 10.0.0.20 tcp 8080 80 >"$remove_output"
jq -e '.ok == true and .message == "Removed port forward from web."' "$remove_output" >/dev/null || fail "port-forward removal should return structured success"
if grep -Fq 'web|10.0.0.20|tcp|8080|80' "$profile_dir/jail-port-forwards.conf"; then
    fail "port-forward removal should delete the persisted mapping"
fi
grep -Fx 'pfctl -k 10.0.0.20' "$command_log" >/dev/null || fail "port-forward removal should clear existing jail states"
pass "PF backend removes a jail port forward and clears states"

printf '%s\n' \
    'web|10.0.0.20|internet-only|192.168.1.254' \
    'build|10.0.0.10|none|192.168.1.254' >"$profile_dir/jail-policies.conf"
printf '%s\n' \
    'web|10.0.0.20|tcp|8080|80' \
    'build|10.0.0.10|udp|5353|5353' >"$profile_dir/jail-port-forwards.conf"
cleanup_policies_before="$(cat "$profile_dir/jail-policies.conf")"
cleanup_forwards_before="$(cat "$profile_dir/jail-port-forwards.conf")"
if BSDRUNNER_PF_TEST_VALIDATE_FAIL=1 run_backend jail-cleanup web 10.0.0.20 >"$test_root/jail-cleanup-failed.json"; then
    fail "failed PF validation should reject jail-record cleanup"
fi
[ "$(cat "$profile_dir/jail-policies.conf")" = "$cleanup_policies_before" ] || fail "failed jail cleanup should restore all policies"
[ "$(cat "$profile_dir/jail-port-forwards.conf")" = "$cleanup_forwards_before" ] || fail "failed jail cleanup should restore all port forwards"
cleanup_output="$test_root/jail-cleanup.json"
run_backend jail-cleanup web 10.0.0.20 >"$cleanup_output"
jq -e '.ok == true and .message == "Removed firewall records for web."' "$cleanup_output" >/dev/null || fail "jail cleanup should return structured success"
if grep -Fq 'web|10.0.0.20|' "$profile_dir/jail-policies.conf" "$profile_dir/jail-port-forwards.conf"; then
    fail "jail cleanup should remove every policy and forward for the deleted jail"
fi
grep -Fx 'build|10.0.0.10|none|192.168.1.254' "$profile_dir/jail-policies.conf" >/dev/null || fail "jail cleanup should preserve unrelated policies"
grep -Fx 'build|10.0.0.10|udp|5353|5353' "$profile_dir/jail-port-forwards.conf" >/dev/null || fail "jail cleanup should preserve unrelated forwards"
pass "PF backend atomically removes all records for one deleted jail"

blackship_output="$test_root/blackship-network.json"
run_backend blackship-network 10.44.0.0/24 wlan0 >"$blackship_output"
jq -e '.ok == true and .message == "BSDRunner firewall profile applied."' "$blackship_output" >/dev/null || fail "Blackship network setup should apply the managed PF profile"
grep -Fx 'blackship_nat=yes' "$profile_dir/profile.conf" >/dev/null || fail "Blackship NAT should persist in the friendly profile"
grep -Fx 'blackship_subnet=10.44.0.0/24' "$profile_dir/profile.conf" >/dev/null || fail "Blackship subnet should persist"
grep -Fx 'nat on $blackship_ext_if inet from $blackship_subnet to any -> ($blackship_ext_if:0)' "$config_file" >/dev/null || fail "Blackship subnet NAT should be rendered"
grep -Fx 'nat-anchor "blackship"' "$config_file" >/dev/null || fail "Blackship NAT anchor should be rendered"
grep -Fx 'rdr-anchor "blackship"' "$config_file" >/dev/null || fail "Blackship redirect anchor should be rendered"
grep -Fx 'anchor "blackship/*"' "$config_file" >/dev/null || fail "Blackship filter namespace should be rendered"
run_backend reload >/dev/null
grep -Fx 'anchor "blackship/*"' "$config_file" >/dev/null || fail "Blackship anchors should survive BSDRunner PF reloads"
pass "PF backend preserves Blackship NAT and anchor namespaces"

printf 'All PF backend tests passed.\n'
