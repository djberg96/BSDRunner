#!/bin/sh

set -eu

repo_root="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
backend="$repo_root/dotfiles/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh"
demo_fixture="$repo_root/dotfiles/.config/bsdrunner/jails/demo-snapshot.json"
jails_qml="$repo_root/dotfiles/.config/quickshell/bsdrunner-jails/shell.qml"
postgres_manifest="$repo_root/dotfiles/.config/bsdrunner/jails/presets/postgres/manifest.toml"
fixtures="$repo_root/tests/fixtures/jails"
fixture_path="$fixtures/bin:/usr/bin:/bin"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-jails-tests.XXXXXX")"
state_dir="$test_root/state"
command_log="$test_root/commands.log"
blackship_fragments="$state_dir/blackship.d"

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

assert_json() {
    file="$1"
    filter="$2"
    description="$3"
    jq -e "$filter" "$file" >/dev/null || fail "$description"
}

run_backend() {
    BSDRUNNER_JAILS_TEST_MODE=1 \
    BSDRUNNER_JAILS_TEST_PATH="$fixture_path" \
    BSDRUNNER_JQ_BIN="${BSDRUNNER_JQ_BIN:-$(command -v jq)}" \
    BSDRUNNER_JAILS_TEST_ETC_DIR="$fixtures/etc" \
    BSDRUNNER_JAILS_TEST_STATE_DIR="$state_dir" \
    BSDRUNNER_JAILS_TEST_FIXTURES="$fixtures" \
    BSDRUNNER_JAILS_TEST_LOG="$command_log" \
    BSDRUNNER_JAILS_TEST_BASTILLE_CONFIG="${BSDRUNNER_JAILS_TEST_BASTILLE_CONFIG:-$fixtures/etc/bastille/bastille.conf}" \
    BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX="${BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX:-$fixtures/etc/bastille-root}" \
    BSDRUNNER_JAILS_TEST_PF_BACKEND="$fixtures/bin/bsdrunner-pf-backend" \
    BSDRUNNER_JAILS_TEST_BLACKSHIP_MANIFEST="$state_dir/blackship.toml" \
    BSDRUNNER_JAILS_TEST_BLACKSHIP_DATA_DIR="$state_dir/blackship-data" \
    BSDRUNNER_JAILS_TEST_BLACKSHIP_CONTEXT_DIR="$state_dir/blackship-contexts" \
    BSDRUNNER_BLACKSHIP_PRESET_SOURCE="$repo_root/dotfiles/.config/bsdrunner/jails/presets" \
    BSDRUNNER_BLACKSHIP_RC_SOURCE="$repo_root/dotfiles/.config/bsdrunner/jails/bsdrunner_blackship.rc" \
    BSDRUNNER_BLACKSHIP_RC_TARGET="$state_dir/bsdrunner_blackship" \
    BSDRUNNER_BLACKSHIP_FIXTURE_MODE="${BSDRUNNER_BLACKSHIP_FIXTURE_MODE:-missing}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_VERSION="${BSDRUNNER_BLACKSHIP_FIXTURE_VERSION:-0.6.2}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_SCHEMA="${BSDRUNNER_BLACKSHIP_FIXTURE_SCHEMA:-1}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_CAPABILITIES_PARTIAL="${BSDRUNNER_BLACKSHIP_FIXTURE_CAPABILITIES_PARTIAL:-0}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_RUNTIME_DUPLICATE="${BSDRUNNER_BLACKSHIP_FIXTURE_RUNTIME_DUPLICATE:-0}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_RCTL_ENABLED="${BSDRUNNER_BLACKSHIP_FIXTURE_RCTL_ENABLED:-1}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_ARMADA_FAIL="${BSDRUNNER_BLACKSHIP_FIXTURE_ARMADA_FAIL:-0}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_EVA_FAIL="${BSDRUNNER_BLACKSHIP_FIXTURE_EVA_FAIL:-0}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_RUNNING="${BSDRUNNER_BLACKSHIP_FIXTURE_RUNNING:-true}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_RM_FAIL="${BSDRUNNER_BLACKSHIP_FIXTURE_RM_FAIL:-0}" \
    BSDRUNNER_BLACKSHIP_FIXTURE_REJECT="${BSDRUNNER_BLACKSHIP_FIXTURE_REJECT:-0}" \
    BSDRUNNER_BLACKSHIP_INSTALL_ARCHIVE="${BSDRUNNER_BLACKSHIP_INSTALL_ARCHIVE:-}" \
    BSDRUNNER_UNAME_SYSTEM="${BSDRUNNER_UNAME_SYSTEM:-FreeBSD}" \
    BSDRUNNER_UNAME_MACHINE="${BSDRUNNER_UNAME_MACHINE:-amd64}" \
    BSDRUNNER_JAILS_TEST_MDO_DENY="${BSDRUNNER_JAILS_TEST_MDO_DENY:-0}" \
    BSDRUNNER_JAILS_TEST_PHYSMEM="${BSDRUNNER_JAILS_TEST_PHYSMEM:-17179869184}" \
    BSDRUNNER_JAILS_TEST_NCPU="${BSDRUNNER_JAILS_TEST_NCPU:-8}" \
    BSDRUNNER_JAILS_TEST_HOST_RESOLV_CONF="${BSDRUNNER_JAILS_TEST_HOST_RESOLV_CONF:-$fixtures/etc/resolv.conf}" \
    BSDRUNNER_JAILS_TEST_RESOLVCONF_INTERFACES_DIR="${BSDRUNNER_JAILS_TEST_RESOLVCONF_INTERFACES_DIR:-$fixtures/etc/resolvconf/interfaces}" \
    BSDRUNNER_JAILS_TEST_DNS_COPY_FAIL="${BSDRUNNER_JAILS_TEST_DNS_COPY_FAIL:-0}" \
    BSDRUNNER_JAILS_TEST_BLACKSHIP_RESOLVER="${BSDRUNNER_JAILS_TEST_BLACKSHIP_RESOLVER:-}" \
    BSDRUNNER_JAILS_TEST_BLACKSHIP_LOCAL_RESOLVER="${BSDRUNNER_JAILS_TEST_BLACKSHIP_LOCAL_RESOLVER:-}" \
    BSDRUNNER_JAILS_TEST_SOURCE_ROOT="${BSDRUNNER_JAILS_TEST_SOURCE_ROOT:-$test_root/source-root}" \
    BSDRUNNER_JAILS_TEST_MOUNT_STATE="${BSDRUNNER_JAILS_TEST_MOUNT_STATE:-$test_root/mounts.state}" \
    BSDRUNNER_BLACKSHIP_TEST_RUNTIME_PATH="${BSDRUNNER_BLACKSHIP_TEST_RUNTIME_PATH:-$state_dir/blackship-data/jails/bsdrunner-web}" \
    BSDRUNNER_JAILS_TEST_NETWORK_READY="${BSDRUNNER_JAILS_TEST_NETWORK_READY:-1}" \
    BSDRUNNER_JAILS_TEST_PF_STATE="${BSDRUNNER_JAILS_TEST_PF_STATE:-}" \
    BSDRUNNER_JAILS_TEST_LOOPBACK_STATE="${BSDRUNNER_JAILS_TEST_LOOPBACK_STATE:-}" \
    BSDRUNNER_JAILS_TEST_LOOPBACK_SOURCE_STATE="${BSDRUNNER_JAILS_TEST_LOOPBACK_SOURCE_STATE:-}" \
    sh "$backend" "$@"
}

command -v jq >/dev/null 2>&1 || fail "jq is required to run the Jails backend tests"
grep -F 'sysvmsg = "new"' "$postgres_manifest" >/dev/null || \
    fail "the PostgreSQL starter template should request a private System V message namespace"
grep -F 'sysvsem = "new"' "$postgres_manifest" >/dev/null || \
    fail "the PostgreSQL starter template should request a private System V semaphore namespace"
grep -F 'sysvshm = "new"' "$postgres_manifest" >/dev/null || \
    fail "the PostgreSQL starter template should request a private System V shared-memory namespace"
pass "the PostgreSQL starter template declares its private IPC requirements"
grep -F 'return storageConfirmation === (blackshipInfo.install_version || "0.6.5")' "$jails_qml" >/dev/null || \
    fail "the Blackship installer confirmation gate should match the pinned release"
pass "Blackship installer confirmation matches the pinned release"
grep -F 'candidate = presetId + "_" + suffix' "$jails_qml" >/dev/null || \
    fail "service starters should derive numbered names from their selected preset"
grep -F 'if (presetId === "blank")' "$jails_qml" >/dev/null || \
    fail "blank starters should require the user to supply a name"
pass "starter names are preset-aware and blank jails remain unnamed"
grep -F 'property string activeTab: "jails"' "$jails_qml" >/dev/null || \
    fail "the Jails UI should use extensible in-window tab state"
grep -F 'visible: root.activeTab === "create"' "$jails_qml" >/dev/null || \
    fail "the creation workflow should replace the inventory inside the same window"
if grep -F 'createPreviewVisible' "$jails_qml" >/dev/null; then
    fail "the creation workflow should not use the former modal visibility state"
fi
if grep -F 'text: "Jail userland"' "$jails_qml" >/dev/null; then
    fail "Blackship service starters should not show the unrelated Bastille thick/thin choice"
fi
pass "service creation uses the in-window Create tab"
[ "$(grep -Fc 'visible: !root.beginnerMapVisible' "$jails_qml")" -ge 1 ] || \
    fail "hiding the beginner map should reveal the compact action rail"
grep -F 'id: compactActionsContent' "$jails_qml" >/dev/null || \
    fail "the collapsed beginner map area should hold jail actions"
grep -F 'id: compactTechnicalMouse' "$jails_qml" >/dev/null || \
    fail "the collapsed beginner map area should hold the technical-details toggle"
grep -F 'id: compactTechnicalDetails' "$jails_qml" >/dev/null || \
    fail "the collapsed beginner map area should hold expanded technical details"
pass "hiding the beginner map replaces it with jail controls"
grep -F 'RESULT — COPY ONE-TIME CREDENTIALS NOW' "$jails_qml" >/dev/null || \
    fail "starter completion should call out one-time credentials"
grep -F 'text: "Activity Log"' "$jails_qml" >/dev/null || \
    fail "jail actions should expose a dedicated activity log"
grep -F 'id: activityLogText' "$jails_qml" >/dev/null || \
    fail "the activity log should expose selectable technical output"
grep -F 'activityPaneVisible = true' "$jails_qml" >/dev/null || \
    fail "running an action should open the activity log"
if grep -F 'id: beginnerActionResult' "$jails_qml" >/dev/null || grep -F 'id: compactActionResult' "$jails_qml" >/dev/null; then
    fail "technical action output should not remain inline in the jail controls"
fi
pass "one-time action details move to a readable, copyable activity pane"
grep -F 'function managerLabel(jail)' "$jails_qml" >/dev/null || \
    fail "technical details should use concise manager names"
[ "$(grep -Fc 'ToolTip.text: String(' "$jails_qml")" -ge 2 ] || \
    fail "technical detail values should expose their full text on hover"
pass "technical details remain readable in both layouts"
grep -F 'activeTab = "manifest"' "$jails_qml" >/dev/null || \
    fail "the Manifest field should open an in-window viewer"
grep -F '"blackship-manifest-view", root.selectedJailName' "$jails_qml" >/dev/null || \
    fail "the manifest viewer should use the guarded backend action"
grep -F 'root.manifestOperation === "apply" ? "blackship-manifest-apply" : "blackship-manifest-preview"' "$jails_qml" >/dev/null || \
    fail "the manifest editor should expose guarded preview and apply operations"
grep -F 'readOnly: root.manifestLoading || root.manifestBusy' "$jails_qml" >/dev/null || \
    fail "the managed manifest should be editable when it is not loading or applying"
grep -F 'stdinEnabled: true' "$jails_qml" >/dev/null || \
    fail "the manifest editor should send content over standard input instead of process arguments"
grep -F 'text: "Dry Run"' "$jails_qml" >/dev/null || \
    fail "the manifest editor should offer a dry run before apply"
pass "the managed manifest supports guarded editing, dry runs, and apply"
grep -F 'visible: root.activeTab === "resources"' "$jails_qml" >/dev/null || \
    fail "resource limits should open in a dedicated in-window tab"
grep -F 'function recommendedResourceLimits(jail)' "$jails_qml" >/dev/null || \
    fail "the resource editor should provide preset-aware recommendations"
grep -F '"blackship-resource-limits", root.activeActionName' "$jails_qml" >/dev/null || \
    fail "resource changes should use the guarded backend action"
grep -F 'These are maximums, not reservations.' "$jails_qml" >/dev/null || \
    fail "the resource editor should explain ceilings in beginner language"
pass "Blackship resource limits use a guarded beginner-oriented in-window editor"
grep -F 'visible: root.activeTab === "sources"' "$jails_qml" >/dev/null || \
    fail "source folders should open in a dedicated in-window tab"
grep -F '"label": "Attach source folder"' "$jails_qml" >/dev/null || \
    fail "managed running jails should expose the source-folder action"
grep -F 'Read-only • noexec • nosuid' "$jails_qml" >/dev/null || \
    fail "source-folder review should explain every mount restriction"
grep -F '"blackship-source-attach", root.activeActionName' "$jails_qml" >/dev/null || \
    fail "source attachments should use the guarded backend action"
grep -F '"blackship-source-detach", root.activeActionName' "$jails_qml" >/dev/null || \
    fail "source detachment should use the guarded backend action"
grep -F '"--pick-directory"' "$jails_qml" >/dev/null || \
    fail "the source-folder Browse button should launch BSDRunner Files in directory-picker mode"
grep -F 'onClicked: root.browseSourceFolder()' "$jails_qml" >/dev/null || \
    fail "the source-folder Browse button should use the custom folder browser"
grep -F 'text: "Attached source folders"' "$jails_qml" >/dev/null || \
    fail "the selected-jail panel should list attached source folders"
grep -F 'visible: root.selectedSourceAttachments.length > 0' "$jails_qml" >/dev/null || \
    fail "the selected-jail source-folder list should stay hidden when empty"
pass "Blackship source folders use a guarded temporary read-only workflow"
grep -F 'visible: root.activeTab === "delete"' "$jails_qml" >/dev/null || \
    fail "jail deletion should open in a dedicated in-window tab"
grep -F 'text: "Danger zone"' "$jails_qml" >/dev/null || \
    fail "permanent deletion should live in a separately labeled danger zone"
grep -F 'deleteConfirmation !== selectedJail.name' "$jails_qml" >/dev/null || \
    fail "permanent deletion should require the exact selected jail name"
grep -F 'BSDRunner will not force-delete a running jail.' "$jails_qml" >/dev/null || \
    fail "the delete review should explain the stop-first rule"
grep -F '"blackship-delete", root.activeActionName, root.activeActionName' "$jails_qml" >/dev/null || \
    fail "confirmed deletion should use the guarded backend action"
pass "Blackship deletion uses a stop-first, typed-name beginner review"
grep -F 'if (jail.full_name && jail.full_name !== jail.name)' "$jails_qml" >/dev/null || \
    fail "the jail inventory should treat Blackship runtime names as aliases"
pass "the jail inventory recognizes Blackship runtime-name aliases"
grep -F 'RUN install -d -o nobody -g nobody /var/lib/ollama' "$repo_root/dotfiles/.config/bsdrunner/jails/presets/ollama/Jailfile" >/dev/null || \
    fail "the Ollama preset should provide its unprivileged service user with a writable home"
grep -F 'HOME=/var/lib/ollama' "$repo_root/dotfiles/.config/bsdrunner/jails/presets/ollama/Jailfile" >/dev/null || \
    fail "the Ollama rc service should use its writable data directory as HOME"
grep -F 'OLLAMA_NO_CLOUD=1' "$repo_root/dotfiles/.config/bsdrunner/jails/presets/ollama/Jailfile" >/dev/null || \
    fail "the isolated Ollama preset should disable cloud features in the application"
grep -F 'RUN sysrc ollama_context_length=32768' "$repo_root/dotfiles/.config/bsdrunner/jails/presets/ollama/Jailfile" >/dev/null || \
    fail "the Ollama preset should provide enough context for coding-agent workloads"
pass "the Ollama service stays unprivileged with cloud features disabled and a 32K context window"
grep -F "console_command=\"\${privilege_prefix}blackship --config '\$blackship_manifest'\"" "$backend" >/dev/null || \
    fail "Blackship consoles should start with the shared project manifest"
grep -F "console_command=\"\$console_command --config '\$config_path'\"" "$backend" >/dev/null || \
    fail "Blackship consoles should include every per-jail manifest"
pass "Blackship consoles delegate to Blackship 0.6.2"
[ "$(grep -Fc 'visible: root.selectedJail && root.selectedJail.backend === "bastille"' "$jails_qml")" -ge 2 ] || \
    fail "legacy simple-service controls should be hidden for Blackship jails"
pass "legacy simple-service controls stay out of Blackship jail details"

demo_output="$test_root/demo.json"
BSDRUNNER_JAILS_FIXTURE="$demo_fixture"
export BSDRUNNER_JAILS_FIXTURE
run_backend snapshot >"$demo_output"
assert_json "$demo_output" \
    '.ok == true and .schema_version == 2 and .demo == true and .message == "Loaded Jails demo data." and (.running | length) == 0 and (.configured | length) == 0 and (.bastille | length) == 1 and .blackship.compatible == true and .blackship.rctl_enabled == true and .blackship.managed[0].limits.enabled == true and (.blackship.inventory.data.jails | length) == 2 and .outbound_policies[0].policy == "internet-only" and .port_forwards == [{"name":"legacy-build","ipv4":"10.0.0.22","protocol":"tcp","host_port":8080,"jail_port":80}] and .simple_services[0].service == "nginx"' \
    "demo fixture should satisfy the snapshot contract"
pass "demo fixture satisfies the snapshot contract"

: >"$command_log"
demo_preview_output="$test_root/demo-preview.json"
run_backend preview demo-web 15.0-RELEASE 10.0.0.40/24 no >"$demo_preview_output"
assert_json "$demo_preview_output" \
    '.ok == true and .mutates == false and .backend == "bastille" and .ready == true and .checks.release_bootstrapped == true and .checks.dns_ready == true and .commands[0] == "bastille create --thick --no-boot demo-web 15.0-RELEASE 10.0.0.40/24" and (.commands[1] | endswith("/etc/resolv.conf"))' \
    "demo mode should allow a read-only create preview"
[ ! -s "$command_log" ] || fail "create preview should not execute fixture commands"
pass "demo mode allows the read-only create preview"

demo_blackship_preview="$test_root/demo-blackship-preview.json"
run_backend blackship-preset-preview ollama demo-ai 15.0-RELEASE 10.0.1.20/24 no internet-only >"$demo_blackship_preview"
assert_json "$demo_blackship_preview" \
    '.ok == true and .mutates == false and .backend == "blackship" and .ready == true and .preset == "ollama" and any(.notes[]; contains("Demo preview only"))' \
    "demo mode should expose the Blackship starter review without host setup"
pass "demo mode previews Blackship starters"

demo_action_output="$test_root/demo-action.json"
if run_backend start web native >"$demo_action_output"; then
    fail "demo mode should reject lifecycle actions"
fi
assert_json "$demo_action_output" \
    '.ok == false and .message == "Actions are disabled in demo mode."' \
    "demo mode should explain why lifecycle actions are disabled"
pass "demo mode rejects lifecycle actions"

BSDRUNNER_JAILS_FIXTURE="$test_root/missing-demo.json"
missing_demo_output="$test_root/missing-demo-output.json"
if run_backend snapshot >"$missing_demo_output"; then
    fail "a missing demo fixture should fail safely"
fi
assert_json "$missing_demo_output" \
    '.ok == false and .message == "Unable to load Jails demo data."' \
    "a missing demo fixture should return a structured error"
pass "missing demo data fails safely"
unset BSDRUNNER_JAILS_FIXTURE

snapshot_output="$test_root/snapshot.json"
run_backend snapshot >"$snapshot_output"
assert_json "$snapshot_output" \
    '.ok == true and .tools == {"jls":true,"jail":true,"service":true,"bastille":true,"mdo":true}' \
    "snapshot should report fixture-backed tools"
assert_json "$snapshot_output" \
    '.services == {"jail":"YES","bastille":"NO"}' \
    "snapshot should report fixture-backed service settings"
assert_json "$snapshot_output" \
    '.host_release == "15.0-RELEASE" and .bastille_setup == true and .bastille_releases == ["14.3-RELEASE","15.0-RELEASE"]' \
    "snapshot should report host and Bastille release readiness"
assert_json "$snapshot_output" \
    '.storage.configured == true and .storage.initialized == true and (.storage.prefix | endswith("/tests/fixtures/jails/etc/bastille-root")) and .storage.zfs_prefix == "bastille" and .storage.pools == ["zroot","tank"]' \
    "snapshot should report Bastille storage and detected pools"
assert_json "$snapshot_output" \
    '.network == {"ready":true,"loopback_ready":true,"pf_running":true,"nat_ready":true,"rdr_anchor_ready":true,"filter_anchor_ready":true,"loopback_interface":"bastille0","external_interface":"wlan0","recommended_address":"10.0.0.20/24"}' \
    "snapshot should report fixture-backed Bastille network readiness"
assert_json "$snapshot_output" \
    '(.running | length) == 2 and .running[0].name == "api" and .running[1].ipv6 == "none"' \
    "snapshot should parse jls output"
assert_json "$snapshot_output" \
    '(.configured | length) == 3 and ([.configured[].name] | sort) == ["api","metrics","worker"]' \
    "snapshot should parse jail.conf fixtures"
assert_json "$snapshot_output" \
    '(.bastille | length) == 2 and .bastille[0].state == "running" and .bastille[0].release == "15.0-RELEASE" and .bastille[0].autostart == "YES" and .bastille[1].state == "stopped" and .bastille[1].release == "14.3-RELEASE" and .bastille[1].autostart == "NO"' \
    "snapshot should parse rich Bastille metadata"
assert_json "$snapshot_output" \
    '.outbound_policies == [{"name":"cache","ipv4":"10.0.0.9","policy":"internet-only","resolver":"192.0.2.53"},{"name":"build","ipv4":"10.0.0.10","policy":"none","resolver":"192.0.2.53"}]' \
    "snapshot should expose persisted jail outbound policies"
assert_json "$snapshot_output" \
    '.port_forwards == [{"name":"cache","ipv4":"10.0.0.9","protocol":"tcp","host_port":8080,"jail_port":80},{"name":"build","ipv4":"10.0.0.10","protocol":"udp","host_port":5353,"jail_port":5353}]' \
    "snapshot should expose persisted jail port forwards"
assert_json "$snapshot_output" \
    '(.simple_services | length) == 2 and (.simple_services[] | select(.name == "cache")) == {"name":"cache","ipv4":"10.0.0.9","service":"nginx","package":"nginx","label":"nginx","description":"Static web server and reverse proxy","port":80,"status_known":true,"installed":true,"enabled":true,"running":true} and (.simple_services[] | select(.name == "build")) == {"name":"build","ipv4":"10.0.0.10","service":"nginx","package":"nginx","label":"nginx","description":"Static web server and reverse proxy","port":80,"status_known":true,"installed":false,"enabled":false,"running":false}' \
    "snapshot should expose guarded nginx service status for Bastille jails"
pass "snapshot parses native and Bastille fixtures"

unready_prefix="$test_root/unready-bastille"
mkdir -p "$unready_prefix"
unready_snapshot="$test_root/unready-snapshot.json"
BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX="$unready_prefix" run_backend snapshot >"$unready_snapshot"
assert_json "$unready_snapshot" \
    '.ok == true and .tools.bastille == true and .bastille_setup == false and .bastille_releases == [] and .storage.configured == false and .storage.initialized == false' \
    "an installed Bastille without initialized storage should not be reported ready"
: >"$command_log"
unready_bootstrap="$test_root/unready-bootstrap.json"
if BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX="$unready_prefix" run_backend bootstrap 15.0-RELEASE 15.0-RELEASE >"$unready_bootstrap"; then
    fail "release bootstrap should require initialized Bastille storage"
fi
assert_json "$unready_bootstrap" \
    '.ok == false and .message == "Bastille storage is not configured."' \
    "release bootstrap should explain missing Bastille storage"
[ ! -s "$command_log" ] || fail "missing Bastille storage should block mutation commands"
pass "Bastille storage readiness is checked before provisioning"

: >"$command_log"
storage_preview="$test_root/storage-preview.json"
run_backend storage-preview zroot >"$storage_preview"
assert_json "$storage_preview" \
    '.ok == true and .mutates == false and .pool == "zroot" and (.prefix | endswith("/tests/fixtures/jails/etc/bastille-root")) and .target_dataset == "zroot/bastille" and .target_exists == false and .command == "bastille setup storage zroot"' \
    "storage preview should describe the conventional Bastille dataset"
[ ! -s "$command_log" ] || fail "storage preview should not execute Bastille"

run_backend storage-preview tank >"$storage_preview"
assert_json "$storage_preview" \
    '.target_dataset == "tank/bastille" and .target_exists == true' \
    "storage preview should report an existing conventional dataset"

storage_setup="$test_root/storage-setup.json"
if BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX="$unready_prefix" run_backend storage-setup zroot wrong >"$storage_setup"; then
    fail "storage setup should require exact pool confirmation"
fi
assert_json "$storage_setup" \
    '.ok == false and .message == "Storage confirmation did not match."' \
    "storage setup should explain a mismatched confirmation"
[ ! -s "$command_log" ] || fail "rejected storage setup should not execute Bastille"

BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX="$unready_prefix" run_backend storage-setup zroot zroot >"$storage_setup"
assert_json "$storage_setup" \
    '.ok == true and .message == "Configured Bastille storage on zroot." and .details == "Bastille action completed."' \
    "storage setup should return structured success"
grep -Fx 'mdo bastille setup storage zroot' "$command_log" >/dev/null || fail "storage setup should use mdo"
grep -Fx 'bastille setup storage zroot' "$command_log" >/dev/null || fail "storage setup should call only the Bastille storage subcommand"
pass "storage setup is previewed, confirmed, and narrowly dispatched"

: >"$command_log"
network_preview="$test_root/network-preview.json"
run_backend network-preview 10.0.0.20/24 >"$network_preview"
assert_json "$network_preview" \
    '.ok == true and .mutates == false and .ready == true and .address == "10.0.0.20/24" and .loopback_interface == "bastille0" and .external_interface == "wlan0" and .checks == {"loopback_ready":true,"pf_running":true,"nat_ready":true,"rdr_anchor_ready":true,"filter_anchor_ready":true,"address_route_safe":true}' \
    "network preview should report a ready non-overlapping jail network"
[ ! -s "$command_log" ] || fail "network preview should not execute setup commands"

run_backend network-preview 192.168.1.20/24 >"$network_preview"
assert_json "$network_preview" \
    '.ok == true and .ready == false and .checks.address_route_safe == false' \
    "network preview should reject an address on the host LAN"

network_setup="$test_root/network-setup.json"
if run_backend network-setup 10.0.0.20/24 wrong >"$network_setup"; then
    fail "network setup should require exact address confirmation"
fi
assert_json "$network_setup" \
    '.ok == false and .message == "Network confirmation did not match."' \
    "network setup should explain a mismatched confirmation"
[ ! -s "$command_log" ] || fail "rejected network setup should not execute setup commands"

loopback_state="$test_root/loopback-ready"
pf_state="$test_root/pf-ready"
BSDRUNNER_JAILS_TEST_LOOPBACK_STATE="$loopback_state" \
BSDRUNNER_JAILS_TEST_NETWORK_READY=0 \
BSDRUNNER_JAILS_TEST_PF_STATE="$pf_state" \
run_backend network-setup 10.0.0.20/24 10.0.0.20/24 >"$network_setup"
assert_json "$network_setup" \
    '.ok == true and .message == "Configured Bastille jail networking."' \
    "network setup should return structured success"
grep -Fx 'mdo bastille setup --yes loopback' "$command_log" >/dev/null || fail "network setup should configure Bastille loopback without a hidden prompt"
grep -Fx 'bastille setup --yes loopback' "$command_log" >/dev/null || fail "network setup should call Bastille's narrow noninteractive loopback subcommand"
grep -Fx 'pf-backend jail-network bastille0 wlan0' "$command_log" >/dev/null || fail "network setup should delegate NAT to BSDRunner PF"

network_snapshot="$test_root/network-snapshot.json"
BSDRUNNER_JAILS_TEST_LOOPBACK_STATE="$loopback_state" \
BSDRUNNER_JAILS_TEST_NETWORK_READY=0 \
BSDRUNNER_JAILS_TEST_PF_STATE="$pf_state" \
run_backend snapshot >"$network_snapshot"
assert_json "$network_snapshot" \
    '.network.ready == true and .network.loopback_ready == true and .network.nat_ready == true and .network.rdr_anchor_ready == true and .network.filter_anchor_ready == true' \
    "network setup should satisfy the next readiness snapshot"
pass "network setup is host-aware, confirmed, and split between Bastille and BSDRunner PF"

: >"$command_log"
rm -f "$loopback_state" "$pf_state"
loopback_source_state="$test_root/loopback-source-ready"
BSDRUNNER_JAILS_TEST_LOOPBACK_STATE="$loopback_state" \
BSDRUNNER_JAILS_TEST_LOOPBACK_SOURCE_STATE="$loopback_source_state" \
BSDRUNNER_JAILS_TEST_NETWORK_READY=0 \
BSDRUNNER_JAILS_TEST_PF_STATE="$pf_state" \
run_backend network-setup 10.0.0.20/24 10.0.0.20/24 >"$network_setup"
assert_json "$network_setup" \
    '.ok == true and .message == "Configured Bastille jail networking."' \
    "network setup should recover Bastille's configured but unrenamed loopback"
grep -Fx 'mdo bastille setup --yes loopback' "$command_log" >/dev/null || fail "loopback recovery should begin with Bastille's supported setup command"
grep -Fx 'mdo ifconfig lo1 name bastille0' "$command_log" >/dev/null || fail "loopback recovery should apply Bastille's explicit rc.conf rename"
grep -Fx 'pf-backend jail-network bastille0 wlan0' "$command_log" >/dev/null || fail "recovered loopback should be passed to BSDRunner PF"
pass "network setup repairs Bastille's configured but unrenamed loopback"

: >"$command_log"
configured_only_config="$test_root/configured-bastille.conf"
printf '%s\n' \
    'bastille_prefix="/usr/local/bastille"' \
    'bastille_zfs_enable="YES"' \
    'bastille_zfs_zpool="zroot"' \
    'bastille_zfs_prefix="bastille"' >"$configured_only_config"
configured_bootstrap="$test_root/configured-bootstrap.json"
BSDRUNNER_JAILS_TEST_BASTILLE_CONFIG="$configured_only_config" \
BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX="$unready_prefix" \
run_backend bootstrap 14.4-RELEASE 14.4-RELEASE >"$configured_bootstrap"
assert_json "$configured_bootstrap" \
    '.ok == true and .message == "Bootstrapped 14.4-RELEASE."' \
    "a configured pool should allow the first bootstrap to initialize storage"
grep -Fx 'mdo bastille bootstrap --update 14.4-RELEASE' "$command_log" >/dev/null || fail "first bootstrap should run through mdo"
pass "configured ZFS storage can be initialized by the first bootstrap"

: >"$command_log"
preview_output="$test_root/preview.json"
run_backend preview web 15.0-RELEASE 10.0.0.20/24 yes >"$preview_output"
assert_json "$preview_output" \
    '.ok == true and .mutates == false and .ready == true and .inputs == {"name":"web","release":"15.0-RELEASE","address":"10.0.0.20/24","autostart":"yes","jail_type":"thick","outbound_policy":"internet-only"} and .checks == {"bastille_installed":true,"bastille_setup":true,"storage_configured":true,"network_ready":true,"dns_ready":true,"release_bootstrapped":true,"name_available":true,"address_available":true,"address_route_safe":true,"host_release":"15.0-RELEASE","host_compatible":true} and .commands[0] == "bastille create --thick web 15.0-RELEASE 10.0.0.20/24" and (.commands[1] | startswith("bastille cp web ") and endswith(" /etc/resolv.conf")) and .commands[2] == "bsdrunner-pf-backend.sh jail-policy web 10.0.0.20 internet-only 192.0.2.53"' \
    "create preview should return an exact non-mutating Bastille plan"
[ ! -s "$command_log" ] || fail "create preview should not execute Bastille"

thin_preview_output="$test_root/thin-preview.json"
run_backend preview web 15.0-RELEASE 10.0.0.20/24 yes thin >"$thin_preview_output"
assert_json "$thin_preview_output" \
    '.ok == true and .inputs.jail_type == "thin" and .commands[0] == "bastille create web 15.0-RELEASE 10.0.0.20/24" and (.commands[1] | endswith("/etc/resolv.conf")) and (.notes[0] | contains("thin service jail"))' \
    "thin preview should omit Bastille's thick-jail flag and explain shared userland"
[ ! -s "$command_log" ] || fail "thin preview should remain read-only"

offline_preview_output="$test_root/offline-preview.json"
run_backend preview web 15.0-RELEASE 10.0.0.20/24 yes thick none >"$offline_preview_output"
assert_json "$offline_preview_output" \
    '.ok == true and .inputs.outbound_policy == "none" and .commands[2] == "bsdrunner-pf-backend.sh jail-policy web 10.0.0.20 none 192.0.2.53" and any(.notes[]; contains("No outbound"))' \
    "create preview should expose the no-outbound policy"
[ ! -s "$command_log" ] || fail "outbound policy previews should remain read-only"

bootstrap_preview_output="$test_root/bootstrap-preview.json"
run_backend preview web 14.4-RELEASE 10.0.0.20/24 no >"$bootstrap_preview_output"
assert_json "$bootstrap_preview_output" \
    '.ready == true and .checks.release_bootstrapped == false and .checks.host_compatible == true and .commands[0:2] == ["bastille bootstrap --update 14.4-RELEASE","bastille create --thick --no-boot web 14.4-RELEASE 10.0.0.20/24"] and (.commands[2] | endswith("/etc/resolv.conf"))' \
    "create preview should bootstrap a missing compatible release"

collision_preview_output="$test_root/collision-preview.json"
run_backend preview cache 15.0-RELEASE 10.0.0.10/24 yes >"$collision_preview_output"
assert_json "$collision_preview_output" \
    '.ok == true and .ready == false and .checks.name_available == false and .checks.address_available == false and .message == "Create preview needs attention. Nothing was changed."' \
    "create preview should report name and address collisions"

newer_preview_output="$test_root/newer-preview.json"
run_backend preview future 16.0-RELEASE 10.0.0.30/24 yes >"$newer_preview_output"
assert_json "$newer_preview_output" \
    '.ok == true and .ready == false and .checks.host_release == "15.0-RELEASE" and .checks.host_compatible == false' \
    "create preview should flag a jail release newer than the host"
[ ! -s "$command_log" ] || fail "host-aware previews should remain read-only"

missing_dns_preview_output="$test_root/missing-dns-preview.json"
BSDRUNNER_JAILS_TEST_HOST_RESOLV_CONF="$test_root/missing-resolv.conf" \
BSDRUNNER_JAILS_TEST_RESOLVCONF_INTERFACES_DIR="$test_root/missing-resolvconf" \
run_backend preview web 15.0-RELEASE 10.0.0.20/24 yes >"$missing_dns_preview_output"
assert_json "$missing_dns_preview_output" \
    '.ok == true and .ready == false and .checks.dns_ready == false and any(.notes[]; contains("No non-loopback DNS resolver was detected"))' \
    "create preview should block a jail with no reachable resolver"
[ ! -s "$command_log" ] || fail "DNS readiness previews should remain read-only"

invalid_preview_output="$test_root/invalid-preview.json"
if run_backend preview 'bad name' 15.0-RELEASE 10.0.0.20 yes >"$invalid_preview_output"; then
    fail "create preview should reject invalid jail names"
fi
assert_json "$invalid_preview_output" \
    '.ok == false and .message == "Invalid jail name."' \
    "create preview should return structured validation errors"
if run_backend preview web 15.0-RELEASE '10.0.0.20;reboot' yes >"$invalid_preview_output"; then
    fail "create preview should reject unsafe addresses"
fi
assert_json "$invalid_preview_output" \
    '.ok == false and .message == "Invalid jail address."' \
    "create preview should reject unsafe address characters"
if run_backend preview web 15.0-RELEASE 10.0.0.20/24 yes clone >"$invalid_preview_output"; then
    fail "create preview should reject unsupported jail types"
fi
assert_json "$invalid_preview_output" \
    '.ok == false and .message == "Invalid jail type."' \
    "create preview should reject unsupported jail types"
if run_backend preview web 15.0-RELEASE 10.0.0.20/24 yes thick unrestricted >"$invalid_preview_output"; then
    fail "create preview should reject unsupported outbound policies"
fi
assert_json "$invalid_preview_output" \
    '.ok == false and .message == "Invalid outbound policy."' \
    "create preview should reject unsupported outbound policies"
pass "create preview is exact, read-only, and validated"

: >"$command_log"
bootstrap_output="$test_root/bootstrap.json"
run_backend bootstrap 14.4-RELEASE 14.4-RELEASE >"$bootstrap_output"
assert_json "$bootstrap_output" \
    '.ok == true and .message == "Bootstrapped 14.4-RELEASE." and .details == "Bastille action completed."' \
    "release bootstrap should return a structured success"
grep -Fx 'mdo bastille bootstrap --update 14.4-RELEASE' "$command_log" >/dev/null || fail "release bootstrap should use mdo"
grep -Fx 'bastille bootstrap --update 14.4-RELEASE' "$command_log" >/dev/null || fail "release bootstrap should call Bastille"
pass "release bootstrap uses the guarded command path"

: >"$command_log"
create_output="$test_root/create.json"
run_backend create basic 15.0-RELEASE 10.0.0.30/24 no basic >"$create_output"
assert_json "$create_output" \
    '.ok == true and .message == "Created basic." and (.details | contains("Configured jail DNS from"))' \
    "basic jail creation should return a structured success"
grep -Fx 'mdo bastille create --thick --no-boot basic 15.0-RELEASE 10.0.0.30/24' "$command_log" >/dev/null || fail "jail creation should use mdo"
grep -Fx 'bastille create --thick --no-boot basic 15.0-RELEASE 10.0.0.30/24' "$command_log" >/dev/null || fail "jail creation should call Bastille with exact arguments"
grep -Fx "mdo bastille cp basic $fixtures/etc/resolvconf/interfaces/wlan0 /etc/resolv.conf" "$command_log" >/dev/null || fail "jail creation should install the reachable upstream resolver through mdo"
grep -Fx "bastille cp basic $fixtures/etc/resolvconf/interfaces/wlan0 /etc/resolv.conf" "$command_log" >/dev/null || fail "jail creation should replace a host-only loopback resolver"
grep -Fx 'pf-backend jail-policy basic 10.0.0.30 internet-only 192.0.2.53' "$command_log" >/dev/null || fail "jail creation should apply the recommended internet-only policy"

run_backend create lean 15.0-RELEASE 10.0.0.31/24 yes lean thin >"$create_output"
assert_json "$create_output" \
    '.ok == true and .message == "Created lean."' \
    "thin jail creation should return a structured success"
grep -Fx 'mdo bastille create lean 15.0-RELEASE 10.0.0.31/24' "$command_log" >/dev/null || fail "thin jail creation should use Bastille's default thin mode through mdo"
grep -Fx 'bastille create lean 15.0-RELEASE 10.0.0.31/24' "$command_log" >/dev/null || fail "thin jail creation should omit the thick-jail flag"
grep -Fx "mdo bastille cp lean $fixtures/etc/resolvconf/interfaces/wlan0 /etc/resolv.conf" "$command_log" >/dev/null || fail "thin jail creation should install the same reachable resolver"
grep -Fx 'pf-backend jail-policy lean 10.0.0.31 internet-only 192.0.2.53' "$command_log" >/dev/null || fail "thin jail creation should apply its outbound policy"
pass "thick and thin jail creation use guarded command paths with working DNS"

: >"$command_log"
dns_copy_warning_output="$test_root/dns-copy-warning.json"
BSDRUNNER_JAILS_TEST_DNS_COPY_FAIL=1 \
run_backend create dnswarn 15.0-RELEASE 10.0.0.32/24 yes dnswarn >"$dns_copy_warning_output"
assert_json "$dns_copy_warning_output" \
    '.ok == true and .message == "Created dnswarn, but DNS setup needs attention." and (.details | contains("The jail exists"))' \
    "a post-create DNS copy failure should preserve and clearly report the created jail"
grep -Fx 'mdo bastille create --thick dnswarn 15.0-RELEASE 10.0.0.32/24' "$command_log" >/dev/null || fail "DNS copy failure test should create the jail first"
grep -Fx "mdo bastille cp dnswarn $fixtures/etc/resolvconf/interfaces/wlan0 /etc/resolv.conf" "$command_log" >/dev/null || fail "DNS copy failure test should attempt the resolver copy"
pass "post-create DNS failures preserve the jail and report remediation"

: >"$command_log"
guarded_create_output="$test_root/guarded-create.json"
if run_backend create basic 15.0-RELEASE 10.0.0.30/24 yes wrong >"$guarded_create_output"; then
    fail "jail creation should require an exact name confirmation"
fi
assert_json "$guarded_create_output" \
    '.ok == false and .message == "Jail confirmation did not match."' \
    "jail creation should explain a mismatched confirmation"
if run_backend create future 14.4-RELEASE 10.0.0.31/24 yes future >"$guarded_create_output"; then
    fail "jail creation should require a bootstrapped release"
fi
assert_json "$guarded_create_output" \
    '.ok == false and .message == "The selected release is not bootstrapped."' \
    "jail creation should reject a missing release"
if run_backend create cache 15.0-RELEASE 10.0.0.31/24 yes cache >"$guarded_create_output"; then
    fail "jail creation should reject an existing name"
fi
assert_json "$guarded_create_output" \
    '.ok == false and .message == "The jail name is already in use."' \
    "jail creation should reject a last-minute collision"
if BSDRUNNER_JAILS_TEST_HOST_RESOLV_CONF="$test_root/missing-resolv.conf" \
   BSDRUNNER_JAILS_TEST_RESOLVCONF_INTERFACES_DIR="$test_root/missing-resolvconf" \
   run_backend create dnsless 15.0-RELEASE 10.0.0.32/24 yes dnsless >"$guarded_create_output"; then
    fail "jail creation should require a reachable DNS resolver"
fi
assert_json "$guarded_create_output" \
    '.ok == false and .message == "No jail-safe DNS resolver was detected."' \
    "jail creation should explain missing DNS before invoking Bastille"
[ ! -s "$command_log" ] || fail "rejected jail creation should not execute mutating commands"
pass "jail creation revalidates confirmation, release, and collisions"

empty_bin="$test_root/empty-bin"
mkdir -p "$empty_bin"
for utility in awk cat date mkdir; do
    ln -s "$(command -v "$utility")" "$empty_bin/$utility"
done
missing_tools_output="$test_root/missing-tools.json"
BSDRUNNER_JAILS_TEST_MODE=1 \
BSDRUNNER_JAILS_TEST_PATH="$empty_bin" \
BSDRUNNER_JAILS_TEST_ETC_DIR="$fixtures/etc" \
BSDRUNNER_JAILS_TEST_STATE_DIR="$state_dir" \
sh "$backend" snapshot >"$missing_tools_output"
assert_json "$missing_tools_output" \
    '.ok == true and .tools == {"jls":false,"jail":false,"service":false,"bastille":false,"mdo":false} and .blackship.available == false and .running == [] and .bastille == [] and (.configured | length) == 3' \
    "snapshot should remain useful when jail commands are unavailable"
pass "missing host tools produce a valid read-only snapshot"

: >"$command_log"
native_action_output="$test_root/native-action.json"
run_backend start api native >"$native_action_output"
assert_json "$native_action_output" \
    '.ok == true and .message == "start api." and .details == "Native jail action completed."' \
    "native lifecycle action should return command output"
grep -Fx 'mdo service jail start api' "$command_log" >/dev/null || fail "native lifecycle action should use mdo"
grep -Fx 'service jail start api' "$command_log" >/dev/null || fail "native lifecycle action should call service(8)"
pass "native lifecycle action uses the guarded command path"

: >"$command_log"
policy_action_output="$test_root/policy-action.json"
run_backend policy-set cache 10.0.0.9 none cache >"$policy_action_output"
assert_json "$policy_action_output" \
    '.ok == true and .message == "Applied outbound policy to cache."' \
    "outbound policy changes should return a structured success"
grep -Fx 'pf-backend jail-policy cache 10.0.0.9 none 192.0.2.53' "$command_log" >/dev/null || fail "outbound policy changes should delegate exact values to the PF backend"
if run_backend policy-set cache 10.0.0.9 lan wrong >"$test_root/invalid-policy.json"; then
    fail "outbound policy changes should require exact jail confirmation"
fi
pass "existing Bastille jails can apply guarded outbound policies"

: >"$command_log"
forward_action_output="$test_root/forward-action.json"
run_backend forward-add cache 10.0.0.9 tcp 8443 443 cache >"$forward_action_output"
assert_json "$forward_action_output" \
    '.ok == true and .message == "Added port forward for cache."' \
    "port-forward additions should return a structured success"
grep -Fx 'pf-backend jail-forward-add cache 10.0.0.9 tcp 8443 443' "$command_log" >/dev/null || fail "port-forward additions should delegate exact values to the PF backend"
run_backend forward-remove cache 10.0.0.9 tcp 8443 443 cache >"$test_root/forward-remove.json"
assert_json "$test_root/forward-remove.json" \
    '.ok == true and .message == "Removed port forward from cache."' \
    "port-forward removals should return a structured success"
grep -Fx 'pf-backend jail-forward-remove cache 10.0.0.9 tcp 8443 443' "$command_log" >/dev/null || fail "port-forward removals should delegate exact values to the PF backend"
if run_backend forward-add cache 10.0.0.9 tcp 8443 443 wrong >"$test_root/invalid-forward-confirmation.json"; then
    fail "port-forward changes should require exact jail confirmation"
fi
if run_backend forward-add cache 10.0.0.9 sctp 8443 443 cache >"$test_root/invalid-forward-protocol.json"; then
    fail "port-forward changes should reject unsupported protocols"
fi
pass "existing Bastille jails can add and remove guarded port forwards"

: >"$command_log"
service_install_output="$test_root/service-install.json"
run_backend service-action cache 10.0.0.9 nginx install cache >"$service_install_output"
assert_json "$service_install_output" \
    '.ok == true and .message == "Installed, enabled, and started nginx in cache."' \
    "guided nginx installation should return a structured success"
grep -Fx 'mdo sudo -n bastille pkg -y cache install nginx' "$command_log" >/dev/null || fail "guided install should cross the jail attachment boundary through the narrow privilege path"
grep -Fx 'bastille pkg -y cache install nginx' "$command_log" >/dev/null || fail "guided install should use Bastille pkg auto-confirmation"
grep -Fx 'bastille sysrc cache nginx_enable=YES' "$command_log" >/dev/null || fail "guided install should enable nginx inside the jail"
grep -Fx 'bastille service cache nginx start' "$command_log" >/dev/null || fail "guided install should start nginx inside the jail"

: >"$command_log"
run_backend service-action cache 10.0.0.9 nginx restart cache >"$test_root/service-restart.json"
grep -Fx 'bastille service cache nginx restart' "$command_log" >/dev/null || fail "guided service lifecycle should delegate through Bastille"
run_backend service-action cache 10.0.0.9 nginx disable cache >"$test_root/service-disable.json"
grep -Fx 'bastille sysrc cache nginx_enable=NO' "$command_log" >/dev/null || fail "guided service boot changes should delegate through Bastille sysrc"
if run_backend service-action cache 10.0.0.9 sshd start cache >"$test_root/unsupported-service.json"; then
    fail "guided service actions should reject services outside the curated allowlist"
fi
if run_backend service-action cache 10.0.0.9 nginx start wrong >"$test_root/invalid-service-confirmation.json"; then
    fail "guided service actions should require exact jail confirmation"
fi
: >"$command_log"
if run_backend service-action build 10.0.0.10 nginx start build >"$test_root/stopped-service-jail.json"; then
    fail "guided service actions should require a running Bastille jail"
fi
[ ! -s "$command_log" ] || fail "stopped jail validation should block service mutations"
pass "guided nginx actions are confirmed, allowlisted, and require a running jail"

: >"$command_log"
bastille_action_output="$test_root/bastille-action.json"
run_backend restart cache bastille >"$bastille_action_output"
assert_json "$bastille_action_output" \
    '.ok == true and .message == "restart cache." and .details == "Bastille action completed."' \
    "Bastille lifecycle action should return command output"
grep -Fx 'mdo bastille restart cache' "$command_log" >/dev/null || fail "Bastille lifecycle action should use mdo"
grep -Fx 'bastille restart cache' "$command_log" >/dev/null || fail "Bastille lifecycle action should call Bastille"
pass "Bastille lifecycle action uses the guarded command path"

invalid_output="$test_root/invalid.json"
if run_backend stop 'bad name' native >"$invalid_output"; then
    fail "invalid jail names should be rejected"
fi
assert_json "$invalid_output" \
    '.ok == false and .message == "Invalid jail name."' \
    "invalid jail names should return structured errors"

if run_backend stop api unsupported >"$invalid_output"; then
    fail "unknown jail backends should be rejected"
fi
assert_json "$invalid_output" \
    '.ok == false and .message == "Unknown jail backend."' \
    "unknown jail backends should return structured errors"
pass "invalid names and backends are rejected"

missing_console_output="$test_root/missing-console.json"
if run_backend console api native >"$missing_console_output"; then
    fail "native console should require jexec(8)"
fi
assert_json "$missing_console_output" \
    '.ok == false and .message == "The jexec command is unavailable."' \
    "missing jexec should return a structured error"
pass "missing console dependencies fail safely"

refreshed_snapshot="$test_root/refreshed-snapshot.json"
run_backend snapshot >"$refreshed_snapshot"
assert_json "$refreshed_snapshot" \
    '.message == "restart cache." and .last_result.tone == "success" and .last_result.message == "restart cache." and (.last_result.timestamp | length) > 0' \
    "successful actions should persist the last result"
pass "successful actions persist status for the next snapshot"

: >"$command_log"
blackship_snapshot="$test_root/blackship-snapshot.json"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.schema_version == 2 and .blackship.available == true and .blackship.compatible == true and .blackship.version == "0.6.2" and .blackship.minimum_version == "0.6.2" and .blackship.install_version == "0.6.5" and .blackship.output_schema_version == 1' \
    "schema-v2 snapshot should recognize compatible Blackship output schema 1"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_VERSION=0.6.5 run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.compatible == true and .blackship.version == "0.6.5"' \
    "the pinned release should remain compatible with the existing schema"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_VERSION=0.4.2 run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.available == true and .blackship.compatible == false and .blackship.version == "0.4.2"' \
    "Blackship versions older than 0.6.2 should remain visible but incompatible"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_SCHEMA=2 run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.available == true and .blackship.compatible == false and .blackship.output_schema_version == 2' \
    "unknown Blackship output schemas should be rejected"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_CAPABILITIES_PARTIAL=1 run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.available == true and .blackship.compatible == false and .blackship.missing_operations == ["armada.up", "armada.up.dry_run"]' \
    "missing required command capabilities should disable the Blackship integration"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_VERSION=0.7.0 run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.compatible == true and .blackship.version == "0.7.0"' \
    "compatible newer Blackship versions should be accepted without downgrade"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=malformed run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.ok == true and .blackship.available == true and .blackship.compatible == false and .blackship.capabilities == null' \
    "malformed Blackship JSON should not break legacy inventory"
pass "Blackship version and output-schema compatibility are normalized"

: >"$command_log"
blackship_project="$test_root/blackship-project.json"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-project-preview zroot 10.44.0.20/24 >"$blackship_project"
assert_json "$blackship_project" \
    '.ok == true and .mutates == false and .ready == true and .network == {"name":"bsdrunner","subnet":"10.44.0.0/24","gateway":"10.44.0.1","bridge":"blackship0"}' \
    "Blackship project preview should describe the private route-safe network"
if grep -E ' network create |pf-backend blackship-network' "$command_log" >/dev/null; then
    fail "Blackship project preview should not execute mutating commands"
fi

if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_JAILS_TEST_MDO_DENY=1 run_backend blackship-project-setup zroot 10.44.0.20/24 zroot >"$test_root/blackship-denied.json"; then
    fail "Blackship project setup should fail when privilege escalation is denied"
fi
assert_json "$test_root/blackship-denied.json" \
    '.ok == false and .message == "Privilege escalation was denied."' \
    "denied privilege escalation should return a structured error"
[ ! -f "$state_dir/blackship.toml" ] || fail "denied privilege escalation should not install the managed manifest"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-project-setup zroot 10.44.0.20/24 zroot >"$blackship_project"
assert_json "$blackship_project" \
    '.ok == true and .message == "Configured Blackship storage and private networking."' \
    "confirmed Blackship project setup should succeed"
grep -Fx 'pf-backend blackship-network 10.44.0.0/24 wlan0' "$command_log" >/dev/null || fail "Blackship project setup should delegate NAT and anchors to PF"
grep -F 'blackship --config ' "$command_log" | grep -F ' network create bsdrunner --subnet 10.44.0.0/24 --gateway 10.44.0.1 --bridge blackship0' >/dev/null || fail "Blackship project setup should create the named bridge network"
grep -F 'dataset = "bsdrunner/blackship"' "$state_dir/blackship.toml" >/dev/null || fail "Blackship project should pin its managed dataset"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.inventory.data.jails[0].autostart == true and .blackship.inventory.data.jails[0].health.status == "healthy"' \
    "ps --host inventory should carry passive health and effective autostart state"
if grep -F ' health' "$command_log" >/dev/null; then
    fail "ordinary inventory refresh must not launch Blackship health checks"
fi
grep -F 'blackship --config ' "$command_log" | grep -F ' --format json ps --host' >/dev/null || fail "Blackship inventory should obtain passive health and autostart summaries from ps --host"
grep -F -- '--non-interactive autostart' "$state_dir/bsdrunner_blackship" >/dev/null || fail "the managed boot service should use Blackship native autostart reconciliation"
pass "Blackship project setup validates, installs, and deduplicates the managed project"

: >"$command_log"
blackship_preview="$test_root/blackship-preset-preview.json"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-preset-preview nginx web 15.0-RELEASE 10.44.0.20/24 no internet-only >"$blackship_preview"
assert_json "$blackship_preview" \
    '.ok == true and .backend == "blackship" and .ready == true and .preset == "nginx" and .packages == ["nginx-lite"] and .ports == ["80/tcp"] and .private_by_default == true and .inputs.autostart == "no" and .requirements.rctl == false' \
    "nginx starter preview should be private and autostart-off by default"
grep -F ' armada --file ' "$command_log" | grep -F ' --format json ' | grep -F ' up web --dry-run' >/dev/null || fail "starter previews should ask Blackship for a structured dry-run plan"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-preset-preview ollama ai 15.0-RELEASE 10.44.0.22/24 no internet-only >"$test_root/blackship-ollama.json"
assert_json "$test_root/blackship-ollama.json" \
    '.ok == true and .ready == true and .preset == "ollama" and .packages == ["ollama"] and .ports == ["11434/tcp"] and .requirements == {"rctl":true,"rctl_enabled":true}' \
    "Ollama starter should be available on qualifying amd64 hosts"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RCTL_ENABLED=0 run_backend blackship-preset-preview postgres no-rctl-db 15.0-RELEASE 10.44.0.24/24 no internet-only >"$test_root/blackship-postgres-no-rctl.json"
assert_json "$test_root/blackship-postgres-no-rctl.json" \
    '.ok == true and .ready == true and .preset == "postgres" and .requirements == {"rctl":false,"rctl_enabled":false}' \
    "PostgreSQL should remain available when optional RCTL is disabled"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RCTL_ENABLED=0 run_backend blackship-preset-preview ollama no-rctl-ai 15.0-RELEASE 10.44.0.25/24 no internet-only >"$test_root/blackship-ollama-no-rctl.json"
assert_json "$test_root/blackship-ollama-no-rctl.json" \
    '.ok == true and .ready == false and .requirements == {"rctl":true,"rctl_enabled":false} and any(.notes[]; contains("requires RCTL"))' \
    "Ollama should be blocked before creation when its required RCTL cap cannot be enforced"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_JAILS_TEST_PHYSMEM=4294967296 run_backend blackship-preset-preview ollama small-ai 15.0-RELEASE 10.44.0.23/24 no internet-only >"$test_root/blackship-ollama-small.json"
assert_json "$test_root/blackship-ollama-small.json" \
    '.ok == true and .ready == false and any(.notes[]; contains("8 GiB"))' \
    "Ollama starter should reject hosts below its RAM floor"

manifest_before="$(cksum "$state_dir/blackship.toml")"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_REJECT=1 run_backend blackship-preset-create blank rejected 15.0-RELEASE 10.44.0.21/24 no rejected internet-only >"$test_root/blackship-rejected.json"; then
    fail "a Blackship-rejected candidate manifest should not be installed"
fi
assert_json "$test_root/blackship-rejected.json" \
    '.ok == false and .message == "The Blackship starter is not ready." and (.details | contains("Manifest validation failed:"))' \
    "manifest validation failures should be structured"
[ "$(cksum "$state_dir/blackship.toml")" = "$manifest_before" ] || fail "a rejected candidate should leave the canonical manifest unchanged"

blackship_create="$test_root/blackship-create.json"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-preset-create nginx web 15.0-RELEASE 10.44.0.20/24 no web internet-only >"$blackship_create"
assert_json "$blackship_create" \
    '.ok == true and .message == "Created web with Blackship."' \
    "nginx starter should install a validated context and invoke Blackship"
grep -F 'blackship template validate ' "$command_log" >/dev/null || fail "generated Jailfiles should be validated by Blackship"
grep -F 'blackship --config ' "$command_log" | grep -F ' --format json --non-interactive ' | grep -F ' armada --file ' | grep -F ' up web' >/dev/null || fail "starter creation should use Blackship Armada JSON"
grep -F 'tags = ["bsdrunner", "nginx"]' "$blackship_fragments/web.toml" >/dev/null || fail "autostart should remain off unless selected"
if grep -F '[jails.resources]' "$blackship_fragments/web.toml" >/dev/null; then fail "nginx should not make optional RCTL a host requirement"; fi
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RUNTIME_DUPLICATE=1 run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.rctl_enabled == true and .blackship.managed[0].name == "web" and .blackship.managed[0].preset == "nginx"' \
    "managed metadata should retain the jail name instead of a nested health-check name"
assert_json "$blackship_snapshot" \
    '([.blackship.inventory.data.jails[].full_name] | index("bsdrunner-web")) != null' \
    "fixture should report the managed Blackship runtime name"
assert_json "$blackship_snapshot" \
    '([.running[].name] | index("bsdrunner-web")) == null' \
    "Blackship runtime jails should not also appear as native external jails"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-manifest-view web >"$test_root/blackship-manifest.json"
assert_json "$test_root/blackship-manifest.json" \
    '.ok == true and .schema_version == 2 and (.path | endswith("/blackship.d/web.toml")) and (.revision | test("^[0-9]+:[0-9]+$")) and (.content | contains("name = \"web\""))' \
    "managed Blackship jails should expose their own manifest with a revision"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-manifest-view unmanaged >"$test_root/blackship-manifest-unmanaged.json"; then
    fail "the manifest viewer should reject unmanaged jail names"
fi
manifest_revision="$(jq -r '.revision' "$test_root/blackship-manifest.json")"
manifest_edit="$(printf '%s\n\n%s\n' "$(jq -r '.content' "$test_root/blackship-manifest.json")" '# Edited through the BSDRunner manifest editor fixture.')"
manifest_request="$(jq -cn --arg content "$manifest_edit" '{content:$content}')"
manifest_before="$(cksum "$blackship_fragments/web.toml")"
printf '%s\n' "$manifest_request" | BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible \
    run_backend blackship-manifest-preview web "$manifest_revision" >"$test_root/blackship-manifest-preview.json"
assert_json "$test_root/blackship-manifest-preview.json" \
    '.ok == true and (.message | contains("Dry run complete")) and (.details | contains("Manifest diff:")) and (.details | contains("Blackship Eva plan:"))' \
    "manifest dry runs should return both the text diff and Eva plan"
[ "$(cksum "$blackship_fragments/web.toml")" = "$manifest_before" ] || fail "manifest dry runs must not save the candidate"
grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive eva web --dry-run' >/dev/null || \
    fail "manifest dry runs should use Blackship Eva against the selected jail"
printf '%s\n' "$manifest_request" | BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible \
    run_backend blackship-manifest-apply web "$manifest_revision" >"$test_root/blackship-manifest-apply.json"
assert_json "$test_root/blackship-manifest-apply.json" \
    '.ok == true and .message == "Applied the Blackship manifest." and (.details | contains("reconciled running jails with Eva"))' \
    "manifest apply should save and reconcile the validated candidate"
grep -F '# Edited through the BSDRunner manifest editor fixture.' "$blackship_fragments/web.toml" >/dev/null || \
    fail "manifest apply should install the edited candidate"
manifest_live_eva="$(grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive eva web' | grep -v -- '--dry-run' || true)"
[ -n "$manifest_live_eva" ] || fail "manifest apply should reconcile the selected running jail"
if printf '%s\n' "$manifest_live_eva" | grep -F -- '--format json' >/dev/null; then
    fail "live manifest reconciliation must not request unsupported JSON output from Blackship Eva"
fi
if printf '%s\n' "$manifest_request" | BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible \
    run_backend blackship-manifest-apply web "$manifest_revision" >"$test_root/blackship-manifest-stale.json"; then
    fail "manifest apply should reject a stale editor revision"
fi
assert_json "$test_root/blackship-manifest-stale.json" \
    '.ok == false and (.message | contains("changed after you opened"))' \
    "stale manifest edits should require a reload"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-manifest-view web >"$test_root/blackship-manifest-current.json"
manifest_revision="$(jq -r '.revision' "$test_root/blackship-manifest-current.json")"
removed_edit="$(jq -r '.content' "$test_root/blackship-manifest-current.json" | awk '/^\[\[jails\]\]/{ exit } { print }')"
removed_request="$(jq -cn --arg content "$removed_edit" '{content:$content}')"
if printf '%s\n' "$removed_request" | BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible \
    run_backend blackship-manifest-preview web "$manifest_revision" >"$test_root/blackship-manifest-removal.json"; then
    fail "the manifest editor should reject removal of a managed jail entry"
fi
assert_json "$test_root/blackship-manifest-removal.json" \
    '.ok == false and (.message | contains("ownership boundary")) and (.details | contains("Delete jail workflow"))' \
    "manifest removal should remain in the dedicated destructive workflow"
rollback_edit="$(printf '%s\n%s\n' "$(jq -r '.content' "$test_root/blackship-manifest-current.json")" '# This change should be rolled back when Eva fails.')"
rollback_request="$(jq -cn --arg content "$rollback_edit" '{content:$content}')"
manifest_before="$(cksum "$blackship_fragments/web.toml")"
if printf '%s\n' "$rollback_request" | BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_EVA_FAIL=1 \
    run_backend blackship-manifest-apply web "$manifest_revision" >"$test_root/blackship-manifest-rollback.json"; then
    fail "manifest apply should fail when Blackship cannot reconcile it"
fi
assert_json "$test_root/blackship-manifest-rollback.json" \
    '.ok == false and (.message | contains("could not apply")) and (.details | contains("previous manifest was restored"))' \
    "failed manifest reconciliation should explain its rollback"
[ "$(cksum "$blackship_fragments/web.toml")" = "$manifest_before" ] || fail "failed manifest reconciliation should restore the previous manifest"
pass "Blackship manifests support revision-safe dry runs, apply, and rollback"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible \
BSDRUNNER_JAILS_TEST_BLACKSHIP_LOCAL_RESOLVER=10.0.0.1 \
run_backend policy-set web 10.44.0.20 internet-only web >"$test_root/blackship-upstream-dns-policy.json"
assert_json "$test_root/blackship-upstream-dns-policy.json" \
    '.ok == true and .message == "Applied outbound policy to web."' \
    "managed Blackship policy changes should accept the active upstream resolver"
grep -F 'nameservers = ["192.0.2.53"]' "$blackship_fragments/web.toml" >/dev/null || \
    fail "the active interface resolver should take precedence over unrelated local DNS listeners"
grep -F 'pf-backend jail-policy web 10.44.0.20 internet-only 192.0.2.53' "$command_log" >/dev/null || \
    fail "the outbound policy should allow the preferred active interface resolver"
pass "Blackship DNS prefers the active interface over unrelated local listeners"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible \
BSDRUNNER_JAILS_TEST_BLACKSHIP_RESOLVER=10.44.0.1 \
run_backend policy-set web 10.44.0.20 internet-only web >"$test_root/blackship-policy.json"
assert_json "$test_root/blackship-policy.json" \
    '.ok == true and .message == "Applied outbound policy to web."' \
    "managed Blackship policy changes should ignore nested health-check names"
grep -F 'pf-backend jail-policy web 10.44.0.20 internet-only 10.44.0.1' "$command_log" >/dev/null || \
    fail "verified Blackship policy changes should use the jail-facing resolver"
grep -F 'nameservers = ["10.44.0.1"]' "$blackship_fragments/web.toml" >/dev/null || \
    fail "Blackship policy changes should reconcile the manifest resolver"
grep -F "exec web -- /bin/sh -c printf 'nameserver %s\\n' '10.44.0.1' > /etc/resolv.conf" "$command_log" >/dev/null || \
    fail "Blackship policy changes should reconcile the live jail resolver"
pass "Blackship policy verification and DNS reconciliation use the service name"

mkdir -p "$test_root/source-root/sys-admin" "$state_dir/blackship-data/jails/bsdrunner-web"
printf '%s\n' 'module SysAdmin; end' >"$test_root/source-root/sys-admin/admin.rb"
: >"$test_root/mounts.state"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-source-attach web /tmp /workspace/tmp web >"$test_root/blackship-source-rejected.json"; then
    fail "source attachment should reject folders outside the allowed home root"
fi
assert_json "$test_root/blackship-source-rejected.json" \
    '.ok == false and .message == "That source folder is not allowed."' \
    "source attachment should explain the allowed host scope"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-source-attach web "$test_root/source-root/sys-admin" /workspace/../escape web >"$test_root/blackship-source-rejected.json"; then
    fail "source attachment should reject jail path traversal"
fi
assert_json "$test_root/blackship-source-rejected.json" \
    '.ok == false and .message == "Invalid jail folder."' \
    "source attachment should restrict targets to one workspace folder"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_JAILS_TEST_MDO_DENY=1 \
    run_backend blackship-source-attach web "$test_root/source-root/sys-admin" /workspace/sys-admin web >"$test_root/blackship-source-denied.json"; then
    fail "source attachment should fail safely when privilege escalation is denied"
fi
assert_json "$test_root/blackship-source-denied.json" \
    '.ok == false and .message == "Unable to prepare the jail folder." and (.details | contains("nothing was mounted"))' \
    "denied privilege escalation should leave source folders unattached"
if ! BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-source-attach web "$test_root/source-root/sys-admin" /workspace/sys-admin web >"$test_root/blackship-source-attached.json"; then
    cat "$test_root/blackship-source-attached.json" >&2
    fail "a valid source attachment should succeed"
fi
assert_json "$test_root/blackship-source-attached.json" \
    '.ok == true and .message == "Attached source folder to web." and (.details | contains("read-only, noexec, nosuid")) and (.details | contains("Temporary"))' \
    "source attachment should return a beginner-readable protection summary"
grep -F "mount_nullfs -o ro -o nosuid -o noexec $test_root/source-root/sys-admin $state_dir/blackship-data/jails/bsdrunner-web/workspace/sys-admin" "$command_log" >/dev/null || \
    fail "source attachment should use an explicitly read-only, nosuid, noexec nullfs mount"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend snapshot >"$test_root/blackship-source-snapshot.json"
assert_json "$test_root/blackship-source-snapshot.json" \
    '(.source_attachments | length) == 1 and .source_attachments[0].name == "web" and (.source_attachments[0].source | endswith("/source-root/sys-admin")) and .source_attachments[0].target == "/workspace/sys-admin" and .source_attachments[0].read_only == true and .source_attachments[0].noexec == true and .source_attachments[0].nosuid == true and .source_attachments[0].temporary == true' \
    "source attachment snapshot should expose only active temporary mounts"
if ! BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-source-detach web /workspace/sys-admin web >"$test_root/blackship-source-detached.json"; then
    cat "$test_root/blackship-source-detached.json" >&2
    fail "a valid source detachment should succeed"
fi
assert_json "$test_root/blackship-source-detached.json" \
    '.ok == true and .message == "Detached /workspace/sys-admin from web." and (.details | contains("not changed or deleted"))' \
    "source detachment should preserve the host folder"
grep -F "umount $state_dir/blackship-data/jails/bsdrunner-web/workspace/sys-admin" "$command_log" >/dev/null || \
    fail "source detachment should unmount only the reviewed jail target"
[ ! -s "$test_root/mounts.state" ] || fail "source detachment should remove the active fixture mount"
if ! BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-source-attach web "$test_root/source-root/sys-admin" /workspace/sys-admin web >"$test_root/blackship-source-reattached.json"; then
    cat "$test_root/blackship-source-reattached.json" >&2
    fail "source attachment should be reusable after detachment"
fi
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend stop web blackship >"$test_root/blackship-source-stop.json"
assert_json "$test_root/blackship-source-stop.json" \
    '.ok == true and .message == "stop web." and (.details | contains("Temporary source folders were detached"))' \
    "stopping a jail should explain that temporary source folders were detached"
[ ! -s "$test_root/mounts.state" ] || fail "stopping a jail should detach its temporary source folders"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend snapshot >"$test_root/blackship-source-stopped-snapshot.json"
assert_json "$test_root/blackship-source-stopped-snapshot.json" \
    '(.source_attachments | length) == 0' \
    "stopped jails should not retain stale source attachments"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RUNNING=false \
run_backend blackship-source-attach web "$test_root/source-root/sys-admin" /workspace/sys-admin web >"$test_root/blackship-source-stopped.json" && \
    fail "source attachment should require a running jail"
assert_json "$test_root/blackship-source-stopped.json" \
    '.ok == false and (.message | startswith("Start web"))' \
    "stopped jails should explain why temporary attachment is unavailable"
pass "Blackship source folders are scoped, read-only, temporary, and detachable"

: >"$command_log"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-resource-limits web recommended 0 0 0 web >"$test_root/blackship-resources-recommended.json"
assert_json "$test_root/blackship-resources-recommended.json" \
    '.ok == true and .message == "Updated resource limits for web." and (.details | contains("Memory: 512 MiB")) and (.details | contains("CPU: 1 core(s)"))' \
    "recommended resource limits should return a plain-language summary"
grep -A4 '^\[jails.resources\]$' "$blackship_fragments/web.toml" | grep -F 'memory = "512m"' >/dev/null || fail "recommended nginx limits should cap memory"
grep -A4 '^\[jails.resources\]$' "$blackship_fragments/web.toml" | grep -F 'cpu = "100"' >/dev/null || fail "recommended nginx limits should express one core as pcpu 100"
grep -A4 '^\[jails.resources\]$' "$blackship_fragments/web.toml" | grep -F 'maxproc = 128' >/dev/null || fail "recommended nginx limits should cap processes"
resource_live_eva="$(grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive eva web' | grep -v -- '--dry-run' || true)"
[ -n "$resource_live_eva" ] || fail "running jails should receive resource changes through Blackship Eva"
if printf '%s\n' "$resource_live_eva" | grep -F -- '--format json' >/dev/null; then
    fail "live resource reconciliation must not request unsupported JSON output from Blackship Eva"
fi
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.managed[0].limits == {"enabled":true,"memory":"512m","cpu":"100","maxproc":"128","advanced":false}' \
    "managed inventory should expose configured resource ceilings"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-resource-limits web custom 1536 2 300 web >"$test_root/blackship-resources-custom.json"
assert_json "$test_root/blackship-resources-custom.json" \
    '.ok == true and (.details | contains("Memory: 1536 MiB")) and (.details | contains("CPU: 2 core(s) (200%)")) and (.details | contains("Processes: 300"))' \
    "custom resource limits should preserve the reviewed values"
grep -A4 '^\[jails.resources\]$' "$blackship_fragments/web.toml" | grep -F 'memory = "1536m"' >/dev/null || fail "custom memory limits should be written to the manifest"
resources_before="$(cksum "$blackship_fragments/web.toml")"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_EVA_FAIL=1 run_backend blackship-resource-limits web recommended 0 0 0 web >"$test_root/blackship-resources-eva-failed.json"; then
    fail "a failed live resource update should not report success"
fi
assert_json "$test_root/blackship-resources-eva-failed.json" \
    '.ok == false and .message == "Blackship could not apply the resource limits." and (.details | contains("rolled back"))' \
    "failed Eva updates should report the manifest rollback"
[ "$(cksum "$blackship_fragments/web.toml")" = "$resources_before" ] || fail "failed live resource updates should restore the previous manifest"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-resource-limits web custom 64 99 2 web >"$test_root/blackship-resources-invalid.json"; then
    fail "unsafe custom resource limits should be rejected"
fi
[ "$(cksum "$blackship_fragments/web.toml")" = "$resources_before" ] || fail "rejected resource limits should leave the manifest unchanged"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RCTL_ENABLED=0 run_backend blackship-resource-limits web recommended 0 0 0 web >"$test_root/blackship-resources-no-rctl.json"; then
    fail "enforceable limits should require RCTL"
fi
assert_json "$test_root/blackship-resources-no-rctl.json" \
    '.ok == false and .message == "RCTL is not enabled."' \
    "missing RCTL should produce actionable resource-limit guidance"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-resource-limits web none 0 0 0 web >"$test_root/blackship-resources-none.json"
assert_json "$test_root/blackship-resources-none.json" \
    '.ok == true and (.details | contains("No RCTL ceilings"))' \
    "optional limits should be removable from non-Ollama jails"
if grep -A18 'name = "web"' "$blackship_fragments/web.toml" | grep -F '[jails.resources]' >/dev/null; then
    fail "the no-limits profile should remove the managed resource block"
fi
awk '
    /^\[\[jails\]\]/ { target = 0 }
    target && /^\[jails.healthcheck\]$/ {
        print "[jails.resources]"
        print "memory = \"512m\""
        print "cpu = \"100\""
        print "maxproc = 128"
        print "openfiles = 2048"
        print ""
    }
    /^[[:space:]]*name[[:space:]]*=[[:space:]]*"web"[[:space:]]*$/ { target = 1 }
    { print }
' "$blackship_fragments/web.toml" >"$state_dir/blackship-advanced.toml"
mv "$state_dir/blackship-advanced.toml" "$blackship_fragments/web.toml"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend snapshot >"$blackship_snapshot"
assert_json "$blackship_snapshot" \
    '.blackship.managed[0].limits.advanced == true and .blackship.managed[0].limits.memory == "512m"' \
    "managed inventory should identify resource settings outside the simplified editor"
advanced_before="$(cksum "$blackship_fragments/web.toml")"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-resource-limits web recommended 0 0 0 web >"$test_root/blackship-resources-advanced.json"; then
    fail "the simplified resource editor should not overwrite advanced settings"
fi
assert_json "$test_root/blackship-resources-advanced.json" \
    '.ok == false and .message == "This jail has advanced resource settings."' \
    "advanced settings should produce a safe read-only response"
[ "$(cksum "$blackship_fragments/web.toml")" = "$advanced_before" ] || fail "advanced resource settings should remain unchanged"
pass "Blackship resource limits are validated, visible, live-applied, and removable"

if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_ARMADA_FAIL=1 run_backend blackship-preset-create postgres retrydb 15.0-RELEASE 10.44.0.24/24 no retrydb internet-only >"$test_root/blackship-retry-failed.json"; then
    fail "the simulated Armada failure should retain an incomplete PostgreSQL jail"
fi
assert_json "$test_root/blackship-retry-failed.json" \
    '.ok == false and .message == "Setup incomplete for retrydb."' \
    "partial starter failures should remain explicit"
awk '
    /^\[\[jails\]\]/ { target = 0 }
    target && /^\[jails.healthcheck\]$/ {
        print "[jails.resources]"
        print "memory = \"2g\""
        print "cpu = \"200\""
        print "maxproc = 256"
        print ""
    }
    /^[[:space:]]*name[[:space:]]*=[[:space:]]*"retrydb"[[:space:]]*$/ { target = 1 }
    { print }
' "$blackship_fragments/retrydb.toml" >"$state_dir/blackship-retry.toml"
mv "$state_dir/blackship-retry.toml" "$blackship_fragments/retrydb.toml"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-preset-create postgres retrydb 15.0-RELEASE 10.44.0.24/24 no retrydb internet-only >"$test_root/blackship-retry.json"
assert_json "$test_root/blackship-retry.json" \
    '.ok == true and .message == "Completed setup for retrydb." and (.details | contains("Password (shown once):"))' \
    "retry should resume an incomplete managed starter"
grep -F 'blackship --config ' "$command_log" | grep -F ' armada --file ' | grep -F ' up retrydb --build' >/dev/null || \
    fail "retry should force the shared ZFS-aware Armada build path"
if grep -A18 'name = "retrydb"' "$blackship_fragments/retrydb.toml" | grep -F '[jails.resources]' >/dev/null; then
    fail "retry should remove the obsolete optional RCTL block"
fi

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-autostart web yes web >"$test_root/blackship-autostart.json"
assert_json "$test_root/blackship-autostart.json" \
    '.ok == true and .message == "Updated starts-at-boot for web."' \
    "autostart should be a confirmed manifest update"
grep -F 'tags = ["bsdrunner", "nginx", "autostart"]' "$blackship_fragments/web.toml" >/dev/null || fail "autostart should add the managed tag"
grep -Fx 'mdo sysrc bsdrunner_blackship_enable=YES' "$command_log" >/dev/null || fail "the rc service should enable when a jail opts in"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-autostart web no web >"$test_root/blackship-autostart-off.json"
if grep -F '"autostart"' "$blackship_fragments/web.toml" >/dev/null; then fail "disabling autostart should remove its tag"; fi
grep -Fx 'mdo sysrc bsdrunner_blackship_enable=NO' "$command_log" >/dev/null || fail "the rc service should disable when no jail opts in"
grep -F -- '--non-interactive setup' "$state_dir/bsdrunner_blackship" >/dev/null || fail "the managed boot service should restore Blackship networking before autostart"

BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-preset-create postgres database 15.0-RELEASE 10.44.0.21/24 no database internet-only >"$test_root/blackship-postgres.json"
assert_json "$test_root/blackship-postgres.json" \
    '.ok == true and (.details | contains("Database: appdb")) and (.details | contains("Password (shown once):"))' \
    "PostgreSQL starter should return one-time app credentials"
grep -F '[jails.params]' "$blackship_fragments/database.toml" >/dev/null || fail "PostgreSQL should receive private System V IPC parameters"
grep -F 'sysvmsg = "new"' "$blackship_fragments/database.toml" >/dev/null || fail "PostgreSQL should receive a private System V message namespace"
grep -F 'sysvsem = "new"' "$blackship_fragments/database.toml" >/dev/null || fail "PostgreSQL should receive a private System V semaphore namespace"
grep -F 'sysvshm = "new"' "$blackship_fragments/database.toml" >/dev/null || fail "PostgreSQL should receive a private System V shared-memory namespace"
generated_password="$(jq -r '.details | split("Password (shown once): ")[1] | split("\\n")[0]' "$test_root/blackship-postgres.json")"
[ -n "$generated_password" ] && [ "$generated_password" != null ] || fail "PostgreSQL starter should generate a password"
if grep -R -F "$generated_password" "$state_dir" >/dev/null 2>&1; then fail "generated database passwords must not persist in BSDRunner state"; fi
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-postgres-reset database database >"$test_root/blackship-postgres-reset.json"
assert_json "$test_root/blackship-postgres-reset.json" \
    '.ok == true and .message == "Reset the app database password." and (.details | contains("Database: appdb")) and (.details | contains("Password (shown once):"))' \
    "PostgreSQL recovery should ensure missing app credentials before resetting them"
grep -F 'mdo sudo -n blackship --config ' "$command_log" | grep -F ' --non-interactive exec database -- /usr/bin/su -l postgres -c /usr/local/bin/psql postgres' >/dev/null || \
    fail "PostgreSQL credential setup should use the jail-safe privilege path"

: >"$command_log"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend start web blackship >"$test_root/blackship-start.json"
assert_json "$test_root/blackship-start.json" \
    '.ok == true and .message == "start web."' \
    "managed Blackship starts should return structured success"
grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive setup' >/dev/null || fail "Blackship starts should restore host networking first"
grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive up web' >/dev/null || fail "Blackship starts should use the guarded non-interactive path"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend restart web blackship >"$test_root/blackship-lifecycle.json"
assert_json "$test_root/blackship-lifecycle.json" \
    '.ok == true and .message == "restart web."' \
    "managed Blackship lifecycle should return structured success"
grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive restart web' >/dev/null || fail "Blackship lifecycle should use the guarded non-interactive path"
pass "Blackship starters and lifecycle use validated guarded operations"

delete_before="$(cksum "$blackship_fragments/web.toml")"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RUNNING=false run_backend blackship-delete web wrong-name >"$test_root/blackship-delete-unconfirmed.json"; then
    fail "Blackship jail deletion should require the exact jail name"
fi
assert_json "$test_root/blackship-delete-unconfirmed.json" \
    '.ok == false and .message == "Jail deletion confirmation did not match." and (.details | contains("Nothing was deleted"))' \
    "mismatched deletion confirmation should fail before mutation"
[ "$(cksum "$blackship_fragments/web.toml")" = "$delete_before" ] || fail "an unconfirmed deletion should not change the manifest"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-delete web web >"$test_root/blackship-delete-running.json"; then
    fail "a running Blackship jail should require a clean stop before deletion"
fi
assert_json "$test_root/blackship-delete-running.json" \
    '.ok == false and .message == "Stop web before deleting it."' \
    "running jail deletion should explain the stop-first safety rule"
[ "$(cksum "$blackship_fragments/web.toml")" = "$delete_before" ] || fail "a refused running-jail deletion should not change the manifest"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RUNNING=false BSDRUNNER_BLACKSHIP_FIXTURE_RM_FAIL=1 run_backend blackship-delete web web >"$test_root/blackship-delete-rm-failed.json"; then
    fail "a Blackship removal failure should keep BSDRunner configuration intact"
fi
assert_json "$test_root/blackship-delete-rm-failed.json" \
    '.ok == false and .message == "Unable to delete web." and (.details | contains("left the jail definition"))' \
    "Blackship removal failures should be explicit"
[ "$(cksum "$blackship_fragments/web.toml")" = "$delete_before" ] || fail "a failed Blackship removal should retain the manifest entry"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible BSDRUNNER_BLACKSHIP_FIXTURE_RUNNING=false run_backend blackship-delete web web >"$test_root/blackship-delete.json"
assert_json "$test_root/blackship-delete.json" \
    '.ok == true and .message == "Permanently deleted web." and (.details | contains("filesystem and associated ZFS storage"))' \
    "stopped managed jail deletion should return a plain-language summary"
[ ! -e "$blackship_fragments/web.toml" ] || fail "successful deletion should remove the jail manifest fragment"
grep -Fq 'name = "retrydb"' "$blackship_fragments/retrydb.toml" || fail "successful deletion should preserve other managed jail entries"
grep -Fq 'name = "database"' "$blackship_fragments/database.toml" || fail "successful deletion should preserve later managed jail entries"
[ ! -e "$state_dir/blackship-contexts/web" ] || fail "successful deletion should remove the generated build context"
grep -F 'mdo blackship --config ' "$command_log" | grep -F ' --non-interactive rm web --volumes' >/dev/null || fail "deletion should ask Blackship to destroy the jail and associated ZFS storage"
grep -Fx 'pf-backend jail-cleanup web 10.44.0.20' "$command_log" >/dev/null || fail "deletion should remove BSDRunner firewall records"
pass "Blackship jail deletion is stop-first, confirmed, and cleans every BSDRunner-owned layer"

legacy_manifest="$state_dir/blackship-legacy.toml"
cat "$state_dir/blackship.toml" \
    "$blackship_fragments/retrydb.toml" \
    "$blackship_fragments/database.toml" >"$legacy_manifest"
mv "$legacy_manifest" "$state_dir/blackship.toml"
rm -rf "$blackship_fragments"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-manifest-split split >"$test_root/blackship-split.json"
assert_json "$test_root/blackship-split.json" \
    '.ok == true and .message == "Split the Blackship manifest by jail." and (.details | contains("Fragments: 2"))' \
    "legacy managed manifests should split into one fragment per jail"
if grep -q '^\[\[jails\]\]' "$state_dir/blackship.toml"; then
    fail "the shared Blackship project manifest should not retain jail entries after migration"
fi
grep -Fq 'name = "retrydb"' "$blackship_fragments/retrydb.toml" || fail "manifest migration should preserve retrydb"
grep -Fq 'name = "database"' "$blackship_fragments/database.toml" || fail "manifest migration should preserve database"
BSDRUNNER_BLACKSHIP_FIXTURE_MODE=compatible run_backend blackship-manifest-view database >"$test_root/blackship-split-view.json"
assert_json "$test_root/blackship-split-view.json" \
    '.ok == true and (.path | endswith("/blackship.d/database.toml")) and (.content | contains("name = \"database\""))' \
    "the manifest editor should open the selected fragment after migration"
pass "Blackship monolith migration preserves and exposes per-jail manifests"

bad_archive="$test_root/not-blackship.tar.gz"
printf '%s\n' 'not a release archive' >"$bad_archive"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=missing BSDRUNNER_UNAME_MACHINE=arm64 BSDRUNNER_BLACKSHIP_INSTALL_ARCHIVE="$bad_archive" run_backend blackship-install 0.6.5 >"$test_root/blackship-arch.json"; then
    fail "Blackship installer should reject the wrong architecture"
fi
assert_json "$test_root/blackship-arch.json" \
    '.ok == false and .message == "This Blackship build requires FreeBSD amd64."' \
    "wrong-architecture failures should happen before download or installation"
if BSDRUNNER_BLACKSHIP_FIXTURE_MODE=missing BSDRUNNER_BLACKSHIP_INSTALL_ARCHIVE="$bad_archive" run_backend blackship-install 0.6.5 >"$test_root/blackship-checksum.json"; then
    fail "Blackship installer should reject a checksum mismatch"
fi
assert_json "$test_root/blackship-checksum.json" \
    '.ok == false and .message == "Blackship checksum verification failed."' \
    "installer checksum failures should be explicit and non-mutating"
pass "Blackship installer rejects unverified artifacts"

printf 'All Jails backend tests passed.\n'
