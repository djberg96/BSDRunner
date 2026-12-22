#!/bin/sh

set -eu

test_mode="${BSDRUNNER_JAILS_TEST_MODE:-0}"
if [ "$test_mode" = "1" ]; then
    PATH="${BSDRUNNER_JAILS_TEST_PATH:-/usr/bin:/bin}"
    etc_dir="${BSDRUNNER_JAILS_TEST_ETC_DIR:-/etc}"
    state_dir="${BSDRUNNER_JAILS_TEST_STATE_DIR:-${TMPDIR:-/tmp}/bsdrunner-jails-test-state}"
    bastille_config_file="${BSDRUNNER_JAILS_TEST_BASTILLE_CONFIG:-$etc_dir/bastille/bastille.conf}"
    bastille_test_prefix="${BSDRUNNER_JAILS_TEST_BASTILLE_PREFIX:-$etc_dir/bastille-root}"
    pf_backend="${BSDRUNNER_JAILS_TEST_PF_BACKEND:-${HOME}/.config/bsdrunner/scripts/bsdrunner-pf-backend.sh}"
    host_resolv_conf="${BSDRUNNER_JAILS_TEST_HOST_RESOLV_CONF:-$etc_dir/resolv.conf}"
    resolvconf_interfaces_dir="${BSDRUNNER_JAILS_TEST_RESOLVCONF_INTERFACES_DIR:-$etc_dir/resolvconf/interfaces}"
    jail_policy_file="${BSDRUNNER_JAILS_TEST_POLICY_FILE:-$etc_dir/jail-policies.conf}"
    jail_forward_file="${BSDRUNNER_JAILS_TEST_FORWARD_FILE:-$etc_dir/jail-port-forwards.conf}"
    blackship_manifest="${BSDRUNNER_JAILS_TEST_BLACKSHIP_MANIFEST:-$state_dir/blackship.toml}"
    blackship_manifest_dir="${BSDRUNNER_JAILS_TEST_BLACKSHIP_MANIFEST_DIR:-${blackship_manifest%/*}/blackship.d}"
    blackship_data_dir="${BSDRUNNER_JAILS_TEST_BLACKSHIP_DATA_DIR:-$state_dir/blackship-data}"
    blackship_context_dir="${BSDRUNNER_JAILS_TEST_BLACKSHIP_CONTEXT_DIR:-$state_dir/blackship-contexts}"
    source_attachment_root="${BSDRUNNER_JAILS_TEST_SOURCE_ROOT:-$HOME}"
else
    PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"
    etc_dir="/etc"
    state_dir="${HOME}/.config/bsdrunner/jails"
    bastille_config_file="/usr/local/etc/bastille/bastille.conf"
    bastille_test_prefix=""
    pf_backend="${HOME}/.config/bsdrunner/scripts/bsdrunner-pf-backend.sh"
    host_resolv_conf="/etc/resolv.conf"
    resolvconf_interfaces_dir="/var/run/resolvconf/interfaces"
    jail_policy_file="${HOME}/.config/bsdrunner/pf/jail-policies.conf"
    jail_forward_file="${HOME}/.config/bsdrunner/pf/jail-port-forwards.conf"
    blackship_manifest="${BSDRUNNER_BLACKSHIP_MANIFEST:-/usr/local/etc/bsdrunner/blackship.toml}"
    blackship_manifest_dir="${BSDRUNNER_BLACKSHIP_MANIFEST_DIR:-${blackship_manifest%/*}/blackship.d}"
    blackship_data_dir="${BSDRUNNER_BLACKSHIP_DATA_DIR:-/var/db/bsdrunner/blackship}"
    blackship_context_dir="${BSDRUNNER_BLACKSHIP_CONTEXT_DIR:-/var/db/bsdrunner/blackship/contexts}"
    source_attachment_root="$HOME"
fi
source_attachment_file="$state_dir/source-attachments.conf"
export PATH
jq_command="${BSDRUNNER_JQ_BIN:-jq}"

blackship_min_version="0.6.2"
blackship_release_version="0.6.5"
blackship_release_sha256="b3689c0ffae28a248a76ea7f8d679cbed5d1b879241b6ed9171feb5dedbd0d49"
blackship_release_url="https://github.com/seuros/blackship/releases/download/blackship-v0.6.5/blackship-freebsd-amd64.tar.gz"
blackship_required_operations="ps.host armada.up armada.up.dry_run"
blackship_network_name="bsdrunner"
blackship_bridge="blackship0"
blackship_project="bsdrunner"
case "$0" in
    */*) backend_path_dir=${0%/*} ;;
    *) backend_path_dir=. ;;
esac
backend_dir="$(CDPATH= cd -- "$backend_path_dir" && pwd)"
blackship_preset_source="${BSDRUNNER_BLACKSHIP_PRESET_SOURCE:-$backend_dir/../jails/presets}"
blackship_rc_source="${BSDRUNNER_BLACKSHIP_RC_SOURCE:-$backend_dir/../jails/bsdrunner_blackship.rc}"
blackship_rc_target="${BSDRUNNER_BLACKSHIP_RC_TARGET:-/usr/local/etc/rc.d/bsdrunner_blackship}"

action="${1:-snapshot}"
state_file="$state_dir/last-result.conf"
fixture_file="${BSDRUNNER_JAILS_FIXTURE:-}"

json_escape() {
    awk '
        BEGIN { first = 1 }
        {
            gsub(/\\/, "\\\\")
            gsub(/"/, "\\\"")
            gsub(/\t/, "\\t")
            gsub(/\r/, "")
            if (!first)
                printf "\\n"
            printf "%s", $0
            first = 0
        }
    '
}

version_at_least() {
    current="$1"
    minimum="$2"
    awk -v current="$current" -v minimum="$minimum" '
        function part(version, position, values, count) {
            sub(/[^0-9.].*$/, "", version)
            count = split(version, values, ".")
            return position <= count ? values[position] + 0 : 0
        }
        BEGIN {
            for (i = 1; i <= 3; i++) {
                a = part(current, i)
                b = part(minimum, i)
                if (a > b) exit 0
                if (a < b) exit 1
            }
            exit 0
        }
    '
}

blackship_json_field() {
    field="$1"
    if command -v jq >/dev/null 2>&1; then
        jq -r --arg field "$field" '(.data[$field] // .[$field] // empty) | select(type == "string")' 2>/dev/null | awk 'NF { print; exit }'
    else
        sed -n "s/^[[:space:]]*\"${field}\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | awk 'NF { print; exit }'
    fi
}

blackship_json_number() {
    field="$1"
    if command -v jq >/dev/null 2>&1; then
        jq -r --arg field "$field" '(.data[$field] // .[$field] // empty) | select(type == "number")' 2>/dev/null | awk 'NF { print; exit }'
    else
        sed -n "s/^[[:space:]]*\"${field}\"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p" | awk 'NF { print; exit }'
    fi
}

blackship_capabilities() {
    command -v blackship >/dev/null 2>&1 || return 1
    blackship --format json capabilities 2>/dev/null
}

blackship_operation_supported() {
    capability_json="$1"
    operation="$2"
    if command -v jq >/dev/null 2>&1; then
        printf '%s\n' "$capability_json" | jq -e --arg operation "$operation" \
            'any(.data.cli.machine_output[]?; .operation == $operation)' >/dev/null 2>&1
    else
        printf '%s\n' "$capability_json" | tr -d '[:space:]' | grep -F '"operation":"'"$operation"'"' >/dev/null 2>&1
    fi
}

blackship_missing_operations_json() {
    first=true
    printf '['
    for operation in $blackship_missing_operations; do
        [ "$first" = true ] || printf ','
        first=false
        printf '"%s"' "$operation"
    done
    printf ']'
}

blackship_fragment_paths() {
    [ -d "$blackship_manifest_dir" ] || return 0
    for config_path in "$blackship_manifest_dir"/*.toml; do
        [ -f "$config_path" ] || continue
        printf '%s\n' "$config_path"
    done
}

blackship_fragment_paths_reverse() {
    blackship_fragment_paths | sort -r
}

blackship_run() {
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" "$@"
    blackship "$@"
}

blackship_run_privileged() {
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" "$@"
    run_privileged blackship "$@"
}

blackship_run_jail_privileged() {
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" "$@"
    run_jail_privileged blackship "$@"
}

blackship_run_with_candidate() {
    candidate_target="$1"
    candidate_path="$2"
    shift 2
    for config_path in $(blackship_fragment_paths_reverse); do
        if [ "$config_path" = "$candidate_target" ]; then
            config_path="$candidate_path"
        fi
        set -- --config "$config_path" "$@"
    done
    project_path="$blackship_manifest"
    if [ "$project_path" = "$candidate_target" ]; then
        project_path="$candidate_path"
    fi
    set -- --config "$project_path" "$@"
    blackship "$@"
}

blackship_run_with_candidate_privileged() {
    candidate_target="$1"
    candidate_path="$2"
    shift 2
    for config_path in $(blackship_fragment_paths_reverse); do
        if [ "$config_path" = "$candidate_target" ]; then
            config_path="$candidate_path"
        fi
        set -- --config "$config_path" "$@"
    done
    project_path="$blackship_manifest"
    if [ "$project_path" = "$candidate_target" ]; then
        project_path="$candidate_path"
    fi
    set -- --config "$project_path" "$@"
    run_privileged blackship "$@"
}

blackship_run_with_added_candidate() {
    candidate_path="$1"
    shift
    set -- --config "$candidate_path" "$@"
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" "$@"
    blackship "$@"
}

blackship_armada_run_with_added_candidate() {
    candidate_path="$1"
    shift
    set -- --file "$candidate_path" "$@"
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --file "$config_path" "$@"
    done
    set -- armada --file "$blackship_manifest" "$@"
    set -- --config "$candidate_path" "$@"
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" --format json "$@"
    blackship "$@"
}

blackship_run_manifest_set() {
    project_path="$1"
    fragment_dir="$2"
    shift 2
    if [ -d "$fragment_dir" ]; then
        for config_path in $(
            for candidate_path in "$fragment_dir"/*.toml; do
                [ -f "$candidate_path" ] || continue
                printf '%s\n' "$candidate_path"
            done | sort -r
        ); do
            set -- --config "$config_path" "$@"
        done
    fi
    set -- --config "$project_path" "$@"
    blackship "$@"
}

blackship_armada_run() {
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --file "$config_path" "$@"
    done
    set -- armada --file "$blackship_manifest" "$@"
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" --format json "$@"
    blackship "$@"
}

blackship_armada_run_privileged() {
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --file "$config_path" "$@"
    done
    set -- armada --file "$blackship_manifest" "$@"
    for config_path in $(blackship_fragment_paths_reverse); do
        set -- --config "$config_path" "$@"
    done
    set -- --config "$blackship_manifest" --format json --non-interactive "$@"
    run_privileged blackship "$@"
}

blackship_status_values() {
    blackship_available=false
    blackship_compatible=false
    blackship_version=""
    blackship_schema=""
    blackship_capabilities_output=""
    blackship_missing_operations=""

    command -v blackship >/dev/null 2>&1 || return 0
    blackship_available=true
    blackship_capabilities_output="$(blackship_capabilities 2>/dev/null || true)"
    [ -n "$blackship_capabilities_output" ] || return 0
    blackship_version="$(printf '%s\n' "$blackship_capabilities_output" | blackship_json_field blackship_version)"
    blackship_schema="$(printf '%s\n' "$blackship_capabilities_output" | blackship_json_number output_schema_version)"
    if [ "$blackship_schema" = "1" ] && [ -n "$blackship_version" ] && version_at_least "$blackship_version" "$blackship_min_version"; then
        for operation in $blackship_required_operations; do
            if ! blackship_operation_supported "$blackship_capabilities_output" "$operation"; then
                blackship_missing_operations="${blackship_missing_operations}${blackship_missing_operations:+ }${operation}"
            fi
        done
        [ -z "$blackship_missing_operations" ] && blackship_compatible=true
    fi
    return 0
}

valid_json_or_empty() {
    value="$1"
    [ -n "$value" ] || return 1
    if command -v jq >/dev/null 2>&1; then
        printf '%s\n' "$value" | jq -e . >/dev/null 2>&1
    else
        printf '%s\n' "$value" | awk '
            NR == 1 && /^[[:space:]]*\{/ { started = 1 }
            { last = $0 }
            END { exit started && last ~ /\}[[:space:]]*$/ ? 0 : 1 }
        '
    fi
}

blackship_read_json() {
    blackship_status_values
    [ "$blackship_compatible" = true ] || return 1
    blackship_run --format json "$@" 2>/dev/null
}

blackship_read_json_privileged() {
    blackship_status_values
    [ "$blackship_compatible" = true ] || return 1
    blackship_run_privileged --format json "$@" 2>/dev/null
}

blackship_rctl_enabled() {
    if [ "$test_mode" = 1 ]; then
        [ "${BSDRUNNER_BLACKSHIP_FIXTURE_RCTL_ENABLED:-1}" = 1 ]
        return
    fi
    [ "$(sysctl -n kern.racct.enable 2>/dev/null || printf '0')" = 1 ]
}

blackship_snapshot_json() {
    blackship_status_values
    manifest_exists=false
    [ -r "$blackship_manifest" ] && manifest_exists=true

    recommended_address="$(blackship_recommended_address 2>/dev/null || true)"
    rctl_enabled=false
    blackship_rctl_enabled && rctl_enabled=true
    printf '{"available":%s,"compatible":%s,"minimum_version":"%s","install_version":"%s","version":"%s","output_schema_version":%s,"manifest":"%s","configured":%s,"recommended_address":"%s","rctl_enabled":%s,"missing_operations":' \
        "$blackship_available" "$blackship_compatible" "$blackship_min_version" "$blackship_release_version" \
        "$(printf '%s' "$blackship_version" | json_escape)" \
        "${blackship_schema:-null}" \
        "$(printf '%s' "$blackship_manifest" | json_escape)" "$manifest_exists" "$(printf '%s' "$recommended_address" | json_escape)" "$rctl_enabled"
    blackship_missing_operations_json

    printf ',"capabilities":'
    if valid_json_or_empty "$blackship_capabilities_output"; then
        printf '%s' "$blackship_capabilities_output"
    else
        printf 'null'
    fi

    printf ',"managed":'
    if [ -r "$blackship_manifest" ]; then
        set -- "$blackship_manifest"
        for manifest_file in $(blackship_fragment_paths); do
            set -- "$@" "$manifest_file"
        done
        awk '
            function esc(value) { gsub(/\\/, "\\\\", value); gsub(/"/, "\\\"", value); return value }
            function reset_jail() {
                name = ""; tags = ""; memory = ""; cpu = ""; maxproc = ""
                advanced = 0; in_resources = 0
            }
            function setting_value(line, value) {
                value = line
                sub(/^[^=]*=[[:space:]]*/, "", value)
                gsub(/^[[:space:]\"]+|[[:space:]\"]+$/, "", value)
                return value
            }
            function flush(autostart, preset, enabled) {
                if (name == "") return
                autostart = tags ~ /"autostart"/ ? "true" : "false"
                preset = "blank"
                if (tags ~ /"nginx"/) preset = "nginx"
                else if (tags ~ /"postgres"/) preset = "postgres"
                else if (tags ~ /"ollama"/) preset = "ollama"
                enabled = memory != "" || cpu != "" || maxproc != "" || advanced ? "true" : "false"
                if (!first) printf ","
                first = 0
                printf "{\"name\":\"%s\",\"preset\":\"%s\",\"autostart\":%s,\"limits\":{\"enabled\":%s,\"memory\":\"%s\",\"cpu\":\"%s\",\"maxproc\":\"%s\",\"advanced\":%s}}", esc(name), preset, autostart, enabled, esc(memory), esc(cpu), esc(maxproc), advanced ? "true" : "false"
            }
            BEGIN { printf "["; first = 1; reset_jail() }
            /^\[\[jails\]\][[:space:]]*$/ { flush(); reset_jail(); in_jail = 1; next }
            in_jail && name == "" && /^[[:space:]]*name[[:space:]]*=/ { name = $0; sub(/^[^=]*=[[:space:]]*"/, "", name); sub(/"[[:space:]]*$/, "", name) }
            in_jail && /^[[:space:]]*tags[[:space:]]*=/ { tags = $0 }
            in_jail && /^\[jails\.qos/ { advanced = 1 }
            in_jail && /^\[jails\.resources\][[:space:]]*$/ { in_resources = 1; next }
            in_resources && /^\[/ { in_resources = 0 }
            in_resources && /^[[:space:]]*[A-Za-z][A-Za-z0-9_]*[[:space:]]*=/ {
                key = $0; sub(/^[[:space:]]*/, "", key); sub(/[[:space:]]*=.*/, "", key)
                value = setting_value($0)
                if (key == "memory") memory = value
                else if (key == "cpu") cpu = value
                else if (key == "maxproc") maxproc = value
                else advanced = 1
            }
            END { flush(); printf "]" }
        ' "$@"
    else
        printf '[]'
    fi

    for probe in host inventory networks releases ports stats; do
        output=""
        if [ "$blackship_compatible" = true ] && [ "$manifest_exists" = true ]; then
            case "$probe" in
                host) output="$(blackship_read_json host 2>/dev/null || true)" ;;
                inventory) output="$(blackship_read_json ps --host 2>/dev/null || true)" ;;
                networks) output="$(blackship_read_json network list 2>/dev/null || true)" ;;
                releases) output="$(blackship_read_json releases list 2>/dev/null || true)" ;;
                ports) output="$(blackship_read_json ports 2>/dev/null || true)" ;;
                stats) output="$(blackship_read_json stats 2>/dev/null || true)" ;;
            esac
        fi
        printf ',"%s":' "$probe"
        if valid_json_or_empty "$output"; then
            printf '%s' "$output"
        else
            printf 'null'
        fi
    done
    printf '}'
}

run_privileged() {
    if command -v mdo >/dev/null 2>&1; then
        mdo "$@"
    else
        "$@"
    fi
}

run_jail_privileged() {
    if command -v mdo >/dev/null 2>&1 && command -v sudo >/dev/null 2>&1; then
        mdo sudo -n "$@"
    elif command -v mdo >/dev/null 2>&1; then
        mdo "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo -n "$@"
    else
        "$@"
    fi
}

run_bastille_read() {
    if bastille "$@" 2>/dev/null; then
        return 0
    fi
    if command -v mdo >/dev/null 2>&1; then
        mdo bastille "$@" 2>/dev/null
        return $?
    fi
    return 1
}

run_bastille_list_all() {
    if output="$(run_bastille_read list all 2>/dev/null)"; then
        printf '%s\n' "$output"
        return 0
    fi
    run_bastille_read list -a 2>/dev/null
}

run_bastille_list_json() {
    run_bastille_read list -j 2>/dev/null
}

host_release_value() {
    if command -v freebsd-version >/dev/null 2>&1; then
        freebsd-version -u 2>/dev/null || true
    elif command -v uname >/dev/null 2>&1; then
        uname -r 2>/dev/null || true
    fi
}

bastille_prefix_value() {
    if [ "$test_mode" = "1" ]; then
        printf '%s\n' "$bastille_test_prefix"
        return
    fi
    [ -r "$bastille_config_file" ] || return 1
    awk -F '=' '
        /^[[:space:]]*bastille_prefix[[:space:]]*=/ {
            value = substr($0, index($0, "=") + 1)
            sub(/[[:space:]]*##.*$/, "", value)
            gsub(/^[[:space:]\"]+|[[:space:]\"]+$/, "", value)
            if (value ~ /^\//) print value
            exit
        }
    ' "$bastille_config_file"
}

bastille_config_value() {
    key="$1"
    [ -r "$bastille_config_file" ] || return 1
    awk -F '=' -v key="$key" '
        $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
            value = substr($0, index($0, "=") + 1)
            sub(/[[:space:]]*##.*$/, "", value)
            gsub(/^[[:space:]\"]+|[[:space:]\"]+$/, "", value)
            print value
            exit
        }
    ' "$bastille_config_file"
}

bastille_storage_ready() {
    prefix="$(bastille_prefix_value 2>/dev/null || true)"
    [ -n "$prefix" ] && [ -d "$prefix" ] && [ -d "$prefix/jails" ] && [ -d "$prefix/releases" ]
}

bastille_zfs_configured() {
    configured_zfs_enabled="$(bastille_config_value bastille_zfs_enable 2>/dev/null || true)"
    configured_zfs_pool="$(bastille_config_value bastille_zfs_zpool 2>/dev/null || true)"
    configured_zfs_prefix="$(bastille_config_value bastille_zfs_prefix 2>/dev/null || true)"
    case "$configured_zfs_enabled" in
        YES|yes|Yes|Y|y)
            [ -n "$configured_zfs_pool" ] && [ -n "$configured_zfs_prefix" ]
            ;;
        *)
            return 1
            ;;
    esac
}

bastille_storage_configured() {
    bastille_storage_ready || bastille_zfs_configured
}

valid_pool() {
    case "${1:-}" in
        ""|*[!A-Za-z0-9_.-]*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

zfs_pool_exists() {
    target="$1"
    command -v zpool >/dev/null 2>&1 || return 1
    zpool list -H -o name 2>/dev/null | awk -v target="$target" '$1 == target { found = 1 } END { exit found ? 0 : 1 }'
}

zfs_pools_json() {
    if ! command -v zpool >/dev/null 2>&1; then
        printf '[]'
        return
    fi
    zpool list -H -o name 2>/dev/null |
    awk '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        NF > 0 {
            if (!first) printf ","
            first = 0
            printf "\"%s\"", esc($1)
        }
        END { printf "]" }
    '
}

emit_storage_snapshot() {
    prefix="$(bastille_prefix_value 2>/dev/null || true)"
    [ -n "$prefix" ] || prefix="/usr/local/bastille"
    zfs_pool="$(bastille_config_value bastille_zfs_zpool 2>/dev/null || true)"
    zfs_prefix="$(bastille_config_value bastille_zfs_prefix 2>/dev/null || true)"
    [ -n "$zfs_prefix" ] || zfs_prefix="bastille"
    configured=false
    initialized=false
    bastille_zfs_configured && configured=true
    bastille_storage_ready && initialized=true
    [ "$initialized" = true ] && configured=true

    target_dataset=""
    [ -n "$zfs_pool" ] && target_dataset="${zfs_pool}/${zfs_prefix}"

    printf '{"configured":%s,"initialized":%s,' "$configured" "$initialized"
    printf '"prefix":"%s","zfs_pool":"%s","zfs_prefix":"%s","target_dataset":"%s","pools":' \
        "$(printf '%s' "$prefix" | json_escape)" \
        "$(printf '%s' "$zfs_pool" | json_escape)" \
        "$(printf '%s' "$zfs_prefix" | json_escape)" \
        "$(printf '%s' "$target_dataset" | json_escape)"
    zfs_pools_json
    printf '}'
}

bastille_loopback_value() {
    network_loopback="$(bastille_config_value bastille_network_loopback 2>/dev/null || true)"
    [ -n "$network_loopback" ] || network_loopback="bastille0"
    printf '%s\n' "$network_loopback"
}

default_interface_value() {
    command -v route >/dev/null 2>&1 || return 1
    route -n get default 2>/dev/null | awk '$1 == "interface:" { print $2; exit }'
}

resolver_has_usable_nameserver() {
    resolver_file="$1"
    [ -r "$resolver_file" ] || return 1
    awk '
        $1 == "nameserver" && $2 !~ /^127\./ && $2 != "::1" && $2 != "0.0.0.0" { found = 1 }
        END { exit found ? 0 : 1 }
    ' "$resolver_file"
}

resolver_uses_loopback() {
    resolver_file="$1"
    [ -r "$resolver_file" ] || return 1
    awk '
        $1 == "nameserver" && ($2 ~ /^127\./ || $2 == "::1") { found = 1 }
        END { exit found ? 0 : 1 }
    ' "$resolver_file"
}

jail_resolver_source_value() {
    if resolver_has_usable_nameserver "$host_resolv_conf" && ! resolver_uses_loopback "$host_resolv_conf"; then
        printf '%s\n' "$host_resolv_conf"
        return 0
    fi

    resolver_interface="$(default_interface_value 2>/dev/null || true)"
    if [ -n "$resolver_interface" ]; then
        resolver_interface_file="${resolvconf_interfaces_dir}/${resolver_interface}"
        if resolver_has_usable_nameserver "$resolver_interface_file"; then
            printf '%s\n' "$resolver_interface_file"
            return 0
        fi
    fi

    if resolver_has_usable_nameserver "$host_resolv_conf"; then
        printf '%s\n' "$host_resolv_conf"
        return 0
    fi
    return 1
}

jail_resolver_address_value() {
    resolver_source="${1:-}"
    [ -r "$resolver_source" ] || return 1
    awk '
        $1 == "nameserver" && $2 !~ /^127\./ && $2 != "::1" && $2 != "0.0.0.0" {
            print $2
            exit
        }
    ' "$resolver_source"
}

blackship_local_resolver_address_value() {
    if [ -n "${BSDRUNNER_JAILS_TEST_BLACKSHIP_LOCAL_RESOLVER:-}" ]; then
        printf '%s\n' "$BSDRUNNER_JAILS_TEST_BLACKSHIP_LOCAL_RESOLVER"
        return 0
    fi

    if [ "$test_mode" != "1" ] && command -v sockstat >/dev/null 2>&1; then
        local_resolver="$(sockstat -4 -l 2>/dev/null | awk '
            {
                endpoint = $6
                if (endpoint !~ /:53$/) next
                sub(/:53$/, "", endpoint)
                if (endpoint ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ && endpoint !~ /^127\./ && endpoint != "0.0.0.0") {
                    print endpoint
                    exit
                }
            }
        ')"
        if [ -n "$local_resolver" ]; then
            printf '%s\n' "$local_resolver"
            return 0
        fi
    fi

    return 1
}

blackship_resolver_address_value() {
    if [ -n "${BSDRUNNER_JAILS_TEST_BLACKSHIP_RESOLVER:-}" ]; then
        printf '%s\n' "$BSDRUNNER_JAILS_TEST_BLACKSHIP_RESOLVER"
        return 0
    fi

    upstream_resolver="$(jail_resolver_address_value "$(jail_resolver_source_value 2>/dev/null || true)" 2>/dev/null || true)"
    if [ -n "$upstream_resolver" ]; then
        printf '%s\n' "$upstream_resolver"
        return 0
    fi

    blackship_local_resolver_address_value
}

network_interface_exists() {
    network_interface_name="$1"
    command -v ifconfig >/dev/null 2>&1 || return 1
    ifconfig "$network_interface_name" >/dev/null 2>&1
}

bastille_loopback_source_value() {
    desired_loopback="${1:-}"
    [ -n "$desired_loopback" ] || return 1
    command -v sysrc >/dev/null 2>&1 || return 1

    cloned_interfaces="$(sysrc -n cloned_interfaces 2>/dev/null || true)"
    for cloned_interface in $cloned_interfaces; do
        cloned_interface="${cloned_interface%%:*}"
        case "$cloned_interface" in
            ""|*[!A-Za-z0-9_.-]*)
                continue
                ;;
        esac
        configured_name="$(sysrc -n "ifconfig_${cloned_interface}_name" 2>/dev/null || true)"
        if [ "$configured_name" = "$desired_loopback" ] && network_interface_exists "$cloned_interface"; then
            printf '%s\n' "$cloned_interface"
            return 0
        fi
    done
    return 1
}

activate_bastille_loopback() {
    desired_loopback="${1:-}"
    source_loopback="$(bastille_loopback_source_value "$desired_loopback" 2>/dev/null || true)"
    [ -n "$source_loopback" ] || return 1
    run_privileged ifconfig "$source_loopback" name "$desired_loopback"
}

pf_rules_capture() {
    rules_kind="$1"
    command -v pfctl >/dev/null 2>&1 || return 1
    if output="$(pfctl "$rules_kind" 2>/dev/null)"; then
        printf '%s\n' "$output"
        return 0
    fi
    if command -v mdo >/dev/null 2>&1; then
        mdo pfctl "$rules_kind" 2>/dev/null
        return $?
    fi
    return 1
}

pf_is_running() {
    command -v pfctl >/dev/null 2>&1 || return 1
    command -v grep >/dev/null 2>&1 || return 1
    pf_info="$(pfctl -s info 2>/dev/null || true)"
    if [ -z "$pf_info" ] && command -v mdo >/dev/null 2>&1; then
        pf_info="$(mdo pfctl -s info 2>/dev/null || true)"
    fi
    printf '%s\n' "$pf_info" | grep -qi 'Status:[[:space:]]*Enabled'
}

network_nat_ready() {
    command -v grep >/dev/null 2>&1 || return 1
    pf_rules_capture -sn | grep -Eq 'nat on .* from <jails> to any'
}

network_rdr_ready() {
    command -v grep >/dev/null 2>&1 || return 1
    pf_rules_capture -sn | grep -Eq 'rdr-anchor "?rdr/\*"?'
}

network_filter_anchor_ready() {
    command -v grep >/dev/null 2>&1 || return 1
    pf_rules_capture -sr | grep -Eq 'anchor "?bastille/\*"?'
}

bastille_network_ready() {
    network_loopback="$(bastille_loopback_value)"
    network_interface_exists "$network_loopback" && \
        [ -n "$(default_interface_value 2>/dev/null || true)" ] && \
        pf_is_running && network_nat_ready && network_rdr_ready && network_filter_anchor_ready
}

address_ipv4_value() {
    printf '%s\n' "$1" | awk -F '/' '{ print $1 }'
}

address_route_available() {
    proposed_address="$1"
    valid_jail_ipv4 "$proposed_address" || return 1
    proposed_ip="$(address_ipv4_value "$proposed_address")"
    command -v route >/dev/null 2>&1 || return 1
    if command -v ifconfig >/dev/null 2>&1 && ifconfig -a 2>/dev/null | awk -v target="$proposed_ip" '$1 == "inet" && $2 == target { found = 1 } END { exit found ? 0 : 1 }'; then
        return 1
    fi
    route_output="$(route -n get "$proposed_ip" 2>/dev/null || true)"
    route_destination="$(printf '%s\n' "$route_output" | awk '$1 == "destination:" { print $2; exit }')"
    route_interface="$(printf '%s\n' "$route_output" | awk '$1 == "interface:" { print $2; exit }')"
    loopback_interface="$(bastille_loopback_value)"
    [ "$route_destination" = "0.0.0.0" ] || [ "$route_destination" = "default" ] || [ "$route_interface" = "$loopback_interface" ]
}

recommended_jail_address() {
    candidate_host=20
    while [ "$candidate_host" -le 39 ]; do
        candidate_address="10.0.0.${candidate_host}/24"
        if address_route_available "$candidate_address"; then
            printf '%s\n' "$candidate_address"
            return
        fi
        candidate_host=$((candidate_host + 1))
    done
    for candidate_address in 10.17.89.20/24 172.31.255.20/24 192.168.254.20/24; do
        if address_route_available "$candidate_address"; then
            printf '%s\n' "$candidate_address"
            return
        fi
    done
}

emit_network_snapshot() {
    network_loopback="$(bastille_loopback_value)"
    network_external="$(default_interface_value 2>/dev/null || true)"
    network_loopback_ready=false
    network_pf_running=false
    network_nat=false
    network_rdr=false
    network_anchor=false
    network_ready=false
    network_interface_exists "$network_loopback" && network_loopback_ready=true
    pf_is_running && network_pf_running=true
    network_nat_ready && network_nat=true
    network_rdr_ready && network_rdr=true
    network_filter_anchor_ready && network_anchor=true
    if [ "$network_loopback_ready" = true ] && [ "$network_pf_running" = true ] && \
       [ "$network_nat" = true ] && [ "$network_rdr" = true ] && \
       [ "$network_anchor" = true ] && [ -n "$network_external" ]; then
        network_ready=true
    fi

    printf '{"ready":%s,"loopback_ready":%s,"pf_running":%s,"nat_ready":%s,"rdr_anchor_ready":%s,"filter_anchor_ready":%s,' \
        "$network_ready" "$network_loopback_ready" "$network_pf_running" "$network_nat" "$network_rdr" "$network_anchor"
    printf '"loopback_interface":"%s","external_interface":"%s","recommended_address":"%s"}' \
        "$(printf '%s' "$network_loopback" | json_escape)" \
        "$(printf '%s' "$network_external" | json_escape)" \
        "$(recommended_jail_address | json_escape)"
}

valid_name() {
    case "${1:-}" in
        ""|*[!A-Za-z0-9_.-]*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_release() {
    case "${1:-}" in
        ""|*[!A-Za-z0-9_.-]*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_jail_type() {
    case "${1:-}" in
        thick|thin)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

valid_outbound_policy() {
    case "${1:-}" in
        internet-only|lan|none)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

valid_port_protocol() {
    case "${1:-}" in
        tcp|udp)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

valid_port() {
    case "${1:-}" in
        ''|*[!0-9]*)
            return 1
            ;;
    esac
    [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

valid_simple_service() {
    [ "${1:-}" = "nginx" ]
}

valid_address() {
    case "${1:-}" in
        inherit)
            return 0
            ;;
        ""|*[!A-Fa-f0-9:./]*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_jail_ipv4() {
    printf '%s\n' "${1:-}" | awk -F '/' '
        NF != 2 { exit 1 }
        $2 !~ /^[0-9]+$/ || $2 < 1 || $2 > 32 { exit 1 }
        {
            count = split($1, octets, ".")
            if (count != 4) exit 1
            for (i = 1; i <= 4; i += 1) {
                if (octets[i] !~ /^[0-9]+$/ || octets[i] < 0 || octets[i] > 255)
                    exit 1
            }
        }
    '
}

write_last_result() {
    tone="$1"
    message="$2"
    mkdir -p "$state_dir"
    {
        printf 'tone=%s\n' "$tone"
        printf 'message=%s\n' "$message"
        printf 'timestamp=%s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
    } >"$state_file"
}

last_result_value() {
    key="$1"
    [ -f "$state_file" ] || return 0
    awk -F '=' -v key="$key" '$1 == key { print substr($0, length(key) + 2); exit }' "$state_file"
}

emit_action_result() {
    ok="$1"
    message="$2"
    details="${3:-}"
    printf '{"ok":%s,"message":"%s","details":"%s"}\n' \
        "$ok" \
        "$(printf '%s' "$message" | json_escape)" \
        "$(printf '%s' "$details" | json_escape)"
}

running_jails_json() {
    blackship_snapshot="${1:-}"
    if ! command -v jls >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    managed_runtime_names=""
    if command -v jq >/dev/null 2>&1 && valid_json_or_empty "$blackship_snapshot"; then
        managed_runtime_names="$(printf '%s\n' "$blackship_snapshot" | jq -r '
            .inventory.data.jails[]?
            | select(.managed == true)
            | .full_name // empty
            | select(type == "string" and length > 0)
        ' 2>/dev/null || true)"
    fi
    if [ -r "$blackship_manifest" ]; then
        set -- "$blackship_manifest"
        for manifest_file in $(blackship_fragment_paths); do
            set -- "$@" "$manifest_file"
        done
        manifest_runtime_names="$(awk -v project="$blackship_project" '
            /^\[\[jails\]\]/ { in_jail = 1; found_name = 0; next }
            in_jail && !found_name && /^[[:space:]]*name[[:space:]]*=/ {
                name = $0
                sub(/^[^=]*=[[:space:]]*"/, "", name)
                sub(/"[[:space:]]*$/, "", name)
                if (name != "") print project "-" name
                found_name = 1
            }
        ' "$@")"
        if [ -n "$manifest_runtime_names" ]; then
            managed_runtime_names="${managed_runtime_names}${managed_runtime_names:+
}${manifest_runtime_names}"
        fi
    fi
    managed_runtime_names="$(printf '%s\n' "$managed_runtime_names" | awk '
        NF > 0 && !seen[$0]++ {
            printf "%s%s", separator, $0
            separator = "|"
        }
    ')"

    jls -n jid name host.hostname path ip4.addr ip6.addr 2>/dev/null |
    awk -v managed_runtime_names="$managed_runtime_names" '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        function field(name, i, value) {
            for (i = 1; i <= NF; i += 1) {
                value = $i
                if (value ~ "^" name "=") {
                    sub("^" name "=", "", value)
                    gsub(/^"|"$/, "", value)
                    return value
                }
            }
            return ""
        }
        BEGIN {
            printf "["
            first = 1
            count = split(managed_runtime_names, names, "|")
            for (i = 1; i <= count; i += 1)
                if (names[i] != "") managed[names[i]] = 1
        }
        NF > 0 {
            name = field("name")
            host = field("host.hostname")
            if (name == "")
                name = host
            if (name == "")
                name = "jid-" field("jid")
            if (name in managed)
                next
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"jid\":\"%s\",\"hostname\":\"%s\",\"path\":\"%s\",\"ipv4\":\"%s\",\"ipv6\":\"%s\",\"state\":\"running\",\"backend\":\"native\",\"autostart\":\"unknown\",\"release\":\"unknown\"}", esc(name), esc(field("jid")), esc(host), esc(field("path")), esc(field("ip4.addr")), esc(field("ip6.addr"))
        }
        END { printf "]" }
    '
}

configured_jails_json() {
    set --
    for file in "$etc_dir/jail.conf" "$etc_dir/jail.conf.d/"*.conf; do
        [ -r "$file" ] || continue
        set -- "$@" "$file"
    done

    [ "$#" -gt 0 ] || {
        printf '[]'
        return
    }

    awk -v top_config="$etc_dir/jail.conf" -v config_dir="$etc_dir/jail.conf.d" '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        function trim(value) {
            sub(/^[[:space:]]+/, "", value)
            sub(/[[:space:]]+$/, "", value)
            return value
        }
        function basename(path, parts, count) {
            count = split(path, parts, "/")
            return parts[count]
        }
        function jail_from_file(path, value) {
            value = basename(path)
            sub(/\.conf$/, "", value)
            return value
        }
        function emit(name, source) {
            if (name == "" || seen[name]++)
                return
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"jid\":\"\",\"hostname\":\"\",\"path\":\"\",\"ipv4\":\"\",\"ipv6\":\"\",\"state\":\"configured\",\"backend\":\"native\",\"autostart\":\"unknown\",\"release\":\"unknown\",\"source\":\"%s\"}", esc(name), esc(source)
        }
        BEGIN { printf "["; first = 1 }
        FILENAME == top_config && /^[[:space:]]*[A-Za-z0-9_.-]+[[:space:]]*\{/ {
            name = trim($1)
            emit(name, FILENAME)
            next
        }
        index(FILENAME, config_dir "/") == 1 && FILENAME ~ /\.conf$/ {
            emit(jail_from_file(FILENAME), FILENAME)
            nextfile
        }
        END { printf "]" }
    ' "$@" 2>/dev/null || printf '[]'
}

bastille_jails_json() {
    if ! command -v bastille >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    if command -v jq >/dev/null 2>&1; then
        json_output="$(run_bastille_list_json 2>/dev/null || true)"
        if printf '%s\n' "$json_output" | jq -e 'type == "array"' >/dev/null 2>&1; then
            prefix="$(bastille_prefix_value 2>/dev/null || true)"
            [ -n "$prefix" ] || prefix="/usr/local/bastille"
            printf '%s\n' "$json_output" |
            jq -c --arg prefix "$prefix" '
                [ .[]
                  | select(((.Name // "") | tostring) != "" and ((.Name // "") | tostring) != "-")
                  | ((.Name // "") | tostring) as $name
                  | ((.Boot // "unknown") | tostring | ascii_downcase) as $boot
                  | ((.State // "") | tostring | ascii_downcase) as $state
                  | ((.["IP Address"] // "") | tostring | split("|") | last) as $ip
                  | ((.Release // "") | tostring) as $release
                  | {
                      name: $name,
                      jid: ((.JID // "") | tostring),
                      hostname: $name,
                      path: ($prefix + "/jails/" + $name + "/root"),
                      ipv4: (if $ip == "-" then "" else $ip end),
                      ipv6: "",
                      state: (if $state == "up" then "running" else "stopped" end),
                      backend: "bastille",
                      autostart: (if $boot == "on" or $boot == "yes" then "YES" elif $boot == "off" or $boot == "no" then "NO" else "unknown" end),
                      release: (if $release == "" or $release == "-" then "managed by Bastille" else $release end)
                    }
                ]
            '
            return
        fi
    fi

    config_output="$(run_bastille_read config ALL get host.hostname,path,ip4.addr,osrelease,boot 2>/dev/null || true)"
    if printf '%s\n' "$config_output" | awk '
        ($1 == "-" || $1 ~ /^[0-9]+$/) && ($3 == "host.hostname" || $3 == "path" || $3 == "ip4.addr" || $3 == "osrelease" || $3 == "boot") { found = 1 }
        END { exit found ? 0 : 1 }
    '; then
        printf '%s\n' "$config_output" |
        awk '
            function esc(value) {
                gsub(/\\/, "\\\\", value)
                gsub(/"/, "\\\"", value)
                return value
            }
            ($1 == "-" || $1 ~ /^[0-9]+$/) && ($3 == "host.hostname" || $3 == "path" || $3 == "ip4.addr" || $3 == "osrelease" || $3 == "boot") {
                jid = $1
                jail = $2
                property = $3
                $1 = $2 = $3 = ""
                sub(/^[[:space:]]+/, "", $0)
                value = $0
                if (!(jail in seen)) {
                    seen[jail] = 1
                    order[++count] = jail
                    jids[jail] = jid
                }
                values[jail, property] = value
            }
            END {
                printf "["
                for (i = 1; i <= count; i += 1) {
                    jail = order[i]
                    host = values[jail, "host.hostname"]
                    if (host == "") host = jail
                    state = jids[jail] == "0" || jids[jail] == "-" ? "stopped" : "running"
                    boot = values[jail, "boot"]
                    if (boot == "on" || boot == "yes" || boot == "YES") boot = "YES"
                    else if (boot == "off" || boot == "no" || boot == "NO") boot = "NO"
                    else boot = "unknown"
                    release = values[jail, "osrelease"]
                    if (release == "") release = "managed by Bastille"
                    if (i > 1) printf ","
                    printf "{\"name\":\"%s\",\"jid\":\"%s\",\"hostname\":\"%s\",\"path\":\"%s\",\"ipv4\":\"%s\",\"ipv6\":\"\",\"state\":\"%s\",\"backend\":\"bastille\",\"autostart\":\"%s\",\"release\":\"%s\"}", esc(jail), esc(jids[jail]), esc(host), esc(values[jail, "path"]), esc(values[jail, "ip4.addr"]), esc(state), esc(boot), esc(release)
                }
                printf "]"
            }
        '
        return
    fi

    run_bastille_list_all |
    awk '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        /^[[:space:]]*$/ || /^[[:space:]]*JID[[:space:]]/ || /^[[:space:]]*-/ { next }
        {
            jid = $1
            ip = $2
            host = $3
            path = $4
            state = jid == "0" || jid == "-" ? "stopped" : "running"
            if (host == "" || host == "-")
                host = path
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"jid\":\"%s\",\"hostname\":\"%s\",\"path\":\"%s\",\"ipv4\":\"%s\",\"ipv6\":\"\",\"state\":\"%s\",\"backend\":\"bastille\",\"autostart\":\"unknown\",\"release\":\"managed by Bastille\"}", esc(host), esc(jid), esc(host), esc(path), esc(ip), esc(state)
        }
        END { printf "]" }
    '
}

bastille_releases_json() {
    awk '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        {
            for (i = 1; i <= NF; i += 1) {
                value = $i
                gsub(/^[^0-9]+|[^A-Za-z0-9_.-]+$/, "", value)
                if (value ~ /^[0-9]+\.[0-9]+-RELEASE(-p[0-9]+)?$/) {
                    sub(/-p[0-9]+$/, "", value)
                }
                if (value ~ /^[0-9]+\.[0-9]+-RELEASE$/ && !seen[value]++) {
                    if (!first) printf ","
                    first = 0
                    printf "\"%s\"", esc(value)
                }
            }
        }
        END { printf "]" }
    '
}

outbound_policies_json() {
    if [ ! -r "$jail_policy_file" ]; then
        printf '[]'
        return
    fi
    awk -F '|' '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        $1 ~ /^[A-Za-z0-9_.-]+$/ && $2 ~ /^[0-9.]+$/ && ($3 == "internet-only" || $3 == "lan" || $3 == "none") && $4 ~ /^[0-9.]+$/ {
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"ipv4\":\"%s\",\"policy\":\"%s\",\"resolver\":\"%s\"}", esc($1), esc($2), esc($3), esc($4)
        }
        END { printf "]" }
    ' "$jail_policy_file"
}

port_forwards_json() {
    if [ ! -r "$jail_forward_file" ]; then
        printf '[]'
        return
    fi
    awk -F '|' '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        $1 ~ /^[A-Za-z0-9_.-]+$/ && $2 ~ /^[0-9.]+$/ && ($3 == "tcp" || $3 == "udp") && $4 ~ /^[0-9]+$/ && $4 >= 1 && $4 <= 65535 && $5 ~ /^[0-9]+$/ && $5 >= 1 && $5 <= 65535 {
            if (!first) printf ","
            first = 0
            printf "{\"name\":\"%s\",\"ipv4\":\"%s\",\"protocol\":\"%s\",\"host_port\":%s,\"jail_port\":%s}", esc($1), esc($2), esc($3), $4, $5
        }
        END { printf "]" }
    ' "$jail_forward_file"
}

nullfs_mountpoint_active() {
    requested_mountpoint="$1"
    mount -p 2>/dev/null | awk -v requested="$requested_mountpoint" '
        function has_option(options, requested_option, values, count, position) {
            count = split(options, values, ",")
            for (position = 1; position <= count; position++)
                if (values[position] == requested_option)
                    return 1
            return 0
        }
        $2 == requested && $3 == "nullfs" &&
            has_option($4, "ro") && has_option($4, "nosuid") && has_option($4, "noexec") { found = 1 }
        END { exit found ? 0 : 1 }
    '
}

source_attachments_json() {
    if [ ! -r "$source_attachment_file" ]; then
        printf '[]'
        return
    fi

    printf '['
    first=true
    while IFS='|' read -r attachment_name attachment_source attachment_target attachment_mountpoint; do
        valid_name "$attachment_name" || continue
        valid_source_target "$attachment_target" || continue
        [ -n "$attachment_source" ] || continue
        nullfs_mountpoint_active "$attachment_mountpoint" || continue
        if [ "$first" = true ]; then first=false; else printf ','; fi
        printf '{"name":"%s","source":"%s","target":"%s","read_only":true,"noexec":true,"nosuid":true,"temporary":true}' \
            "$(printf '%s' "$attachment_name" | json_escape)" \
            "$(printf '%s' "$attachment_source" | json_escape)" \
            "$(printf '%s' "$attachment_target" | json_escape)"
    done <"$source_attachment_file"
    printf ']'
}

bastille_service_inventory() {
    if command -v jq >/dev/null 2>&1; then
        service_json_output="$(run_bastille_list_json 2>/dev/null || true)"
        if printf '%s\n' "$service_json_output" | jq -e 'type == "array"' >/dev/null 2>&1; then
            printf '%s\n' "$service_json_output" |
            jq -r '.[]
                | select(((.Name // "") | tostring) != "" and ((.Name // "") | tostring) != "-")
                | [
                    ((.Name // "") | tostring),
                    ((.["IP Address"] // "") | tostring | split("|") | last | split("/") | first),
                    (if ((.State // "") | tostring | ascii_downcase) == "up" then "running" else "stopped" end),
                    ((.JID // "") | tostring)
                  ]
                | @tsv'
            return
        fi
    fi

    run_bastille_list_all |
    awk '
        /^[[:space:]]*$/ || /^[[:space:]]*JID[[:space:]]/ || /^[[:space:]]*-/ { next }
        NF >= 3 {
            ip = $2
            sub(/\/.*/, "", ip)
            state = ($1 == "0" || $1 == "-") ? "stopped" : "running"
            printf "%s\t%s\t%s\t%s\n", $3, ip, state, $1
        }
    '
}

probe_nginx_service() {
    probe_name="$1"
    probe_state="${2:-running}"
    probe_jid="${3:-}"
    probe_prefix="$(bastille_prefix_value 2>/dev/null || true)"
    [ -n "$probe_prefix" ] || probe_prefix="/usr/local/bastille"
    probe_root="${probe_prefix}/jails/${probe_name}/root"

    run_privileged test -d "$probe_root" >/dev/null 2>&1 || return 1
    probe_installed=false
    probe_enabled=false
    probe_running=false
    run_privileged test -f "$probe_root/usr/local/etc/rc.d/nginx" >/dev/null 2>&1 && probe_installed=true
    probe_enable_value="$(run_privileged sysrc -R "$probe_root" -n nginx_enable 2>/dev/null || true)"
    [ "$probe_enable_value" = "YES" ] && probe_enabled=true
    if [ "$test_mode" = "1" ]; then
        [ "$probe_state" = "running" ] && [ -f "$probe_root/var/run/nginx.pid" ] && probe_running=true
    elif [ "$probe_state" = "running" ] && printf '%s\n' "$probe_jid" | grep -Eq '^[0-9]+$' && pgrep -j "$probe_jid" -x nginx >/dev/null 2>&1; then
        probe_running=true
    fi
    printf 'BSDRUNNER_SERVICE|nginx|%s|%s|%s\n' "$probe_installed" "$probe_enabled" "$probe_running"
}

simple_services_json() {
    if ! command -v bastille >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    printf '['
    service_first=true
    tab="$(printf '\t')"
    bastille_service_inventory | while IFS="$tab" read -r service_jail service_address service_jail_state service_jid; do
        valid_name "$service_jail" || continue
        service_address="$(address_ipv4_value "$service_address")"
        valid_jail_ipv4 "${service_address}/32" || continue

        service_known=false
        service_installed=false
        service_enabled=false
        service_running=false
        service_probe="$(probe_nginx_service "$service_jail" "$service_jail_state" "$service_jid" 2>/dev/null || true)"
        if [ -n "$service_probe" ]; then
            old_ifs="$IFS"
            IFS='|'
            set -- $service_probe
            IFS="$old_ifs"
            if [ "${1:-}" = "BSDRUNNER_SERVICE" ] && [ "${2:-}" = "nginx" ]; then
                service_known=true
                [ "${3:-false}" = "true" ] && service_installed=true
                [ "${4:-false}" = "true" ] && service_enabled=true
                [ "${5:-false}" = "true" ] && service_running=true
            fi
        fi

        if [ "$service_first" = true ]; then
            service_first=false
        else
            printf ','
        fi
        printf '{"name":"%s","ipv4":"%s","service":"nginx","package":"nginx","label":"nginx","description":"Static web server and reverse proxy","port":80,"status_known":%s,"installed":%s,"enabled":%s,"running":%s}' \
            "$(printf '%s' "$service_jail" | json_escape)" \
            "$(printf '%s' "$service_address" | json_escape)" \
            "$service_known" "$service_installed" "$service_enabled" "$service_running"
    done
    printf ']'
}

bastille_inventory() {
    if command -v jq >/dev/null 2>&1; then
        json_output="$(run_bastille_list_json 2>/dev/null || true)"
        if printf '%s\n' "$json_output" | jq -e 'type == "array"' >/dev/null 2>&1; then
            printf '%s\n' "$json_output" |
            jq -r '.[]
                | select(((.Name // "") | tostring) != "" and ((.Name // "") | tostring) != "-")
                | [((.Name // "") | tostring), ((.["IP Address"] // "") | tostring | split("|") | last)]
                | @tsv'
            return
        fi
    fi

    config_output="$(run_bastille_read config ALL get host.hostname,ip4.addr 2>/dev/null || true)"
    if printf '%s\n' "$config_output" | awk '
        ($1 == "-" || $1 ~ /^[0-9]+$/) && ($3 == "host.hostname" || $3 == "ip4.addr") { found = 1 }
        END { exit found ? 0 : 1 }
    '; then
        printf '%s\n' "$config_output" |
        awk '
            ($1 == "-" || $1 ~ /^[0-9]+$/) && ($3 == "host.hostname" || $3 == "ip4.addr") {
                jail = $2
                property = $3
                $1 = $2 = $3 = ""
                sub(/^[[:space:]]+/, "", $0)
                if (!(jail in seen)) order[++count] = jail
                seen[jail] = 1
                values[jail, property] = $0
            }
            END {
                for (i = 1; i <= count; i += 1) {
                    jail = order[i]
                    print jail, values[jail, "ip4.addr"]
                }
            }
        '
        return
    fi

    run_bastille_list_all |
    awk '
        /^[[:space:]]*$/ || /^JID[[:space:]]/ || /^-/ { next }
        NF >= 3 { print $3, $2 }
    '
}

native_inventory() {
    command -v jls >/dev/null 2>&1 || return 0
    jls -n jid name host.hostname path ip4.addr ip6.addr 2>/dev/null |
    awk '
        function field(name, i, value) {
            for (i = 1; i <= NF; i += 1) {
                value = $i
                if (value ~ "^" name "=") {
                    sub("^" name "=", "", value)
                    gsub(/^"|"$/, "", value)
                    return value
                }
            }
            return ""
        }
        NF > 0 {
            name = field("name")
            if (name == "") name = field("host.hostname")
            print name, field("ip4.addr")
        }
    '
}

configured_name_exists() {
    target="$1"
    for file in "$etc_dir/jail.conf" "$etc_dir/jail.conf.d/"*.conf; do
        [ -r "$file" ] || continue
        if [ "$file" = "$etc_dir/jail.conf" ]; then
            awk -v target="$target" '
                /^[[:space:]]*[A-Za-z0-9_.-]+[[:space:]]*\{/ {
                    name = $1
                    if (name == target) found = 1
                }
                END { exit found ? 0 : 1 }
            ' "$file" && return 0
        else
            base="${file##*/}"
            base="${base%.conf}"
            [ "$base" = "$target" ] && return 0
        fi
    done
    return 1
}

release_is_bootstrapped() {
    target="$1"
    awk -v target="$target" '
        BEGIN { sub(/-p[0-9]+$/, "", target) }
        {
            for (i = 1; i <= NF; i += 1) {
                value = $i
                gsub(/^[^0-9]+|[^A-Za-z0-9_.-]+$/, "", value)
                sub(/-p[0-9]+$/, "", value)
                if (value == target) found = 1
            }
        }
        END { exit found ? 0 : 1 }
    '
}

collect_jail_conflicts() {
    proposed_name="$1"
    proposed_address="$2"
    conflict_name_available=true
    conflict_address_available=true
    inventory=""

    if command -v bastille >/dev/null 2>&1; then
        inventory="$(bastille_inventory 2>/dev/null || true)"
    fi
    native_rows="$(native_inventory 2>/dev/null || true)"
    if [ -n "$native_rows" ]; then
        inventory="${inventory}${inventory:+
}${native_rows}"
    fi

    old_ifs="$IFS"
    IFS='
'
    for row in $inventory; do
        IFS="$old_ifs"
        set -- $row
        existing_name="${1:-}"
        existing_address="${2:-}"
        if [ "$existing_name" = "$proposed_name" ]; then
            conflict_name_available=false
        fi
        if [ "$proposed_address" != "inherit" ] && [ -n "$existing_address" ]; then
            normalized_proposed="${proposed_address##*|}"
            normalized_proposed="${normalized_proposed%%/*}"
            normalized_existing="${existing_address##*|}"
            normalized_existing="${normalized_existing%%/*}"
            if [ "$normalized_existing" = "$normalized_proposed" ]; then
                conflict_address_available=false
            fi
        fi
        IFS='
'
    done
    IFS="$old_ifs"
    if configured_name_exists "$proposed_name"; then
        conflict_name_available=false
    fi
}

release_is_host_compatible() {
    host="$1"
    jail="$2"
    awk -v host="$host" -v jail="$jail" '
        BEGIN {
            if (host !~ /^[0-9]+\.[0-9]+/ || jail !~ /^[0-9]+\.[0-9]+/)
                exit 0
            split(host, host_parts, ".")
            split(jail, jail_parts, ".")
            if (jail_parts[1] < host_parts[1] || (jail_parts[1] == host_parts[1] && jail_parts[2] <= host_parts[2]))
                exit 0
            exit 1
        }
    '
}

service_enabled() {
    name="$1"
    if command -v sysrc >/dev/null 2>&1; then
        sysrc -n "${name}_enable" 2>/dev/null || printf 'unknown\n'
    else
        printf 'unknown\n'
    fi
}

emit_snapshot() {
    last_tone="$(last_result_value tone)"
    last_message="$(last_result_value message)"
    last_timestamp="$(last_result_value timestamp)"
    [ -n "$last_tone" ] || last_tone="info"
    [ -n "$last_message" ] || last_message="Loaded jail status."

    native_enabled="$(service_enabled jail)"
    bastille_enabled="$(service_enabled bastille)"
    host_release="$(host_release_value | awk 'NF { print; exit }')"
    bastille_setup=false
    bastille_release_output=""
    if command -v bastille >/dev/null 2>&1 && bastille_storage_ready; then
        if bastille_release_output="$(run_bastille_read list release 2>/dev/null)"; then
            bastille_setup=true
        fi
    fi
    blackship_snapshot="$(blackship_snapshot_json)"

    printf '{'
    printf '"schema_version":2,'
    printf '"ok":true,'
    printf '"message":"%s",' "$(printf '%s' "$last_message" | json_escape)"
    printf '"tools":{"jls":%s,"jail":%s,"service":%s,"bastille":%s,"mdo":%s},' \
        "$(command -v jls >/dev/null 2>&1 && printf true || printf false)" \
        "$(command -v jail >/dev/null 2>&1 && printf true || printf false)" \
        "$(command -v service >/dev/null 2>&1 && printf true || printf false)" \
        "$(command -v bastille >/dev/null 2>&1 && printf true || printf false)" \
        "$(command -v mdo >/dev/null 2>&1 && printf true || printf false)"
    printf '"services":{"jail":"%s","bastille":"%s"},' \
        "$(printf '%s' "$native_enabled" | json_escape)" \
        "$(printf '%s' "$bastille_enabled" | json_escape)"
    printf '"host_release":"%s","bastille_setup":%s,"bastille_releases":' \
        "$(printf '%s' "$host_release" | json_escape)" \
        "$bastille_setup"
    printf '%s\n' "$bastille_release_output" | bastille_releases_json
    printf ','
    printf '"storage":'
    emit_storage_snapshot
    printf ','
    printf '"network":'
    emit_network_snapshot
    printf ','
    printf '"running":'
    running_jails_json "$blackship_snapshot"
    printf ',"configured":'
    configured_jails_json
    printf ',"bastille":'
    bastille_jails_json
    printf ',"outbound_policies":'
    outbound_policies_json
    printf ',"port_forwards":'
    port_forwards_json
    printf ',"simple_services":'
    simple_services_json
    printf ',"source_attachments":'
    source_attachments_json
    printf ',"blackship":'
    printf '%s' "$blackship_snapshot"
    printf ',"last_result":{"tone":"%s","message":"%s","timestamp":"%s"}' \
        "$(printf '%s' "$last_tone" | json_escape)" \
        "$(printf '%s' "$last_message" | json_escape)" \
        "$(printf '%s' "$last_timestamp" | json_escape)"
    printf '}\n'
}

do_lifecycle() {
    verb="$1"
    name="$2"
    backend="${3:-native}"

    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use the selected jail from the list."
        exit 1
    }

    case "$verb" in
        start|stop|restart)
            ;;
        *)
            emit_action_result false "Unknown jail action." "$verb"
            exit 1
            ;;
    esac

    case "$backend" in
        blackship)
            blackship_status_values
            if [ "$blackship_compatible" != true ] || [ ! -r "$blackship_manifest" ]; then
                emit_action_result false "Blackship is not ready." "Install Blackship 0.6.2 or newer and configure the BSDRunner project."
                exit 1
            fi
            blackship_manifest_has_name "$name" || {
                emit_action_result false "The selected jail is not managed by BSDRunner Blackship." "Refresh the inventory before retrying."
                exit 1
            }
            ;;
        bastille)
            if ! command -v bastille >/dev/null 2>&1; then
                emit_action_result false "Bastille is unavailable." "Install Bastille or use a native jail entry."
                exit 1
            fi
            ;;
        native)
            ;;
        *)
            emit_action_result false "Unknown jail backend." "$backend"
            exit 1
            ;;
    esac

    if [ "$backend" = "blackship" ]; then
        case "$verb" in
            start) blackship_verb=up ;;
            stop) blackship_verb=down ;;
            restart) blackship_verb=restart ;;
        esac
        source_attachments_detached=false
        if [ "$verb" != start ] && ! source_attachments_detach_all "$name"; then
            write_last_result "error" "Unable to detach source folders from ${name}."
            emit_action_result false "Unable to ${verb} ${name}." "A source folder is still in use. Close jail shells or tools using /workspace, detach the folder, and retry."
            exit 1
        fi
        setup_output=""
        if [ "$verb" = start ]; then
            if ! setup_output="$(blackship_run_privileged --non-interactive setup 2>&1)"; then
                write_last_result "error" "Unable to prepare Blackship networking."
                emit_action_result false "Unable to prepare Blackship networking." "$setup_output"
                exit 1
            fi
        fi
        if output="$(blackship_run_privileged --non-interactive "$blackship_verb" "$name" 2>&1)"; then
            details="$output"
            if [ -n "$setup_output" ]; then
                details="$(printf '%s\n%s' "$setup_output" "$output")"
            fi
            if [ "$source_attachments_detached" = true ]; then
                details="$(printf '%s\n%s' "Temporary source folders were detached before the jail ${verb}." "$details")"
            fi
            write_last_result "success" "$(printf '%s %s.' "$verb" "$name")"
            emit_action_result true "$(printf '%s %s.' "$verb" "$name")" "$details"
        else
            write_last_result "error" "Unable to ${verb} ${name}."
            emit_action_result false "Unable to ${verb} ${name}." "$output"
            exit 1
        fi
        return
    fi

    if [ "$backend" = "bastille" ]; then
        if output="$(run_privileged bastille "$verb" "$name" 2>&1)"; then
            write_last_result "success" "$(printf '%s %s.' "$verb" "$name")"
            emit_action_result true "$(printf '%s %s.' "$verb" "$name")" "$output"
        else
            write_last_result "error" "Unable to ${verb} ${name}."
            emit_action_result false "Unable to ${verb} ${name}." "$output"
            exit 1
        fi
        return
    fi

    if command -v service >/dev/null 2>&1; then
        if output="$(run_privileged service jail "$verb" "$name" 2>&1)"; then
            write_last_result "success" "$(printf '%s %s.' "$verb" "$name")"
            emit_action_result true "$(printf '%s %s.' "$verb" "$name")" "$output"
        else
            write_last_result "error" "Unable to ${verb} ${name}."
            emit_action_result false "Unable to ${verb} ${name}." "$output"
            exit 1
        fi
    else
        emit_action_result false "The service command is unavailable." "Lifecycle actions need FreeBSD service(8)."
        exit 1
    fi
}

bastille_jail_matches() {
    match_name="$1"
    match_address="$2"
    inventory_json="$(run_bastille_list_json 2>/dev/null || true)"
    if command -v jq >/dev/null 2>&1 && printf '%s\n' "$inventory_json" | jq -e 'type == "array"' >/dev/null 2>&1; then
        printf '%s\n' "$inventory_json" | jq -e --arg name "$match_name" --arg address "$match_address" '
            any(.[];
                ((.Name // "") | tostring) == $name and
                (((.["IP Address"] // "") | tostring | split("|") | last | split("/") | first) == $address)
            )
        ' >/dev/null
        return
    fi

    run_bastille_list_all | awk -v name="$match_name" -v address="$match_address" '
        /^[[:space:]]*$/ || /^[[:space:]]*JID[[:space:]]/ || /^[[:space:]]*-/ { next }
        {
            ip = $2
            sub(/\/.*/, "", ip)
            if ($3 == name && ip == address)
                found = 1
        }
        END { exit found ? 0 : 1 }
    '
}

bastille_jail_running_matches() {
    running_name="$1"
    running_address="$2"
    running_inventory_json="$(run_bastille_list_json 2>/dev/null || true)"
    if command -v jq >/dev/null 2>&1 && printf '%s\n' "$running_inventory_json" | jq -e 'type == "array"' >/dev/null 2>&1; then
        printf '%s\n' "$running_inventory_json" | jq -e --arg name "$running_name" --arg address "$running_address" '
            any(.[];
                ((.Name // "") | tostring) == $name and
                (((.["IP Address"] // "") | tostring | split("|") | last | split("/") | first) == $address) and
                (((.State // "") | tostring | ascii_downcase) == "up")
            )
        ' >/dev/null
        return
    fi

    run_bastille_list_all | awk -v name="$running_name" -v address="$running_address" '
        /^[[:space:]]*$/ || /^[[:space:]]*JID[[:space:]]/ || /^[[:space:]]*-/ { next }
        {
            ip = $2
            sub(/\/.*/, "", ip)
            if ($1 != "0" && $1 != "-" && $3 == name && ip == address)
                found = 1
        }
        END { exit found ? 0 : 1 }
    '
}

blackship_jail_matches() {
    match_name="$1"
    match_address="$2"
    manifest_file="$(blackship_jail_manifest_path "$match_name" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$match_name" -v address="$match_address" '
        function value(line, result) {
            result = line
            sub(/^[^=]*=[[:space:]]*"/, "", result)
            sub(/"[[:space:]]*$/, "", result)
            return result
        }
        /^\[\[jails\]\]/ { if (selected && matched) found = 1; in_jail = 1; have_name = 0; selected = 0; matched = 0; next }
        in_jail && !have_name && /^[[:space:]]*name[[:space:]]*=/ {
            have_name = 1
            selected = value($0) == requested
            next
        }
        selected && /^[[:space:]]*ip_cidr[[:space:]]*=/ {
            candidate = value($0); sub(/\/.*/, "", candidate); matched = candidate == address
        }
        END { if (selected && matched) found = 1; exit found ? 0 : 1 }
    ' "$manifest_file"
}

blackship_write_dns_candidate() {
    requested="$1"
    resolver="$2"
    destination="$3"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" -v resolver="$resolver" '
        function value(line, result) {
            result = line
            sub(/^[^=]*=[[:space:]]*"/, "", result)
            sub(/"[[:space:]]*$/, "", result)
            return result
        }
        /^\[\[jails\]\][[:space:]]*$/ {
            in_jail = 1
            have_name = selected = in_dns = 0
            print
            next
        }
        in_jail && !have_name && /^[[:space:]]*name[[:space:]]*=/ {
            have_name = 1
            selected = value($0) == requested
            print
            next
        }
        selected && /^\[jails\.network\.dns\][[:space:]]*$/ {
            in_dns = 1
            print
            next
        }
        in_dns && /^\[/ { in_dns = 0 }
        in_dns && /^[[:space:]]*nameservers[[:space:]]*=/ {
            print "nameservers = [\"" resolver "\"]"
            next
        }
        { print }
    ' "$manifest_file" >"$destination"
}

blackship_reconcile_dns() {
    requested="$1"
    resolver="$2"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-dns.XXXXXX")"
    blackship_write_dns_candidate "$requested" "$resolver" "$candidate"

    if ! cmp -s "$candidate" "$manifest_file"; then
        blackship_check_candidate "$candidate" "$manifest_file" || { rm -f "$candidate"; return 1; }
        install_managed_file "$candidate" "$manifest_file" || { rm -f "$candidate"; return 1; }
    fi
    rm -f "$candidate"

    blackship_run_jail_privileged --non-interactive exec "$requested" -- \
        /bin/sh -c "printf 'nameserver %s\\n' '$resolver' > /etc/resolv.conf" >/dev/null 2>&1 || true
}

apply_outbound_policy() {
    policy_name="$1"
    policy_address="$(address_ipv4_value "$2")"
    policy_mode="$3"
    policy_resolver="${4:-}"
    if [ -z "$policy_resolver" ]; then
        policy_resolver_source="$(jail_resolver_source_value 2>/dev/null || true)"
        policy_resolver="$(jail_resolver_address_value "$policy_resolver_source" 2>/dev/null || true)"
    fi

    [ -r "$pf_backend" ] || return 1
    [ -n "$policy_resolver" ] || return 1
    policy_output="$(sh "$pf_backend" jail-policy "$policy_name" "$policy_address" "$policy_mode" "$policy_resolver" 2>&1)" || return 1
    printf '%s\n' "$policy_output" | grep -q '"ok":true' || return 1
    printf '%s\n' "$policy_output"
}

do_policy_set() {
    name="${1:-}"
    address="${2:-}"
    policy="${3:-}"
    confirmation="${4:-}"

    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use the selected Bastille jail."
        exit 1
    }
    policy_address="$(address_ipv4_value "$address")"
    valid_jail_ipv4 "${policy_address}/32" || {
        emit_action_result false "Invalid jail address." "$address"
        exit 1
    }
    valid_outbound_policy "$policy" || {
        emit_action_result false "Invalid outbound policy." "Choose Internet only, LAN + Internet, or No outbound."
        exit 1
    }
    [ "$confirmation" = "$name" ] || {
        emit_action_result false "Outbound policy confirmation did not match." "Return to the selected jail and confirm again."
        exit 1
    }
    blackship_managed=false
    if blackship_jail_matches "$name" "$policy_address"; then
        blackship_managed=true
    elif ! bastille_jail_matches "$name" "$policy_address"; then
        emit_action_result false "The selected managed jail could not be verified." "Refresh the inventory before changing its outbound policy."
        exit 1
    fi

    policy_resolver=""
    if [ "$blackship_managed" = true ]; then
        policy_resolver="$(blackship_resolver_address_value 2>/dev/null || true)"
        if [ -z "$policy_resolver" ] || ! blackship_reconcile_dns "$name" "$policy_resolver"; then
            emit_action_result false "Unable to configure DNS for ${name}." "The outbound policy was not changed."
            exit 1
        fi
    fi

    if output="$(apply_outbound_policy "$name" "$policy_address" "$policy" "$policy_resolver" 2>&1)"; then
        write_last_result "success" "Applied outbound policy to ${name}."
        emit_action_result true "Applied outbound policy to ${name}." "$output"
    else
        write_last_result "error" "Unable to apply outbound policy to ${name}."
        emit_action_result false "Unable to apply outbound policy to ${name}." "$output"
        exit 1
    fi
}

do_port_forward() {
    operation="$1"
    name="${2:-}"
    address="${3:-}"
    protocol="${4:-}"
    host_port="${5:-}"
    jail_port="${6:-}"
    confirmation="${7:-}"

    case "$operation" in
        add|remove)
            ;;
        *)
            emit_action_result false "Invalid port-forward action." "$operation"
            exit 1
            ;;
    esac
    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use the selected Bastille jail."
        exit 1
    }
    forward_address="$(address_ipv4_value "$address")"
    valid_jail_ipv4 "${forward_address}/32" || {
        emit_action_result false "Invalid jail address." "$address"
        exit 1
    }
    valid_port_protocol "$protocol" || {
        emit_action_result false "Invalid port-forward protocol." "Choose TCP or UDP."
        exit 1
    }
    valid_port "$host_port" || {
        emit_action_result false "Invalid host port." "Use a port from 1 through 65535."
        exit 1
    }
    valid_port "$jail_port" || {
        emit_action_result false "Invalid jail port." "Use a port from 1 through 65535."
        exit 1
    }
    [ "$confirmation" = "$name" ] || {
        emit_action_result false "Port-forward confirmation did not match." "Return to the selected jail and confirm again."
        exit 1
    }
    if ! bastille_jail_matches "$name" "$forward_address" && ! blackship_jail_matches "$name" "$forward_address"; then
        emit_action_result false "The selected managed jail could not be verified." "Refresh the inventory before changing its port forwards."
        exit 1
    fi
    [ -r "$pf_backend" ] || {
        emit_action_result false "The BSDRunner firewall backend is unavailable." "$pf_backend"
        exit 1
    }

    if output="$(sh "$pf_backend" "jail-forward-${operation}" "$name" "$forward_address" "$protocol" "$host_port" "$jail_port" 2>&1)" && printf '%s\n' "$output" | grep -q '"ok":true'; then
        if [ "$operation" = add ]; then
            message="Added port forward for ${name}."
        else
            message="Removed port forward from ${name}."
        fi
        write_last_result "success" "$message"
        emit_action_result true "$message" "$output"
    else
        if [ "$operation" = add ]; then
            message="Unable to add port forward for ${name}."
        else
            message="Unable to remove port forward from ${name}."
        fi
        write_last_result "error" "$message"
        emit_action_result false "$message" "$output"
        exit 1
    fi
}

nginx_installed_in_jail() {
    installed_name="$1"
    installed_probe="$(probe_nginx_service "$installed_name" 2>/dev/null || true)"
    printf '%s\n' "$installed_probe" | awk -F '|' '
        $1 == "BSDRUNNER_SERVICE" && $2 == "nginx" && $3 == "true" { found = 1 }
        END { exit found ? 0 : 1 }
    '
}

do_simple_service() {
    name="${1:-}"
    address="${2:-}"
    service_name="${3:-}"
    service_action="${4:-}"
    confirmation="${5:-}"

    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use the selected Bastille jail."
        exit 1
    }
    service_address="$(address_ipv4_value "$address")"
    valid_jail_ipv4 "${service_address}/32" || {
        emit_action_result false "Invalid jail address." "$address"
        exit 1
    }
    valid_simple_service "$service_name" || {
        emit_action_result false "Unsupported guided service." "The first guided service release supports nginx only."
        exit 1
    }
    case "$service_action" in
        install|start|stop|restart|enable|disable)
            ;;
        *)
            emit_action_result false "Invalid service action." "$service_action"
            exit 1
            ;;
    esac
    [ "$confirmation" = "$name" ] || {
        emit_action_result false "Service confirmation did not match." "Return to the selected jail and confirm again."
        exit 1
    }
    bastille_jail_running_matches "$name" "$service_address" || {
        emit_action_result false "The selected Bastille jail is not running or could not be verified." "Start the jail and refresh before managing services."
        exit 1
    }

    if [ "$service_action" != install ] && ! nginx_installed_in_jail "$name"; then
        emit_action_result false "nginx is not installed in ${name}." "Use Install + start first."
        exit 1
    fi

    case "$service_action" in
        install)
            if ! package_output="$(run_jail_privileged bastille pkg -y "$name" install nginx 2>&1)"; then
                write_last_result "error" "Unable to install nginx in ${name}."
                emit_action_result false "Unable to install nginx in ${name}." "$package_output"
                exit 1
            fi
            if ! enable_output="$(run_jail_privileged bastille sysrc "$name" nginx_enable=YES 2>&1)"; then
                write_last_result "warning" "Installed nginx in ${name}, but could not enable it."
                emit_action_result false "Installed nginx, but could not enable it in ${name}." "$package_output
$enable_output"
                exit 1
            fi
            if ! service_output="$(run_jail_privileged bastille service "$name" nginx start 2>&1)"; then
                write_last_result "warning" "Installed and enabled nginx in ${name}, but could not start it."
                emit_action_result false "Installed nginx, but could not start it in ${name}." "$package_output
$enable_output
$service_output"
                exit 1
            fi
            message="Installed, enabled, and started nginx in ${name}."
            details="$package_output
$enable_output
$service_output"
            ;;
        start|stop|restart)
            if ! service_output="$(run_jail_privileged bastille service "$name" nginx "$service_action" 2>&1)"; then
                write_last_result "error" "Unable to ${service_action} nginx in ${name}."
                emit_action_result false "Unable to ${service_action} nginx in ${name}." "$service_output"
                exit 1
            fi
            case "$service_action" in
                start) message="Started nginx in ${name}." ;;
                stop) message="Stopped nginx in ${name}." ;;
                restart) message="Restarted nginx in ${name}." ;;
            esac
            details="$service_output"
            ;;
        enable)
            if ! service_output="$(run_jail_privileged bastille sysrc "$name" nginx_enable=YES 2>&1)"; then
                write_last_result "error" "Unable to enable nginx at boot in ${name}."
                emit_action_result false "Unable to enable nginx at boot in ${name}." "$service_output"
                exit 1
            fi
            message="Enabled nginx at boot in ${name}."
            details="$service_output"
            ;;
        disable)
            if ! service_output="$(run_jail_privileged bastille sysrc "$name" nginx_enable=NO 2>&1)"; then
                write_last_result "error" "Unable to disable nginx at boot in ${name}."
                emit_action_result false "Unable to disable nginx at boot in ${name}." "$service_output"
                exit 1
            fi
            message="Disabled nginx at boot in ${name}."
            details="$service_output"
            ;;
    esac

    write_last_result "success" "$message"
    emit_action_result true "$message" "$details"
}

do_console() {
    name="$1"
    backend="${2:-native}"

    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use the selected jail from the list."
        exit 1
    }

    case "$backend" in
        blackship)
            blackship_status_values
            if [ "$blackship_compatible" != true ] || [ ! -r "$blackship_manifest" ]; then
                emit_action_result false "Blackship is not ready." "Install Blackship 0.6.2 or newer and configure its project."
                exit 1
            fi
            blackship_manifest_has_name "$name" || {
                emit_action_result false "The selected jail is not managed by BSDRunner Blackship." "Refresh the inventory before retrying."
                exit 1
            }
            ;;
        bastille)
            if ! command -v bastille >/dev/null 2>&1; then
                emit_action_result false "Bastille is unavailable." "Install Bastille or use a native jail entry."
                exit 1
            fi
            ;;
        native)
            if ! command -v jexec >/dev/null 2>&1; then
                emit_action_result false "The jexec command is unavailable." "Native jail consoles need FreeBSD jexec(8)."
                exit 1
            fi
            ;;
        *)
            emit_action_result false "Unknown jail backend." "$backend"
            exit 1
            ;;
    esac

    if command -v kitty >/dev/null 2>&1; then
        term="kitty"
    elif command -v xterm >/dev/null 2>&1; then
        term="xterm"
    else
        emit_action_result false "No terminal was found." "Install kitty or xterm to open jail consoles."
        exit 1
    fi

    if command -v mdo >/dev/null 2>&1; then
        privilege_prefix="mdo "
    else
        privilege_prefix=""
    fi

    if [ "$backend" = "blackship" ]; then
        console_command="${privilege_prefix}blackship --config '$blackship_manifest'"
        for config_path in $(blackship_fragment_paths); do
            console_command="$console_command --config '$config_path'"
        done
        console_command="$console_command console '$name'"
    elif [ "$backend" = "bastille" ]; then
        console_command="${privilege_prefix}bastille console '$name'"
    else
        console_command="${privilege_prefix}jexec '$name' login -f root || ${privilege_prefix}jexec '$name' /bin/sh"
    fi

    "$term" sh -lc "$console_command; printf '\nConsole closed. Press Enter.'; read _" >/dev/null 2>&1 &

    write_last_result "info" "Opened console for ${name}."
    emit_action_result true "Opened console for ${name}." ""
}

do_preview() {
    name="${1:-}"
    release="${2:-}"
    address="${3:-}"
    autostart="${4:-yes}"
    jail_type="${5:-thick}"
    outbound_policy="${6:-internet-only}"

    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use letters, numbers, dots, underscores, or hyphens."
        exit 1
    }
    valid_release "$release" || {
        emit_action_result false "Invalid FreeBSD release." "Use a release such as 15.0-RELEASE."
        exit 1
    }
    valid_address "$address" || {
        emit_action_result false "Invalid jail address." "Use an IPv4 or IPv6 address with an optional CIDR prefix."
        exit 1
    }
    valid_jail_ipv4 "$address" || {
        emit_action_result false "Invalid jail address." "The basic-jail workflow requires IPv4 with a CIDR prefix, such as 10.0.0.20/24."
        exit 1
    }
    case "$autostart" in
        yes|no)
            ;;
        *)
            emit_action_result false "Invalid autostart preference." "Choose yes or no."
            exit 1
            ;;
    esac
    valid_jail_type "$jail_type" || {
        emit_action_result false "Invalid jail type." "Choose thick or thin."
        exit 1
    }
    valid_outbound_policy "$outbound_policy" || {
        emit_action_result false "Invalid outbound policy." "Choose Internet only, LAN + Internet, or No outbound."
        exit 1
    }

    bastille_installed=false
    bastille_setup=false
    storage_configured=false
    release_bootstrapped=false
    name_available=true
    address_available=true
    address_route_safe=false
    network_ready=false
    dns_ready=false
    host_compatible=true
    host_release="$(host_release_value | awk 'NF { print; exit }')"
    release_output=""
    resolver_source="$(jail_resolver_source_value 2>/dev/null || true)"
    [ -n "$resolver_source" ] && dns_ready=true

    if command -v bastille >/dev/null 2>&1; then
        bastille_installed=true
        if bastille_storage_configured; then
            storage_configured=true
        fi
        if bastille_storage_ready && release_output="$(run_bastille_read list release 2>/dev/null)"; then
            bastille_setup=true
        fi
        if printf '%s\n' "$release_output" | release_is_bootstrapped "$release"; then
            release_bootstrapped=true
        fi
    fi

    collect_jail_conflicts "$name" "$address"
    name_available="$conflict_name_available"
    address_available="$conflict_address_available"
    if address_route_available "$address"; then
        address_route_safe=true
    fi
    if bastille_network_ready; then
        network_ready=true
    fi

    if ! release_is_host_compatible "$host_release" "$release"; then
        host_compatible=false
    fi

    ready=true
    if [ "$bastille_installed" != true ] || [ "$storage_configured" != true ] || \
       [ "$name_available" != true ] || [ "$address_available" != true ] || \
       [ "$address_route_safe" != true ] || [ "$network_ready" != true ] || \
       [ "$dns_ready" != true ] || [ "$host_compatible" != true ]; then
        ready=false
    fi

    bootstrap_command="bastille bootstrap --update ${release}"
    create_command="bastille create"
    if [ "$jail_type" = "thick" ]; then
        create_command="${create_command} --thick"
    fi
    if [ "$autostart" = "no" ]; then
        create_command="${create_command} --no-boot"
    fi
    create_command="${create_command} ${name} ${release} ${address}"
    dns_command=""
    if [ "$dns_ready" = true ]; then
        dns_command="bastille cp ${name} ${resolver_source} /etc/resolv.conf"
    fi
    policy_command=""
    resolver_address="$(jail_resolver_address_value "$resolver_source" 2>/dev/null || true)"
    if [ -n "$resolver_address" ]; then
        policy_command="bsdrunner-pf-backend.sh jail-policy ${name} $(address_ipv4_value "$address") ${outbound_policy} ${resolver_address}"
    fi

    if [ "$bastille_installed" = true ] && [ "$bastille_setup" = true ]; then
        availability_note="Bastille is installed and its release inventory is readable."
    elif [ "$bastille_installed" = true ] && [ "$storage_configured" = true ]; then
        availability_note="Bastille storage is configured; the first release bootstrap will initialize its dataset hierarchy."
    elif [ "$bastille_installed" = true ]; then
        availability_note="Bastille is installed, but setup or privileged read access is still required."
    else
        availability_note="Bastille is not installed. Install and run bastille setup before using this plan."
    fi
    if [ "$release_bootstrapped" = true ]; then
        release_note="${release} is already bootstrapped, so the plan skips that step."
    else
        release_note="${release} is not in the bootstrapped release inventory, so the plan includes it."
    fi
    if [ "$name_available" = true ] && [ "$address_available" = true ]; then
        collision_note="No existing jail name or running IP address conflicts were found."
    else
        collision_note="Resolve the reported name or address conflict before running this plan."
    fi
    if [ "$network_ready" = true ] && [ "$address_route_safe" = true ]; then
        network_note="Bastille loopback and BSDRunner PF NAT are ready, and the jail address does not overlap an active host route."
    elif [ "$network_ready" = true ]; then
        network_note="Jail networking is configured, but the proposed address overlaps an active host route or interface."
    else
        network_note="Configure the Bastille loopback and BSDRunner PF jail rules before creating the jail."
    fi
    if [ "$dns_ready" = true ]; then
        dns_note="After creation, BSDRunner will copy a reachable resolver configuration into the jail instead of a host-only loopback resolver."
    else
        dns_note="No non-loopback DNS resolver was detected. Connect the host to a configured network before creating the jail."
    fi
    case "$outbound_policy" in
        internet-only)
            policy_note="Internet only allows DNS and public destinations while blocking private and link-local networks."
            ;;
        lan)
            policy_note="LAN + Internet allows the jail to connect to private networks and public destinations."
            ;;
        none)
            policy_note="No outbound blocks new connections from the jail."
            ;;
    esac
    if [ "$host_compatible" = true ]; then
        host_note="The proposed release is compatible with the detected host release, or the host release is unknown."
    else
        host_note="The proposed release is newer than the detected host release. Upgrade the host or choose an older jail release."
    fi

    if [ "$ready" = true ]; then
        preview_message="Create preview ready. Nothing was changed."
    else
        preview_message="Create preview needs attention. Nothing was changed."
    fi

    printf '{'
    printf '"ok":true,'
    printf '"message":"%s",' "$(printf '%s' "$preview_message" | json_escape)"
    printf '"backend":"bastille","mutates":false,"ready":%s,' "$ready"
    printf '"inputs":{"name":"%s","release":"%s","address":"%s","autostart":"%s","jail_type":"%s","outbound_policy":"%s"},' \
        "$(printf '%s' "$name" | json_escape)" \
        "$(printf '%s' "$release" | json_escape)" \
        "$(printf '%s' "$address" | json_escape)" \
        "$autostart" "$jail_type" "$outbound_policy"
    printf '"checks":{"bastille_installed":%s,"bastille_setup":%s,"storage_configured":%s,"network_ready":%s,"dns_ready":%s,"release_bootstrapped":%s,"name_available":%s,"address_available":%s,"address_route_safe":%s,"host_release":"%s","host_compatible":%s},' \
        "$bastille_installed" "$bastille_setup" "$storage_configured" "$network_ready" "$dns_ready" "$release_bootstrapped" "$name_available" "$address_available" "$address_route_safe" \
        "$(printf '%s' "$host_release" | json_escape)" "$host_compatible"
    printf '"commands":['
    if [ "$release_bootstrapped" != true ]; then
        printf '"%s",' "$(printf '%s' "$bootstrap_command" | json_escape)"
    fi
    printf '"%s"' "$(printf '%s' "$create_command" | json_escape)"
    if [ -n "$dns_command" ]; then
        printf ',"%s"' "$(printf '%s' "$dns_command" | json_escape)"
    fi
    if [ -n "$policy_command" ]; then
        printf ',"%s"' "$(printf '%s' "$policy_command" | json_escape)"
    fi
    printf '],'
    if [ "$jail_type" = "thick" ]; then
        type_note="This plan creates a thick service jail with an independent userland copy; Bastille owns its storage and jail.conf entry."
    else
        type_note="This plan creates a thin service jail that shares the bootstrapped release base; Bastille owns its storage, mounts, and jail.conf entry."
    fi
    printf '"notes":["%s","%s","%s","%s","%s","%s","%s","%s"]' \
        "$(printf '%s' "$type_note" | json_escape)" \
        "$(printf '%s' "$availability_note" | json_escape)" \
        "$(printf '%s' "$release_note" | json_escape)" \
        "$(printf '%s' "$collision_note" | json_escape)" \
        "$(printf '%s' "$network_note" | json_escape)" \
        "$(printf '%s' "$dns_note" | json_escape)" \
        "$(printf '%s' "$policy_note" | json_escape)" \
        "$(printf '%s' "$host_note" | json_escape)"
    printf '}\n'
}

do_network_preview() {
    address="${1:-}"

    valid_jail_ipv4 "$address" || {
        emit_action_result false "Invalid jail address." "Use an IPv4 address with a CIDR prefix, such as 10.0.0.20/24."
        exit 1
    }
    route_safe=false
    address_route_available "$address" && route_safe=true
    loopback_interface="$(bastille_loopback_value)"
    loopback_source="$(bastille_loopback_source_value "$loopback_interface" 2>/dev/null || true)"
    external_interface="$(default_interface_value 2>/dev/null || true)"
    loopback_ready=false
    pf_running=false
    nat_ready=false
    rdr_ready=false
    anchor_ready=false
    ready=false
    network_interface_exists "$loopback_interface" && loopback_ready=true
    pf_is_running && pf_running=true
    network_nat_ready && nat_ready=true
    network_rdr_ready && rdr_ready=true
    network_filter_anchor_ready && anchor_ready=true
    if [ "$loopback_ready" = true ] && [ "$pf_running" = true ] && [ "$nat_ready" = true ] && \
       [ "$rdr_ready" = true ] && [ "$anchor_ready" = true ] && [ "$route_safe" = true ] && \
       [ -n "$external_interface" ]; then
        ready=true
    fi

    printf '{"ok":true,"mutates":false,"ready":%s,"address":"%s",' \
        "$ready" "$(printf '%s' "$address" | json_escape)"
    printf '"loopback_interface":"%s","external_interface":"%s",' \
        "$(printf '%s' "$loopback_interface" | json_escape)" \
        "$(printf '%s' "$external_interface" | json_escape)"
    printf '"checks":{"loopback_ready":%s,"pf_running":%s,"nat_ready":%s,"rdr_anchor_ready":%s,"filter_anchor_ready":%s,"address_route_safe":%s},' \
        "$loopback_ready" "$pf_running" "$nat_ready" "$rdr_ready" "$anchor_ready" "$route_safe"
    printf '"commands":['
    if [ "$loopback_ready" != true ]; then
        if [ -n "$loopback_source" ]; then
            printf '"ifconfig %s name %s",' \
                "$(printf '%s' "$loopback_source" | json_escape)" \
                "$(printf '%s' "$loopback_interface" | json_escape)"
        else
            printf '"bastille setup --yes loopback",'
        fi
    fi
    printf '"bsdrunner-pf-backend.sh jail-network %s %s"],' \
        "$(printf '%s' "$loopback_interface" | json_escape)" \
        "$(printf '%s' "$external_interface" | json_escape)"
    printf '"notes":["The Bastille loopback is configured separately from PF.","BSDRunner renders, validates, installs, and reloads its managed PF profile with Bastille NAT and anchors.","Full bastille setup and bastille setup pf are not used."]}\n'
}

do_network_setup() {
    address="${1:-}"
    confirmation="${2:-}"

    valid_jail_ipv4 "$address" || {
        emit_action_result false "Invalid jail address." "Use an IPv4 address with a CIDR prefix, such as 10.0.0.20/24."
        exit 1
    }
    [ "$confirmation" = "$address" ] || {
        emit_action_result false "Network confirmation did not match." "Type the proposed jail address exactly."
        exit 1
    }
    command -v bastille >/dev/null 2>&1 || {
        emit_action_result false "Bastille is unavailable." "Install Bastille before configuring jail networking."
        exit 1
    }
    address_route_available "$address" || {
        emit_action_result false "The jail address overlaps an active host route or interface." "$address"
        exit 1
    }
    external_interface="$(default_interface_value 2>/dev/null || true)"
    [ -n "$external_interface" ] || {
        emit_action_result false "No default network interface was detected." "Connect the host to a network, then refresh."
        exit 1
    }
    [ -r "$pf_backend" ] || {
        emit_action_result false "The BSDRunner firewall backend is unavailable." "$pf_backend"
        exit 1
    }
    if bastille_network_ready; then
        emit_action_result true "Bastille jail networking is already ready." "No network change was needed."
        return
    fi

    loopback_interface="$(bastille_loopback_value)"
    loopback_output=""
    repair_output=""
    if ! network_interface_exists "$loopback_interface"; then
        loopback_source="$(bastille_loopback_source_value "$loopback_interface" 2>/dev/null || true)"
        if [ -z "$loopback_source" ]; then
            if ! loopback_output="$(run_privileged bastille setup --yes loopback 2>&1)"; then
                write_last_result "error" "Unable to configure the Bastille loopback."
                emit_action_result false "Unable to configure the Bastille loopback." "$loopback_output"
                exit 1
            fi
            loopback_interface="$(bastille_loopback_value)"
            loopback_source="$(bastille_loopback_source_value "$loopback_interface" 2>/dev/null || true)"
        fi
        if ! network_interface_exists "$loopback_interface" && [ -n "$loopback_source" ]; then
            if ! repair_output="$(activate_bastille_loopback "$loopback_interface" 2>&1)"; then
                write_last_result "error" "Unable to activate Bastille's configured loopback name."
                emit_action_result false "Unable to activate the Bastille loopback." "$repair_output"
                exit 1
            fi
        fi
        if ! network_interface_exists "$loopback_interface"; then
            write_last_result "error" "Bastille reported success, but its loopback interface is unavailable."
            emit_action_result false "Bastille loopback verification failed." "$loopback_output
$repair_output"
            exit 1
        fi
    fi

    if ! pf_output="$(sh "$pf_backend" jail-network "$loopback_interface" "$external_interface" 2>&1)"; then
        write_last_result "error" "The loopback is ready, but BSDRunner PF jail rules were not applied."
        emit_action_result false "The loopback is ready, but BSDRunner PF jail rules were not applied." "$pf_output"
        exit 1
    fi
    if ! printf '%s\n' "$pf_output" | grep -q '"ok":true'; then
        write_last_result "error" "The firewall backend returned an invalid network result."
        emit_action_result false "The firewall backend returned an invalid network result." "$pf_output"
        exit 1
    fi

    write_last_result "success" "Configured Bastille loopback and BSDRunner PF jail networking."
    emit_action_result true "Configured Bastille jail networking." "$loopback_output
$repair_output
$pf_output"
}

do_storage_preview() {
    pool="${1:-}"

    valid_pool "$pool" || {
        emit_action_result false "Invalid ZFS pool name." "Choose a detected pool."
        exit 1
    }
    command -v bastille >/dev/null 2>&1 || {
        emit_action_result false "Bastille is unavailable." "Install Bastille before configuring its storage."
        exit 1
    }
    zfs_pool_exists "$pool" || {
        emit_action_result false "The selected ZFS pool is unavailable." "$pool"
        exit 1
    }

    prefix="$(bastille_prefix_value 2>/dev/null || true)"
    [ -n "$prefix" ] || prefix="/usr/local/bastille"
    zfs_prefix="$(bastille_config_value bastille_zfs_prefix 2>/dev/null || true)"
    [ -n "$zfs_prefix" ] || zfs_prefix="bastille"
    target_dataset="${pool}/${zfs_prefix}"
    target_exists=false
    if command -v zfs >/dev/null 2>&1 && zfs list -H -o name "$target_dataset" >/dev/null 2>&1; then
        target_exists=true
    fi

    printf '{"ok":true,"mutates":false,"ready":true,'
    printf '"pool":"%s","prefix":"%s","target_dataset":"%s","target_exists":%s,' \
        "$(printf '%s' "$pool" | json_escape)" \
        "$(printf '%s' "$prefix" | json_escape)" \
        "$(printf '%s' "$target_dataset" | json_escape)" \
        "$target_exists"
    printf '"command":"bastille setup storage %s",' "$(printf '%s' "$pool" | json_escape)"
    printf '"notes":["This configures Bastille storage only; it does not change PF or networking.","The dataset hierarchy is created by the first Bastille release bootstrap.","Unrelated datasets are left untouched."]}\n'
}

do_storage_setup() {
    pool="${1:-}"
    confirmation="${2:-}"

    valid_pool "$pool" || {
        emit_action_result false "Invalid ZFS pool name." "Choose a detected pool."
        exit 1
    }
    [ "$confirmation" = "$pool" ] || {
        emit_action_result false "Storage confirmation did not match." "Type the selected pool name exactly."
        exit 1
    }
    command -v bastille >/dev/null 2>&1 || {
        emit_action_result false "Bastille is unavailable." "Install Bastille before configuring its storage."
        exit 1
    }
    zfs_pool_exists "$pool" || {
        emit_action_result false "The selected ZFS pool is unavailable." "$pool"
        exit 1
    }

    configured_pool="$(bastille_config_value bastille_zfs_zpool 2>/dev/null || true)"
    if bastille_zfs_configured; then
        if [ "$configured_pool" = "$pool" ]; then
            emit_action_result true "Bastille storage already uses ${pool}." "No configuration change was needed."
            return
        fi
        emit_action_result false "Bastille storage already uses another pool." "Configured pool: ${configured_pool}"
        exit 1
    fi
    if bastille_storage_ready; then
        emit_action_result false "Bastille storage is already initialized." "The UI will not convert an existing filesystem-backed installation to ZFS."
        exit 1
    fi

    if output="$(run_privileged bastille setup storage "$pool" 2>&1)"; then
        write_last_result "success" "Configured Bastille storage on ${pool}."
        emit_action_result true "Configured Bastille storage on ${pool}." "$output"
    else
        write_last_result "error" "Unable to configure Bastille storage on ${pool}."
        emit_action_result false "Unable to configure Bastille storage on ${pool}." "$output"
        exit 1
    fi
}

do_bootstrap() {
    release="${1:-}"
    confirmation="${2:-}"

    valid_release "$release" || {
        emit_action_result false "Invalid FreeBSD release." "Use a release such as 15.0-RELEASE."
        exit 1
    }
    [ "$confirmation" = "$release" ] || {
        emit_action_result false "Release confirmation did not match." "Return to the review step and confirm the selected release."
        exit 1
    }
    command -v bastille >/dev/null 2>&1 || {
        emit_action_result false "Bastille is unavailable." "Install and configure Bastille before bootstrapping a release."
        exit 1
    }
    bastille_storage_configured || {
        emit_action_result false "Bastille storage is not configured." "Choose a ZFS pool in the Storage step first."
        exit 1
    }
    if bastille_storage_ready; then
        if ! release_output="$(run_bastille_read list release 2>/dev/null)"; then
            emit_action_result false "Bastille setup is not ready." "Make sure privileged inventory reads work."
            exit 1
        fi
        if printf '%s\n' "$release_output" | release_is_bootstrapped "$release"; then
            emit_action_result true "${release} is already bootstrapped." "No download was needed."
            return
        fi
    fi
    host_release="$(host_release_value | awk 'NF { print; exit }')"
    if ! release_is_host_compatible "$host_release" "$release"; then
        emit_action_result false "The jail release is newer than the host." "Choose a release compatible with ${host_release:-the host}."
        exit 1
    fi

    if output="$(run_privileged bastille bootstrap --update "$release" 2>&1)"; then
        write_last_result "success" "Bootstrapped ${release}."
        emit_action_result true "Bootstrapped ${release}." "$output"
    else
        write_last_result "error" "Unable to bootstrap ${release}."
        emit_action_result false "Unable to bootstrap ${release}." "$output"
        exit 1
    fi
}

do_create() {
    name="${1:-}"
    release="${2:-}"
    address="${3:-}"
    autostart="${4:-yes}"
    confirmation="${5:-}"
    jail_type="${6:-thick}"
    outbound_policy="${7:-internet-only}"

    valid_name "$name" || {
        emit_action_result false "Invalid jail name." "Use letters, numbers, dots, underscores, or hyphens."
        exit 1
    }
    valid_release "$release" || {
        emit_action_result false "Invalid FreeBSD release." "Use a release such as 15.0-RELEASE."
        exit 1
    }
    valid_address "$address" || {
        emit_action_result false "Invalid jail address." "Use an IPv4 or IPv6 address with an optional CIDR prefix."
        exit 1
    }
    valid_jail_ipv4 "$address" || {
        emit_action_result false "Invalid jail address." "The basic-jail workflow requires IPv4 with a CIDR prefix, such as 10.0.0.20/24."
        exit 1
    }
    case "$autostart" in
        yes|no)
            ;;
        *)
            emit_action_result false "Invalid autostart preference." "Choose yes or no."
            exit 1
            ;;
    esac
    valid_jail_type "$jail_type" || {
        emit_action_result false "Invalid jail type." "Choose thick or thin."
        exit 1
    }
    valid_outbound_policy "$outbound_policy" || {
        emit_action_result false "Invalid outbound policy." "Choose Internet only, LAN + Internet, or No outbound."
        exit 1
    }
    [ "$confirmation" = "$name" ] || {
        emit_action_result false "Jail confirmation did not match." "Return to the review step and confirm the jail name."
        exit 1
    }
    command -v bastille >/dev/null 2>&1 || {
        emit_action_result false "Bastille is unavailable." "Install and configure Bastille before creating a jail."
        exit 1
    }
    bastille_storage_ready || {
        emit_action_result false "Bastille storage is not set up." "Run bastille setup before creating a jail."
        exit 1
    }
    if ! release_output="$(run_bastille_read list release 2>/dev/null)"; then
        emit_action_result false "Bastille setup is not ready." "Run bastille setup and make sure privileged inventory reads work."
        exit 1
    fi
    if ! printf '%s\n' "$release_output" | release_is_bootstrapped "$release"; then
        emit_action_result false "The selected release is not bootstrapped." "Bootstrap ${release} before creating the jail."
        exit 1
    fi
    collect_jail_conflicts "$name" "$address"
    if [ "$conflict_name_available" != true ]; then
        emit_action_result false "The jail name is already in use." "$name"
        exit 1
    fi
    if [ "$conflict_address_available" != true ]; then
        emit_action_result false "The jail address is already in use." "$address"
        exit 1
    fi
    if ! address_route_available "$address"; then
        emit_action_result false "The jail address overlaps an active host route or interface." "$address"
        exit 1
    fi
    if ! bastille_network_ready; then
        emit_action_result false "Bastille jail networking is not ready." "Configure the Bastille loopback and BSDRunner PF jail rules first."
        exit 1
    fi
    resolver_source="$(jail_resolver_source_value 2>/dev/null || true)"
    if [ -z "$resolver_source" ]; then
        emit_action_result false "No jail-safe DNS resolver was detected." "Connect the host to a configured network, then review the creation plan again."
        exit 1
    fi

    set -- bastille create
    if [ "$jail_type" = "thick" ]; then
        set -- "$@" --thick
    fi
    if [ "$autostart" = "no" ]; then
        set -- "$@" --no-boot
    fi
    set -- "$@" "$name" "$release" "$address"
    if output="$(run_privileged "$@" 2>&1)"; then
        create_ok=true
    else
        create_ok=false
    fi

    if [ "$create_ok" != true ]; then
        write_last_result "error" "Unable to create ${name}."
        emit_action_result false "Unable to create ${name}." "$output"
        exit 1
    fi

    dns_ok=false
    policy_ok=false
    dns_output=""
    policy_output=""
    if dns_output="$(run_privileged bastille cp "$name" "$resolver_source" /etc/resolv.conf 2>&1)"; then
        dns_ok=true
    fi
    if policy_output="$(apply_outbound_policy "$name" "$address" "$outbound_policy" 2>&1)"; then
        policy_ok=true
    fi

    if [ "$dns_ok" = true ] && [ "$policy_ok" = true ]; then
        write_last_result "success" "Created ${name}."
        emit_action_result true "Created ${name}." "$output
Configured jail DNS from ${resolver_source}.
$dns_output
Applied ${outbound_policy} outbound policy.
$policy_output"
    elif [ "$dns_ok" != true ] && [ "$policy_ok" = true ]; then
        write_last_result "warning" "Created ${name}, but DNS setup needs attention."
        emit_action_result true "Created ${name}, but DNS setup needs attention." "$output
The jail exists, but BSDRunner could not copy ${resolver_source} to /etc/resolv.conf.
$dns_output
$policy_output"
    elif [ "$dns_ok" = true ]; then
        write_last_result "warning" "Created ${name}, but its outbound policy needs attention."
        emit_action_result true "Created ${name}, but its outbound policy needs attention." "$output
Configured jail DNS from ${resolver_source}.
$dns_output
The jail exists, but BSDRunner could not apply the ${outbound_policy} outbound policy.
$policy_output"
    else
        write_last_result "warning" "Created ${name}, but post-create setup needs attention."
        emit_action_result true "Created ${name}, but post-create setup needs attention." "$output
The jail exists, but BSDRunner could not configure DNS or apply the outbound policy.
$dns_output
$policy_output"
    fi
}

valid_pool_name() {
    case "${1:-}" in
        ''|-*|*[!A-Za-z0-9_.:-]*) return 1 ;;
        *) return 0 ;;
    esac
}

valid_blackship_preset() {
    case "${1:-}" in
        blank|nginx|postgres|ollama) return 0 ;;
        *) return 1 ;;
    esac
}

host_physical_memory() {
    if [ "$test_mode" = 1 ] && [ -n "${BSDRUNNER_JAILS_TEST_PHYSMEM:-}" ]; then
        printf '%s\n' "$BSDRUNNER_JAILS_TEST_PHYSMEM"
    else
        sysctl -n hw.physmem 2>/dev/null || printf '0\n'
    fi
}

host_cpu_count() {
    if [ "$test_mode" = 1 ] && [ -n "${BSDRUNNER_JAILS_TEST_NCPU:-}" ]; then
        printf '%s\n' "$BSDRUNNER_JAILS_TEST_NCPU"
    else
        sysctl -n hw.ncpu 2>/dev/null || printf '1\n'
    fi
}

blackship_network_values() {
    proposed="${1:-}"
    printf '%s\n' "$proposed" | awk -F '[./]' '
        NF == 5 && $5 == 24 {
            for (i = 1; i <= 4; i++)
                if ($i !~ /^[0-9]+$/ || $i < 0 || $i > 255) exit 1
            if ($4 < 2 || $4 > 254) exit 1
            printf "%d.%d.%d.0/24|%d.%d.%d.1|%d.%d.%d.%d\n", $1,$2,$3,$1,$2,$3,$1,$2,$3,$4
            exit 0
        }
        { exit 1 }
    '
}

blackship_manifest_file_has_name() {
    manifest_file="$1"
    requested="$2"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" '
        /^\[\[jails\]\][[:space:]]*$/ { awaiting_name = 1; next }
        awaiting_name && /^\[/ { awaiting_name = 0 }
        awaiting_name && /^[[:space:]]*name[[:space:]]*=/ {
            value = $0
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            if (value == requested) found = 1
            awaiting_name = 0
        }
        END { exit found ? 0 : 1 }
    ' "$manifest_file"
}

blackship_write_jail_fragment() {
    source_manifest="$1"
    requested="$2"
    destination="$3"
    awk -v requested="$requested" '
        function setting(line, value) {
            value = line
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            return value
        }
        function flush(i) {
            if (jail_name == requested)
                for (i = 1; i <= buffered; i++) print buffer[i]
            delete buffer
            buffered = 0
            jail_name = ""
        }
        /^\[\[jails\]\][[:space:]]*$/ {
            flush()
            in_jail = 1
            buffer[++buffered] = $0
            next
        }
        in_jail {
            buffer[++buffered] = $0
            if (jail_name == "" && /^[[:space:]]*name[[:space:]]*=/)
                jail_name = setting($0)
        }
        END { flush() }
    ' "$source_manifest" >"$destination"
}

blackship_manifest_jail_names() {
    manifest_file="$1"
    [ -r "$manifest_file" ] || return 1
    awk '
        /^\[\[jails\]\][[:space:]]*$/ { awaiting_name = 1; next }
        awaiting_name && /^\[/ { awaiting_name = 0 }
        awaiting_name && /^[[:space:]]*name[[:space:]]*=/ {
            value = $0
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            print value
            awaiting_name = 0
        }
    ' "$manifest_file"
}

blackship_all_jail_names() {
    blackship_manifest_jail_names "$blackship_manifest" 2>/dev/null || true
    for manifest_file in $(blackship_fragment_paths); do
        blackship_manifest_jail_names "$manifest_file" 2>/dev/null || true
    done
}

blackship_jail_manifest_path() {
    requested="$1"
    fragment_path="$blackship_manifest_dir/$requested.toml"
    if [ -r "$fragment_path" ] && blackship_manifest_file_has_name "$fragment_path" "$requested"; then
        printf '%s\n' "$fragment_path"
        return 0
    fi
    if blackship_manifest_file_has_name "$blackship_manifest" "$requested"; then
        printf '%s\n' "$blackship_manifest"
        return 0
    fi
    return 1
}

blackship_manifest_missing_jails() {
    candidate="$1"
    missing=""
    for existing_name in $(blackship_all_jail_names); do
        if ! blackship_manifest_file_has_name "$candidate" "$existing_name"; then
            missing="${missing}${missing:+, }${existing_name}"
        fi
    done
    printf '%s\n' "$missing"
}

blackship_manifest_has_name() {
    requested="$1"
    blackship_jail_manifest_path "$requested" >/dev/null 2>&1
}

blackship_manifest_revision() {
    requested="${1:-}"
    manifest_file="$blackship_manifest"
    if [ -n "$requested" ]; then
        manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    fi
    [ -r "$manifest_file" ] || return 1
    cksum "$manifest_file" | awk '{ print $1 ":" $2 }'
}

blackship_manifest_revision_matches() {
    expected="$1"
    requested="${2:-}"
    case "$expected" in
        *[!0-9:]*|:*|*:|*:*:*) return 1 ;;
    esac
    [ "$expected" = "$(blackship_manifest_revision "$requested" 2>/dev/null || true)" ]
}

blackship_read_manifest_candidate() {
    destination="$1"
    command -v "$jq_command" >/dev/null 2>&1 || return 1
    request=""
    IFS= read -r request || return 1
    printf '%s\n' "$request" | "$jq_command" -er '.content | select(type == "string")' >"$destination" 2>/dev/null || return 1
    size="$(wc -c <"$destination" | tr -d '[:space:]')"
    [ "$size" -gt 0 ] 2>/dev/null && [ "$size" -le 1048576 ] 2>/dev/null
}

blackship_manifest_entry_values() {
    requested="$1"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" '
        function value(line) {
            sub(/^[^=]*=[[:space:]]*"/, "", line)
            sub(/"[[:space:]]*$/, "", line)
            return line
        }
        function emit() {
            if (!emitted && name == requested) {
                print release "|" address "|" build "|" tags
                emitted = 1
            }
        }
        /^\[\[jails\]\]/ {
            emit()
            in_jail = 1
            name = release = address = build = tags = ""
            next
        }
        in_jail && name == "" && /^[[:space:]]*name[[:space:]]*=/ { name = value($0); next }
        in_jail && release == "" && /^[[:space:]]*release[[:space:]]*=/ { release = value($0); next }
        in_jail && build == "" && /^[[:space:]]*build[[:space:]]*=/ { build = value($0); next }
        in_jail && address == "" && /^[[:space:]]*ip_cidr[[:space:]]*=/ { address = value($0); next }
        in_jail && tags == "" && /^[[:space:]]*tags[[:space:]]*=/ { tags = $0; next }
        END { emit() }
    ' "$manifest_file"
}

blackship_manifest_entry_matches() {
    requested="$1"
    preset="$2"
    release="$3"
    address="$4"
    expected_context="$blackship_context_dir/$requested"
    values="$(blackship_manifest_entry_values "$requested" 2>/dev/null || true)"
    [ -n "$values" ] || return 1
    old_ifs="$IFS"
    IFS='|'
    set -- $values
    IFS="$old_ifs"
    [ "${1:-}" = "$release" ] && [ "${2:-}" = "$address" ] && [ "${3:-}" = "$expected_context" ] || return 1
    printf '%s\n' "${4:-}" | grep -F '"bsdrunner"' >/dev/null 2>&1 &&
        printf '%s\n' "${4:-}" | grep -F '"'"$preset"'"' >/dev/null 2>&1
}

blackship_remove_optional_resources() {
    requested="$1"
    candidate="$2"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" '
        function setting(line) {
            sub(/^[^=]*=[[:space:]]*"/, "", line)
            sub(/"[[:space:]]*$/, "", line)
            return line
        }
        /^\[\[jails\]\]/ {
            current_name = ""
            target = 0
            skipping = 0
            print
            next
        }
        current_name == "" && /^[[:space:]]*name[[:space:]]*=/ {
            current_name = setting($0)
            target = current_name == requested
            print
            next
        }
        target && /^\[jails\.resources\][[:space:]]*$/ {
            skipping = 1
            next
        }
        skipping && /^\[/ { skipping = 0 }
        !skipping { print }
    ' "$manifest_file" >"$candidate"
}

blackship_manifest_subnet() {
    [ -r "$blackship_manifest" ] || return 1
    awk -v requested="$blackship_network_name" '
        /^\[\[networks\]\]/ { selected = 0 }
        /^[[:space:]]*name[[:space:]]*=/ {
            value = $0; sub(/^[^=]*=[[:space:]]*"/, "", value); sub(/"[[:space:]]*$/, "", value)
            selected = value == requested
        }
        selected && /^[[:space:]]*subnet[[:space:]]*=/ {
            value = $0; sub(/^[^=]*=[[:space:]]*"/, "", value); sub(/"[[:space:]]*$/, "", value)
            print value; exit
        }
    ' "$blackship_manifest"
}

blackship_recommended_address() {
    subnet="$(blackship_manifest_subnet 2>/dev/null || true)"
    [ -n "$subnet" ] || return 1
    prefix="$(printf '%s\n' "${subnet%%/*}" | awk -F '.' 'NF == 4 { printf "%s.%s.%s", $1, $2, $3 }')"
    [ -n "$prefix" ] || return 1
    set -- "$blackship_manifest"
    for manifest_file in $(blackship_fragment_paths); do
        set -- "$@" "$manifest_file"
    done
    awk -v prefix="$prefix" '
        /^[[:space:]]*ip_cidr[[:space:]]*=/ {
            value = $0; sub(/^[^=]*=[[:space:]]*"/, "", value); sub(/"[[:space:]]*$/, "", value); sub(/\/.*/, "", value)
            split(value, parts, "."); if (parts[1] "." parts[2] "." parts[3] == prefix) used[parts[4]] = 1
        }
        END {
            for (host = 20; host <= 254; host++)
                if (!used[host]) { printf "%s.%d/24\n", prefix, host; exit 0 }
            exit 1
        }
    ' "$@"
}

blackship_address_available() {
    requested="${1%%/*}"
    set -- "$blackship_manifest"
    for manifest_file in $(blackship_fragment_paths); do
        set -- "$@" "$manifest_file"
    done
    ! awk -v requested="$requested" '
        /^[[:space:]]*ip_cidr[[:space:]]*=/ {
            value = $0; sub(/^[^=]*=[[:space:]]*"/, "", value); sub(/"[[:space:]]*$/, "", value); sub(/\/.*/, "", value)
            if (value == requested) found = 1
        }
        END { exit found ? 0 : 1 }
    ' "$@"
}

blackship_address_in_network() {
    requested_address="${1%%/*}"
    managed_subnet="$(blackship_manifest_subnet 2>/dev/null || true)"
    [ -n "$managed_subnet" ] || return 1
    printf '%s|%s\n' "$requested_address" "${managed_subnet%%/*}" | awk -F '[|.]' '
        NF == 8 && $1 == $5 && $2 == $6 && $3 == $7 && $4 >= 2 && $4 <= 254 { ok = 1 }
        END { exit ok ? 0 : 1 }
    '
}

blackship_project_manifest() {
    pool="$1"
    subnet="$2"
    gateway="$3"
    cat <<EOF
# BSDRunner managed Blackship manifest. Edit through BSDRunner Jails.
[config]
project = "$blackship_project"
data_dir = "$blackship_data_dir"
releases_dir = "$blackship_data_dir/releases"
cache_dir = "$blackship_data_dir/cache"
zfs_enabled = true
zpool = "$pool"
dataset = "bsdrunner/blackship"

[[networks]]
name = "$blackship_network_name"
subnet = "$subnet"
gateway = "$gateway"
EOF
}

blackship_check_candidate() {
    candidate="$1"
    candidate_target="${2:-$blackship_manifest}"
    blackship_run_with_candidate "$candidate_target" "$candidate" --format json check >/dev/null 2>&1
}

install_managed_file() {
    source_file="$1"
    target_file="$2"
    target_dir="${target_file%/*}"
    run_privileged install -d -m 0755 "$target_dir"
    run_privileged install -m 0644 "$source_file" "$target_file"
}

do_blackship_manifest_split() {
    confirmation="${1:-}"
    [ "$confirmation" = split ] || {
        emit_action_result false "Manifest split confirmation did not match." "Type split exactly."
        exit 1
    }
    [ -r "$blackship_manifest" ] || {
        emit_action_result false "The Blackship project manifest is unavailable." "$blackship_manifest"
        exit 1
    }
    if ! grep -q '^\[\[jails\]\][[:space:]]*$' "$blackship_manifest"; then
        emit_action_result true "The Blackship manifest is already split." "Project: $blackship_manifest\nJails: $blackship_manifest_dir"
        return
    fi
    if [ -d "$blackship_manifest_dir" ] && [ -n "$(blackship_fragment_paths)" ]; then
        emit_action_result false "BSDRunner found a mixed Blackship manifest layout." "The project file still contains jails while $blackship_manifest_dir already contains fragments. Resolve the duplicate definitions before retrying."
        exit 1
    fi

    split_root="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-blackship-split.XXXXXX")"
    split_project="$split_root/blackship.toml"
    split_fragments="$split_root/blackship.d"
    backup="$split_root/blackship.backup.toml"
    mkdir -p "$split_fragments"
    cp "$blackship_manifest" "$backup"
    awk '/^\[\[jails\]\][[:space:]]*$/ { exit } { print }' "$blackship_manifest" >"$split_project"

    jail_count=0
    for jail_name in $(blackship_manifest_jail_names "$blackship_manifest"); do
        valid_name "$jail_name" || {
            rm -rf "$split_root"
            emit_action_result false "The managed manifest contains an unsafe jail name." "$jail_name"
            exit 1
        }
        fragment="$split_fragments/$jail_name.toml"
        blackship_write_jail_fragment "$blackship_manifest" "$jail_name" "$fragment"
        blackship_manifest_file_has_name "$fragment" "$jail_name" || {
            rm -rf "$split_root"
            emit_action_result false "BSDRunner could not isolate a jail manifest." "$jail_name"
            exit 1
        }
        jail_count="$((jail_count + 1))"
    done
    [ "$jail_count" -gt 0 ] || {
        rm -rf "$split_root"
        emit_action_result false "The managed manifest did not contain any named jails." "Nothing was changed."
        exit 1
    }
    if ! validation_output="$(blackship_run_manifest_set "$split_project" "$split_fragments" --format json check 2>&1)"; then
        rm -rf "$split_root"
        emit_action_result false "Blackship rejected the split manifest set." "$validation_output"
        exit 1
    fi

    if ! run_privileged install -d -m 0755 "$blackship_manifest_dir"; then
        rm -rf "$split_root"
        emit_action_result false "Unable to create the jail manifest directory." "Privilege escalation was denied; the original manifest is unchanged."
        exit 1
    fi
    installed_fragments=""
    for fragment in "$split_fragments"/*.toml; do
        target="$blackship_manifest_dir/${fragment##*/}"
        if ! run_privileged install -m 0644 "$fragment" "$target"; then
            for installed in $installed_fragments; do
                run_privileged rm -f -- "$installed" >/dev/null 2>&1 || true
            done
            rm -rf "$split_root"
            emit_action_result false "Unable to install the jail manifest fragments." "The original project manifest is unchanged."
            exit 1
        fi
        installed_fragments="${installed_fragments}${installed_fragments:+ }${target}"
    done
    if ! install_managed_file "$split_project" "$blackship_manifest"; then
        for installed in $installed_fragments; do
            run_privileged rm -f -- "$installed" >/dev/null 2>&1 || true
        done
        rm -rf "$split_root"
        emit_action_result false "Unable to install the shared project manifest." "The original monolithic manifest was retained."
        exit 1
    fi
    if ! validation_output="$(blackship_run --format json check 2>&1)"; then
        install_managed_file "$backup" "$blackship_manifest" >/dev/null 2>&1 || true
        for installed in $installed_fragments; do
            run_privileged rm -f -- "$installed" >/dev/null 2>&1 || true
        done
        rm -rf "$split_root"
        emit_action_result false "The installed split manifest set failed validation." "BSDRunner restored the original monolithic manifest.\n$validation_output"
        exit 1
    fi
    rm -rf "$split_root"
    write_last_result success "Split the Blackship manifest by jail."
    emit_action_result true "Split the Blackship manifest by jail." "Project: $blackship_manifest\nJails: $blackship_manifest_dir\nFragments: $jail_count"
}

do_blackship_install_preview() {
    blackship_status_values
    supported=false
    [ "$(uname -s 2>/dev/null || true)" = "FreeBSD" ] && [ "$(uname -m 2>/dev/null || true)" = "amd64" ] && supported=true
    printf '{"ok":true,"mutates":false,"supported":%s,"installed":%s,"compatible":%s,"installed_version":"%s","version":"%s","url":"%s","sha256":"%s"}\n' \
        "$supported" "$blackship_available" "$blackship_compatible" \
        "$(printf '%s' "$blackship_version" | json_escape)" "$blackship_release_version" \
        "$blackship_release_url" "$blackship_release_sha256"
}

do_blackship_install() {
    confirmation="${1:-}"
    [ "$confirmation" = "$blackship_release_version" ] || {
        emit_action_result false "Blackship installation confirmation did not match." "Type ${blackship_release_version} exactly."
        exit 1
    }
    [ "$(uname -s 2>/dev/null || true)" = "FreeBSD" ] && [ "$(uname -m 2>/dev/null || true)" = "amd64" ] || {
        emit_action_result false "This Blackship build requires FreeBSD amd64." "No binary was installed."
        exit 1
    }
    blackship_status_values
    if [ "$blackship_compatible" = true ]; then
        emit_action_result true "Blackship ${blackship_version} is already compatible." "No downgrade was performed."
        return
    fi

    install_tmp="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-blackship.XXXXXX")"
    trap 'rm -rf "$install_tmp"' EXIT HUP INT TERM
    archive="$install_tmp/blackship.tar.gz"
    if [ -n "${BSDRUNNER_BLACKSHIP_INSTALL_ARCHIVE:-}" ]; then
        cp "$BSDRUNNER_BLACKSHIP_INSTALL_ARCHIVE" "$archive"
    elif command -v fetch >/dev/null 2>&1; then
        fetch -q -o "$archive" "$blackship_release_url"
    elif command -v curl >/dev/null 2>&1; then
        curl -fL -o "$archive" "$blackship_release_url"
    else
        emit_action_result false "No HTTPS download tool is available." "Install fetch or curl."
        exit 1
    fi
    actual_sha="$(sha256 -q "$archive" 2>/dev/null || true)"
    [ "$actual_sha" = "$blackship_release_sha256" ] || {
        emit_action_result false "Blackship checksum verification failed." "Expected ${blackship_release_sha256}; received ${actual_sha:-unknown}."
        exit 1
    }
    [ "$(tar -tzf "$archive" 2>/dev/null)" = "blackship" ] || {
        emit_action_result false "The Blackship archive layout is unexpected." "Only a single blackship binary is accepted."
        exit 1
    }
    tar -xzf "$archive" -C "$install_tmp" blackship
    chmod 0755 "$install_tmp/blackship"
    capability_output="$("$install_tmp/blackship" --format json capabilities 2>/dev/null || true)"
    candidate_version="$(printf '%s\n' "$capability_output" | blackship_json_field blackship_version)"
    candidate_schema="$(printf '%s\n' "$capability_output" | blackship_json_number output_schema_version)"
    candidate_missing=""
    for operation in $blackship_required_operations; do
        if ! blackship_operation_supported "$capability_output" "$operation"; then
            candidate_missing="${candidate_missing}${candidate_missing:+, }${operation}"
        fi
    done
    [ "$candidate_schema" = "1" ] && version_at_least "$candidate_version" "$blackship_min_version" && [ -z "$candidate_missing" ] || {
        emit_action_result false "The downloaded Blackship binary is incompatible." "Version ${candidate_version:-unknown}, schema ${candidate_schema:-unknown}, missing operations: ${candidate_missing:-none}."
        exit 1
    }
    if ! run_privileged install -m 0755 "$install_tmp/blackship" /usr/local/bin/blackship; then
        emit_action_result false "Privilege escalation was denied." "The verified Blackship binary was not installed."
        exit 1
    fi
    rm -rf "$install_tmp"
    trap - EXIT HUP INT TERM
    write_last_result success "Installed Blackship ${candidate_version}."
    emit_action_result true "Installed Blackship ${candidate_version}." "The official binary matched the pinned SHA-256 checksum."
}

do_blackship_project_preview() {
    pool="${1:-}"
    address="${2:-10.0.1.10/24}"
    valid_pool_name "$pool" || {
        emit_action_result false "Invalid ZFS pool." "$pool"
        exit 1
    }
    network_values="$(blackship_network_values "$address" 2>/dev/null || true)"
    [ -n "$network_values" ] || {
        emit_action_result false "Invalid Blackship network address." "Use an IPv4 /24 address such as 10.0.1.10/24."
        exit 1
    }
    subnet="${network_values%%|*}"
    remainder="${network_values#*|}"
    gateway="${remainder%%|*}"
    blackship_status_values
    ready=false
    [ "$blackship_compatible" = true ] && address_route_available "$address" && ready=true
    printf '{"ok":true,"mutates":false,"ready":%s,"pool":"%s","address":"%s","network":{"name":"%s","subnet":"%s","gateway":"%s","bridge":"%s"},"manifest":"%s","commands":["install managed Blackship manifest","blackship network create %s --subnet %s --gateway %s --bridge %s","apply BSDRunner PF NAT and Blackship anchors"]}\n' \
        "$ready" "$(printf '%s' "$pool" | json_escape)" "$(printf '%s' "$address" | json_escape)" \
        "$blackship_network_name" "$subnet" "$gateway" "$blackship_bridge" \
        "$(printf '%s' "$blackship_manifest" | json_escape)" "$blackship_network_name" "$subnet" "$gateway" "$blackship_bridge"
}

do_blackship_project_setup() {
    pool="${1:-}"
    address="${2:-}"
    confirmation="${3:-}"
    [ "$confirmation" = "$pool" ] || {
        emit_action_result false "Blackship project confirmation did not match." "Type the selected ZFS pool exactly."
        exit 1
    }
    valid_pool_name "$pool" || { emit_action_result false "Invalid ZFS pool." "$pool"; exit 1; }
    zfs_pool_exists "$pool" || { emit_action_result false "The selected ZFS pool is unavailable." "$pool"; exit 1; }
    address_route_available "$address" || { emit_action_result false "The Blackship network overlaps an active host route." "$address"; exit 1; }
    network_values="$(blackship_network_values "$address" 2>/dev/null || true)"
    [ -n "$network_values" ] || { emit_action_result false "Invalid Blackship network address." "$address"; exit 1; }
    subnet="${network_values%%|*}"
    remainder="${network_values#*|}"
    gateway="${remainder%%|*}"
    blackship_status_values
    [ "$blackship_compatible" = true ] || { emit_action_result false "Blackship 0.6.2 or newer is required." "Install Blackship first."; exit 1; }
    if [ -r "$blackship_manifest" ] && grep -q '^\[\[jails\]\]' "$blackship_manifest"; then
        emit_action_result false "The BSDRunner Blackship project already contains jails." "Project setup will not replace a populated managed manifest."
        exit 1
    fi

    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-manifest.XXXXXX")"
    blackship_project_manifest "$pool" "$subnet" "$gateway" >"$candidate"
    blackship_check_candidate "$candidate" || { rm -f "$candidate"; emit_action_result false "Blackship rejected the managed project." "No manifest was installed."; exit 1; }
    if ! install_managed_file "$candidate" "$blackship_manifest"; then
        rm -f "$candidate"
        emit_action_result false "Privilege escalation was denied." "The validated Blackship manifest was not installed."
        exit 1
    fi
    rm -f "$candidate"
    if ! blackship_sync_autostart_service; then
        emit_action_result false "The Blackship project exists, but boot-service setup was denied." "The validated manifest was retained; retry setup after checking privileges."
        exit 1
    fi

    network_output="$(blackship_read_json network list 2>/dev/null || true)"
    if ! printf '%s\n' "$network_output" | grep -q "\"name\"[[:space:]]*:[[:space:]]*\"$blackship_network_name\""; then
        blackship_run_privileged --non-interactive network create "$blackship_network_name" --subnet "$subnet" --gateway "$gateway" --bridge "$blackship_bridge" >/dev/null
    fi
    external_interface="$(default_interface_value 2>/dev/null || true)"
    [ -n "$external_interface" ] || { emit_action_result false "The Blackship project exists, but no default network interface was found." "Configure networking and retry PF setup."; exit 1; }
    pf_output="$(sh "$pf_backend" blackship-network "$subnet" "$external_interface" 2>&1)" || {
        emit_action_result false "The Blackship project exists, but PF setup failed." "$pf_output"
        exit 1
    }
    write_last_result success "Configured the BSDRunner Blackship project."
    emit_action_result true "Configured Blackship storage and private networking." "$pf_output"
}

blackship_postgres_package() {
    if [ "$test_mode" = "1" ]; then
        printf 'postgresql18-server|18\n'
        return
    fi
    for major in 18 17; do
        package="postgresql${major}-server"
        if pkg rquery -r FreeBSD-ports '%n' "$package" 2>/dev/null | grep -Fx "$package" >/dev/null; then
            printf '%s|%s\n' "$package" "$major"
            return
        fi
    done
    return 1
}

blackship_preset_metadata() {
    preset="$1"
    case "$preset" in
        blank) printf 'Blank FreeBSD jail|None|none|A clean FreeBSD userland for learning or custom work.\n' ;;
        nginx) printf 'nginx web server|nginx-lite|80/tcp|A small private web server with a welcome page.\n' ;;
        postgres) printf 'PostgreSQL database|postgresql18-server|5432/tcp|A private appdb database with generated credentials.\n' ;;
        ollama) printf 'Ollama local AI|ollama|11434/tcp|Experimental amd64 CPU service; models are not downloaded automatically.\n' ;;
    esac
}

do_blackship_preset_preview() {
    preset="${1:-}"
    name="${2:-}"
    release="${3:-}"
    address="${4:-}"
    autostart="${5:-no}"
    outbound_policy="${6:-internet-only}"
    valid_blackship_preset "$preset" || { emit_action_result false "Unknown jail starter." "$preset"; exit 1; }
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    valid_release "$release" || { emit_action_result false "Invalid FreeBSD release." "$release"; exit 1; }
    valid_jail_ipv4 "$address" || { emit_action_result false "Invalid jail address." "$address"; exit 1; }
    [ "$autostart" = yes ] || [ "$autostart" = no ] || { emit_action_result false "Invalid autostart choice." "$autostart"; exit 1; }
    valid_outbound_policy "$outbound_policy" || { emit_action_result false "Invalid outbound policy." "$outbound_policy"; exit 1; }
    ready=true
    notes=""
    if [ -n "$fixture_file" ]; then
        notes="Demo preview only; creation remains disabled."
    else
        blackship_status_values
        [ "$blackship_compatible" = true ] || { ready=false; notes="Blackship 0.6.2 or newer is required."; }
        [ -r "$blackship_manifest" ] || { ready=false; notes="${notes}${notes:+ }Configure Blackship storage and networking first."; }
        if blackship_manifest_has_name "$name"; then ready=false; notes="${notes}${notes:+ }The jail name is already in use."; fi
        collect_jail_conflicts "$name" "$address"
        [ "$conflict_name_available" = true ] || { ready=false; notes="${notes}${notes:+ }The jail name is already used by an external or legacy jail."; }
        [ "$conflict_address_available" = true ] || { ready=false; notes="${notes}${notes:+ }The address is already used by an external or legacy jail."; }
        blackship_address_in_network "$address" || { ready=false; notes="${notes}${notes:+ }The address is outside the managed private network."; }
        blackship_address_available "$address" || { ready=false; notes="${notes}${notes:+ }The address is already assigned to another managed jail."; }
        host_release="$(host_release_value | awk 'NF { print; exit }')"
        release_is_host_compatible "$host_release" "$release" || { ready=false; notes="${notes}${notes:+ }The selected release is newer than the host."; }
        if [ "$preset" = ollama ]; then
            blackship_rctl_enabled || { ready=false; notes="${notes}${notes:+ }Ollama requires RCTL for its mandatory memory limit. Enable kern.racct.enable=1 in /boot/loader.conf and reboot before creating it."; }
            physical="$(host_physical_memory)"
            [ "$physical" -ge 8589934592 ] 2>/dev/null || { ready=false; notes="${notes}${notes:+ }Ollama requires at least 8 GiB of host RAM."; }
            [ "$(uname -m 2>/dev/null || true)" = amd64 ] || { ready=false; notes="${notes}${notes:+ }The Ollama starter supports amd64 only."; }
            if [ "$test_mode" != 1 ]; then
                storage_probe="$blackship_data_dir"
                [ -d "$storage_probe" ] || storage_probe="${blackship_data_dir%/*}"
                available_kb="$(df -Pk "$storage_probe" 2>/dev/null | awk 'NR == 2 { print $4; exit }')"
                [ "${available_kb:-0}" -ge 20971520 ] 2>/dev/null || { ready=false; notes="${notes}${notes:+ }Ollama requires at least 20 GiB of free storage before model downloads."; }
            fi
        fi
    fi
    metadata="$(blackship_preset_metadata "$preset")"
    label="${metadata%%|*}"; metadata="${metadata#*|}"; package="${metadata%%|*}"; metadata="${metadata#*|}"; port="${metadata%%|*}"; description="${metadata#*|}"
    if [ "$preset" = postgres ] && [ -z "$fixture_file" ]; then
        postgres_value="$(blackship_postgres_package 2>/dev/null || true)"
        if [ -n "$postgres_value" ]; then
            package="${postgres_value%%|*}"
        else
            ready=false
            notes="${notes}${notes:+ }Neither postgresql18-server nor postgresql17-server is available from the configured repository."
        fi
    fi
    if [ "$ready" = true ] && [ -z "$fixture_file" ]; then
        preview_context="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-preset-preview.XXXXXX")"
        preview_candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-preview.XXXXXX")"
        preview_valid=true
        preview_failure=""
        network_values="$(blackship_network_values "$address")"
        preview_subnet="${network_values%%|*}"
        if ! render_blackship_context "$preset" "$release" "$preview_subnet" "$preview_context"; then
            preview_valid=false
            preview_failure="BSDRunner could not render the generated Jailfile."
        fi
        if [ "$preview_valid" = true ]; then
            if ! preview_output="$(blackship template validate "$preview_context/Jailfile" 2>&1)"; then
                preview_valid=false
                preview_failure="Jailfile validation failed: ${preview_output}"
            fi
        fi
        if [ "$preview_valid" = true ]; then
            : >"$preview_candidate"
            append_blackship_jail "$preview_candidate" "$preset" "$name" "$release" "$address" "$preview_context" "$autostart"
            if ! preview_output="$(blackship_run_with_added_candidate "$preview_candidate" --format json check 2>&1)"; then
                preview_valid=false
                preview_failure="Manifest validation failed: ${preview_output}"
            fi
        fi
        if [ "$preview_valid" = true ]; then
            if ! preview_output="$(blackship_armada_run_with_added_candidate "$preview_candidate" up "$name" --dry-run 2>&1)"; then
                preview_valid=false
                preview_failure="Blackship dry-run failed: ${preview_output}"
            fi
        fi
        rm -rf "$preview_context"
        rm -f "$preview_candidate"
        if [ "$preview_valid" != true ]; then
            ready=false
            notes="${notes}${notes:+ }${preview_failure:-Blackship rejected the generated manifest, Jailfile, or dry-run plan.}"
        fi
    fi
    requires_rctl=false
    [ "$preset" = ollama ] && requires_rctl=true
    rctl_enabled=false
    blackship_rctl_enabled && rctl_enabled=true
    printf '{"ok":true,"mutates":false,"backend":"blackship","ready":%s,"preset":"%s","label":"%s","description":"%s","inputs":{"name":"%s","release":"%s","address":"%s","autostart":"%s","outbound_policy":"%s"},"packages":["%s"],"ports":["%s"],"private_by_default":true,"requirements":{"rctl":%s,"rctl_enabled":%s},"notes":["%s"],"commands":["blackship template validate %s/Jailfile","blackship --config %s check","blackship --config %s --format json armada --file %s up %s --dry-run","blackship --config %s --format json armada --file %s up %s","bsdrunner-pf-backend.sh jail-policy %s %s %s RESOLVER"]}\n' \
        "$ready" "$preset" "$(printf '%s' "$label" | json_escape)" "$(printf '%s' "$description" | json_escape)" \
        "$(printf '%s' "$name" | json_escape)" "$release" "$address" "$autostart" "$outbound_policy" \
        "$(printf '%s' "$package" | json_escape)" "$port" "$requires_rctl" "$rctl_enabled" "$(printf '%s' "$notes" | json_escape)" \
        "$(printf '%s' "$blackship_context_dir/$name" | json_escape)" "$(printf '%s' "$blackship_manifest" | json_escape)" \
        "$(printf '%s' "$blackship_manifest" | json_escape)" "$(printf '%s' "$blackship_manifest" | json_escape)" "$name" \
        "$(printf '%s' "$blackship_manifest" | json_escape)" "$(printf '%s' "$blackship_manifest" | json_escape)" "$name" "$name" "${address%%/*}" "$outbound_policy"
}

render_blackship_context() {
    preset="$1"
    release="$2"
    subnet="$3"
    destination="$4"
    source="$blackship_preset_source/$preset"
    [ -r "$source/Jailfile" ] || return 1
    mkdir -p "$destination"
    postgres_package="postgresql18-server"
    postgres_major="18"
    if [ "$preset" = postgres ]; then
        postgres_value="$(blackship_postgres_package 2>/dev/null || true)"
        [ -n "$postgres_value" ] || return 1
        postgres_package="${postgres_value%%|*}"
        postgres_major="${postgres_value#*|}"
    fi
    sed -e "s|%%RELEASE%%|$release|g" \
        -e "s|%%POSTGRES_PACKAGE%%|$postgres_package|g" \
        -e "s|%%POSTGRES_MAJOR%%|$postgres_major|g" \
        -e "s|%%NETWORK_CIDR%%|$subnet|g" \
        "$source/Jailfile" >"$destination/Jailfile"
    for asset in "$source"/*; do
        [ -f "$asset" ] || continue
        [ "${asset##*/}" = Jailfile ] && continue
        [ "${asset##*/}" = manifest.toml ] && continue
        cp "$asset" "$destination/${asset##*/}"
    done
}

append_blackship_jail() {
    candidate="$1" preset="$2" name="$3" release="$4" address="$5" context="$6" autostart="$7"
    ip="${address%%/*}"
    tags="\"bsdrunner\", \"$preset\""
    [ "$autostart" = yes ] && tags="$tags, \"autostart\""
    cat >>"$candidate" <<EOF

[[jails]]
name = "$name"
release = "$release"
build = "$context"
hostname = "$name.local"
tags = [$tags]

[jails.network]
vnet = true
networks = ["$blackship_network_name"]
bridge = "$blackship_bridge"
ip_cidr = "$address"

[jails.network.dns]
nameservers = ["$(blackship_resolver_address_value 2>/dev/null || printf '1.1.1.1')"]
mode = "custom"
EOF
    preset_manifest="$blackship_preset_source/$preset/manifest.toml"
    if [ -r "$preset_manifest" ]; then
        printf '\n' >>"$candidate"
        cat "$preset_manifest" >>"$candidate"
    fi
    case "$preset" in
        nginx)
            cat >>"$candidate" <<'EOF'

[jails.healthcheck]
enabled = true
[[jails.healthcheck.checks]]
name = "nginx"
command = "service nginx onestatus"
target = "jail"
EOF
            ;;
        postgres)
            cat >>"$candidate" <<'EOF'

[jails.healthcheck]
enabled = true
[[jails.healthcheck.checks]]
name = "postgres"
command = "service postgresql onestatus"
target = "jail"
start_period = 30
EOF
            ;;
        ollama)
            physical="$(host_physical_memory)"
            [ "$physical" -gt 0 ] 2>/dev/null || physical=8589934592
            memory_mb="$((physical / 1024 / 1024 * 75 / 100))"
            [ "$memory_mb" -ge 4096 ] || memory_mb=4096
            cat >>"$candidate" <<EOF

[jails.resources]
memory = "${memory_mb}m"
cpu = "400"
maxproc = 512

[jails.healthcheck]
enabled = true
[[jails.healthcheck.checks]]
name = "ollama-api"
command = "fetch -qo /dev/null http://127.0.0.1:11434/api/tags"
target = "jail"
start_period = 120
EOF
            ;;
    esac
}

blackship_create_postgres_credentials() {
    name="$1"
    password="$(openssl rand -hex 18)"
    sql="SELECT 'CREATE ROLE app LOGIN' WHERE NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'app') \\gexec
ALTER ROLE app WITH LOGIN PASSWORD '${password}';
SELECT 'CREATE DATABASE appdb OWNER app' WHERE NOT EXISTS (SELECT FROM pg_catalog.pg_database WHERE datname = 'appdb') \\gexec
ALTER DATABASE appdb OWNER TO app;"
    if printf '%s\n' "$sql" | blackship_run_jail_privileged --non-interactive exec "$name" -- /usr/bin/su -l postgres -c '/usr/local/bin/psql postgres' >/dev/null 2>&1; then
        printf '%s\n' "$password"
        return 0
    fi
    return 1
}

blackship_finish_preset_setup() {
    name="$1"
    preset="$2"
    address="$3"
    outbound_policy="$4"
    build_output="$5"
    success_message="$6"
    policy_output="$(apply_outbound_policy "$name" "$address" "$outbound_policy" "$(blackship_resolver_address_value 2>/dev/null || true)" 2>&1 || true)"
    credentials=""
    credential_note=""
    if [ "$preset" = postgres ]; then
        credentials="$(blackship_create_postgres_credentials "$name" 2>/dev/null || true)"
        if [ -n "$credentials" ]; then
            credential_note="\nDatabase: appdb\nUser: app\nPassword (shown once): $credentials"
        else
            credential_note="\nPostgreSQL is running, but appdb credentials need attention. Use Reset database password."
        fi
    fi
    write_last_result success "$success_message"
    emit_action_result true "$success_message" "$build_output\n$policy_output$credential_note"
}

do_blackship_preset_retry() {
    preset="$1" name="$2" release="$3" address="$4" outbound_policy="$5"
    blackship_status_values
    [ "$blackship_compatible" = true ] || { emit_action_result false "Blackship is not ready." "Install Blackship 0.6.2 or newer first."; exit 1; }
    blackship_manifest_entry_matches "$name" "$preset" "$release" "$address" || {
        emit_action_result false "The existing jail cannot be safely retried." "Its release, address, starter tag, or managed context differs from this creation plan."
        exit 1
    }
    if [ "$preset" = ollama ] && ! blackship_rctl_enabled; then
        emit_action_result false "Ollama requires RCTL before creation." "Set kern.racct.enable=1 in /boot/loader.conf, reboot, then retry. No jail was started."
        exit 1
    fi
    if [ "$preset" = nginx ] || [ "$preset" = postgres ]; then
        manifest_file="$(blackship_jail_manifest_path "$name")"
        candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-retry.XXXXXX")"
        blackship_remove_optional_resources "$name" "$candidate"
        if ! cmp -s "$candidate" "$manifest_file"; then
            blackship_check_candidate "$candidate" "$manifest_file" || { rm -f "$candidate"; emit_action_result false "Blackship rejected the repaired manifest." "The existing manifest was left unchanged."; exit 1; }
            if ! install_managed_file "$candidate" "$manifest_file"; then
                rm -f "$candidate"
                emit_action_result false "Unable to repair the incomplete jail." "Privilege escalation was denied; the existing manifest was left unchanged."
                exit 1
            fi
        fi
        rm -f "$candidate"
    fi
    if ! build_output="$(blackship_armada_run_privileged up "$name" --build 2>&1)"; then
        write_last_result warning "Setup remains incomplete for ${name}."
        emit_action_result false "Setup remains incomplete for ${name}." "$build_output"
        exit 1
    fi
    blackship_finish_preset_setup "$name" "$preset" "$address" "$outbound_policy" "$build_output" "Completed setup for ${name}."
}

do_blackship_preset_create() {
    preset="${1:-}" name="${2:-}" release="${3:-}" address="${4:-}" autostart="${5:-no}" confirmation="${6:-}" outbound_policy="${7:-internet-only}"
    [ "$confirmation" = "$name" ] || { emit_action_result false "Jail confirmation did not match." "Type the jail name exactly."; exit 1; }
    if blackship_manifest_has_name "$name"; then
        do_blackship_preset_retry "$preset" "$name" "$release" "$address" "$outbound_policy"
        return
    fi
    preview="$(do_blackship_preset_preview "$preset" "$name" "$release" "$address" "$autostart" "$outbound_policy")"
    printf '%s\n' "$preview" | grep -q '"ready":true' || { emit_action_result false "The Blackship starter is not ready." "$preview"; exit 1; }
    network_values="$(blackship_network_values "$address")"; subnet="${network_values%%|*}"
    temp_context="$(mktemp -d "${TMPDIR:-/tmp}/bsdrunner-preset.XXXXXX")"
    render_blackship_context "$preset" "$release" "$subnet" "$temp_context" || { rm -rf "$temp_context"; emit_action_result false "Unable to render the jail starter." "$preset"; exit 1; }
    blackship template validate "$temp_context/Jailfile" >/dev/null 2>&1 || { rm -rf "$temp_context"; emit_action_result false "Blackship rejected the generated Jailfile." "$preset"; exit 1; }

    managed_context="$blackship_context_dir/$name"
    if ! run_privileged install -d -m 0755 "$managed_context"; then
        rm -rf "$temp_context"
        emit_action_result false "Privilege escalation was denied." "No manifest entry was added."
        exit 1
    fi
    for asset in "$temp_context"/*; do
        if ! run_privileged install -m 0644 "$asset" "$managed_context/${asset##*/}"; then
            rm -rf "$temp_context"
            emit_action_result false "Setup incomplete for ${name}." "The context directory was retained, but no manifest entry was added. Retry after checking privileges."
            exit 1
        fi
    done
    rm -rf "$temp_context"
    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-manifest.XXXXXX")"
    : >"$candidate"
    append_blackship_jail "$candidate" "$preset" "$name" "$release" "$address" "$managed_context" "$autostart"
    blackship_run_with_added_candidate "$candidate" --format json check >/dev/null 2>&1 || { rm -f "$candidate"; emit_action_result false "Blackship rejected the updated manifest." "The installed context was retained for diagnosis."; exit 1; }
    fragment_path="$blackship_manifest_dir/$name.toml"
    if ! install_managed_file "$candidate" "$fragment_path"; then
        rm -f "$candidate"
        emit_action_result false "Setup incomplete for ${name}." "The rendered context was retained, but privilege escalation denied the manifest update."
        exit 1
    fi
    rm -f "$candidate"
    blackship_sync_autostart_service || true

    if ! build_output="$(blackship_armada_run_privileged up "$name" 2>&1)"; then
        write_last_result warning "Added ${name}, but setup is incomplete."
        emit_action_result false "Setup incomplete for ${name}." "The manifest entry and completed work were retained. Retry creation or open a console after starting the jail.\n$build_output"
        exit 1
    fi
    blackship_finish_preset_setup "$name" "$preset" "$address" "$outbound_policy" "$build_output" "Created ${name} with Blackship."
}

do_blackship_postgres_reset() {
    name="${1:-}" confirmation="${2:-}"
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    [ "$confirmation" = "$name" ] || { emit_action_result false "Database confirmation did not match." "Type the jail name exactly."; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    if password="$(blackship_create_postgres_credentials "$name")"; then
        emit_action_result true "Reset the app database password." "Database: appdb\nUser: app\nPassword (shown once): $password"
    else
        emit_action_result false "Unable to reset the app database password." "Confirm that this is a running PostgreSQL starter jail."
        exit 1
    fi
}

blackship_sync_autostart_service() {
    enabled=no
    set -- "$blackship_manifest"
    for manifest_file in $(blackship_fragment_paths); do
        set -- "$@" "$manifest_file"
    done
    if awk '
        /^[[:space:]]*tags[[:space:]]*=/ && /"autostart"/ { found = 1 }
        END { exit found ? 0 : 1 }
    ' "$@"; then
        enabled=yes
    fi
    [ -r "$blackship_rc_source" ] || return 1
    run_privileged install -m 0555 "$blackship_rc_source" "$blackship_rc_target"
    if [ "$enabled" = yes ]; then
        run_privileged sysrc bsdrunner_blackship_enable=YES >/dev/null
    else
        run_privileged sysrc bsdrunner_blackship_enable=NO >/dev/null
    fi
}

blackship_manifest_preset() {
    requested="$1"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" '
        /^\[\[jails\]\][[:space:]]*$/ { selected = 0 }
        /^[[:space:]]*name[[:space:]]*=/ {
            value = $0
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            selected = value == requested
        }
        selected && /^[[:space:]]*tags[[:space:]]*=/ {
            if ($0 ~ /"ollama"/) print "ollama"
            else if ($0 ~ /"postgres"/) print "postgres"
            else if ($0 ~ /"nginx"/) print "nginx"
            else print "blank"
            exit
        }
    ' "$manifest_file"
}

blackship_resources_have_advanced_settings() {
    requested="$1"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" '
        /^\[\[jails\]\][[:space:]]*$/ { selected = 0; in_resources = 0 }
        /^[[:space:]]*name[[:space:]]*=/ {
            value = $0
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            selected = value == requested
        }
        selected && /^\[jails\.resources\][[:space:]]*$/ { in_resources = 1; next }
        selected && /^\[jails\.qos/ { found = 1 }
        in_resources && /^\[/ { in_resources = 0 }
        in_resources && /^[[:space:]]*[A-Za-z][A-Za-z0-9_]*[[:space:]]*=/ {
            key = $0
            sub(/^[[:space:]]*/, "", key)
            sub(/[[:space:]]*=.*/, "", key)
            if (key != "memory" && key != "cpu" && key != "maxproc") found = 1
        }
        END { exit found ? 0 : 1 }
    ' "$manifest_file"
}

blackship_recommended_resources() {
    preset="$1"
    physical="$(host_physical_memory)"
    physical_mib="$((physical / 1024 / 1024))"
    cpus="$(host_cpu_count)"
    [ "$cpus" -ge 1 ] 2>/dev/null || cpus=1
    case "$preset" in
        nginx) memory_mib=512; cpu_cores=1; maxproc=128 ;;
        postgres) memory_mib=2048; cpu_cores=2; maxproc=256 ;;
        ollama)
            memory_mib="$((physical_mib * 75 / 100))"
            [ "$memory_mib" -ge 4096 ] || memory_mib=4096
            cpu_cores=4
            maxproc=512
            ;;
        *) memory_mib=1024; cpu_cores=1; maxproc=256 ;;
    esac
    [ "$cpu_cores" -le "$cpus" ] || cpu_cores="$cpus"
    printf '%s|%s|%s\n' "$memory_mib" "$cpu_cores" "$maxproc"
}

blackship_jail_running() {
    requested="$1"
    inventory="$(blackship_read_json ps --host 2>/dev/null || true)"
    [ -n "$inventory" ] || return 1
    if command -v jq >/dev/null 2>&1; then
        printf '%s\n' "$inventory" | jq -e --arg requested "$requested" \
            'any(.data.jails[]?; (.service_name == $requested or .full_name == $requested) and .running == true)' >/dev/null 2>&1
    else
        printf '%s\n' "$inventory" | tr -d '[:space:]' | sed 's/},{/}\
{/g' | awk -v requested="$requested" '
            index($0, "\"service_name\":\"" requested "\"") && index($0, "\"running\":true") { found = 1 }
            END { exit found ? 0 : 1 }
        '
    fi
}

valid_source_target() {
    case "${1:-}" in
        /workspace/* )
            target_leaf="${1#/workspace/}"
            case "$target_leaf" in
                ''|.|..|*[!A-Za-z0-9_.-]*) return 1 ;;
                *) return 0 ;;
            esac
            ;;
        *) return 1 ;;
    esac
}

blackship_running_root() {
    requested="$1"
    blackship_jail_running "$requested" || return 1
    expected_root="$blackship_data_dir/jails/$blackship_project-$requested"
    [ -d "$expected_root" ] || return 1
    printf '%s\n' "$expected_root"
}

canonical_source_folder() {
    requested_source="$1"
    case "$requested_source" in
        /*) ;;
        *) return 1 ;;
    esac
    case "$requested_source" in
        *'|'*|*'
'*) return 1 ;;
    esac
    canonical_source="$(realpath "$requested_source" 2>/dev/null || true)"
    canonical_root="$(realpath "$source_attachment_root" 2>/dev/null || true)"
    [ -n "$canonical_source" ] && [ -n "$canonical_root" ] && [ -d "$canonical_source" ] || return 1
    [ "$canonical_source" != "$canonical_root" ] || return 1
    case "$canonical_source" in
        "$canonical_root"/*) printf '%s\n' "$canonical_source" ;;
        *) return 1 ;;
    esac
}

source_attachment_record_upsert() {
    attachment_name="$1"
    attachment_source="$2"
    attachment_target="$3"
    attachment_mountpoint="$4"
    mkdir -p "$state_dir"
    attachment_tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-source-attachments.XXXXXX")"
    if [ -r "$source_attachment_file" ]; then
        awk -F '|' -v name="$attachment_name" -v target="$attachment_target" \
            '$1 != name || $3 != target' "$source_attachment_file" >"$attachment_tmp"
    fi
    printf '%s|%s|%s|%s\n' "$attachment_name" "$attachment_source" "$attachment_target" "$attachment_mountpoint" >>"$attachment_tmp"
    mv "$attachment_tmp" "$source_attachment_file"
}

source_attachment_records_remove() {
    attachment_name="$1"
    attachment_target="${2:-}"
    [ -r "$source_attachment_file" ] || return 0
    attachment_tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-source-attachments.XXXXXX")"
    if [ -n "$attachment_target" ]; then
        awk -F '|' -v name="$attachment_name" -v target="$attachment_target" \
            '$1 != name || $3 != target' "$source_attachment_file" >"$attachment_tmp"
    else
        awk -F '|' -v name="$attachment_name" '$1 != name' "$source_attachment_file" >"$attachment_tmp"
    fi
    mv "$attachment_tmp" "$source_attachment_file"
}

source_attachments_detach_all() {
    attachment_name="$1"
    source_attachments_detached=false
    [ -r "$source_attachment_file" ] || return 0
    expected_root="$blackship_data_dir/jails/$blackship_project-$attachment_name"

    while IFS='|' read -r record_name record_source record_target record_mountpoint; do
        [ "$record_name" = "$attachment_name" ] || continue
        valid_source_target "$record_target" || continue
        [ "$record_mountpoint" = "${expected_root}${record_target}" ] || continue
        if nullfs_mountpoint_active "$record_mountpoint"; then
            run_jail_privileged umount "$record_mountpoint" >/dev/null 2>&1 || return 1
            source_attachments_detached=true
        fi
        run_jail_privileged rmdir "$record_mountpoint" >/dev/null 2>&1 || true
    done <"$source_attachment_file"
    source_attachment_records_remove "$attachment_name"
}

do_blackship_source_attach() {
    name="${1:-}"
    requested_source="${2:-}"
    target="${3:-}"
    confirmation="${4:-}"

    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    [ "$confirmation" = "$name" ] || { emit_action_result false "Source-folder confirmation did not match." "Return to the selected jail and review the attachment again."; exit 1; }
    valid_source_target "$target" || { emit_action_result false "Invalid jail folder." "Use one folder directly below /workspace, such as /workspace/sys-admin."; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    source="$(canonical_source_folder "$requested_source" 2>/dev/null || true)"
    [ -n "$source" ] || { emit_action_result false "That source folder is not allowed." "Choose an existing folder inside your home directory. BSDRunner will not attach your entire home directory."; exit 1; }
    jail_root="$(blackship_running_root "$name" 2>/dev/null || true)"
    [ -n "$jail_root" ] || { emit_action_result false "Start ${name} before attaching a source folder." "Temporary source folders can only be attached to a running managed jail."; exit 1; }
    mountpoint="${jail_root}${target}"
    if nullfs_mountpoint_active "$mountpoint"; then
        emit_action_result false "That jail folder is already attached." "Detach ${target} before reusing it."
        exit 1
    fi
    if ! run_jail_privileged install -d -m 0755 "$mountpoint"; then
        emit_action_result false "Unable to prepare the jail folder." "Privilege escalation was denied; nothing was mounted."
        exit 1
    fi
    if run_jail_privileged find "$mountpoint" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null | grep -q .; then
        emit_action_result false "The jail folder is not empty." "Choose a different name below /workspace so existing jail data is never hidden by a mount."
        exit 1
    fi
    if ! mount_output="$(run_jail_privileged mount_nullfs -o ro -o nosuid -o noexec "$source" "$mountpoint" 2>&1)"; then
        run_jail_privileged rmdir "$mountpoint" >/dev/null 2>&1 || true
        emit_action_result false "Unable to attach the source folder." "$mount_output"
        exit 1
    fi
    if ! nullfs_mountpoint_active "$mountpoint"; then
        run_jail_privileged umount "$mountpoint" >/dev/null 2>&1 || true
        run_jail_privileged rmdir "$mountpoint" >/dev/null 2>&1 || true
        emit_action_result false "The source folder did not become active." "The mount command completed without a verifiable read-only nullfs mount."
        exit 1
    fi
    source_attachment_record_upsert "$name" "$source" "$target" "$mountpoint"
    write_last_result success "Attached a read-only source folder to ${name}."
    emit_action_result true "Attached source folder to ${name}." "Host: ${source}\nInside jail: ${target}\nProtection: read-only, noexec, nosuid\nTemporary: detached automatically when the jail stops or restarts."
}

do_blackship_source_detach() {
    name="${1:-}"
    target="${2:-}"
    confirmation="${3:-}"

    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    [ "$confirmation" = "$name" ] || { emit_action_result false "Source-folder confirmation did not match." "Return to the selected jail and try again."; exit 1; }
    valid_source_target "$target" || { emit_action_result false "Invalid jail folder." "$target"; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    jail_root="$blackship_data_dir/jails/$blackship_project-$name"
    mountpoint="${jail_root}${target}"
    if nullfs_mountpoint_active "$mountpoint"; then
        if ! unmount_output="$(run_jail_privileged umount "$mountpoint" 2>&1)"; then
            emit_action_result false "Unable to detach ${target}." "A process may still be using the folder. Close shells or tools using it, then retry.\n${unmount_output}"
            exit 1
        fi
    fi
    run_jail_privileged rmdir "$mountpoint" >/dev/null 2>&1 || true
    source_attachment_records_remove "$name" "$target"
    write_last_result success "Detached a source folder from ${name}."
    emit_action_result true "Detached ${target} from ${name}." "The host folder was not changed or deleted."
}

blackship_write_resources_candidate() {
    requested="$1"
    profile="$2"
    memory_mib="$3"
    cpu_percent="$4"
    maxproc="$5"
    destination="$6"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" -v profile="$profile" -v memory_mib="$memory_mib" -v cpu_percent="$cpu_percent" -v maxproc="$maxproc" '
        function section_name(line, value) {
            value = line
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            return value
        }
        function emit_limits() {
            if (emitted) return
            if (profile != "none") {
                print ""
                print "[jails.resources]"
                printf "memory = \"%sm\"\n", memory_mib
                printf "cpu = \"%s\"\n", cpu_percent
                printf "maxproc = %s\n", maxproc
                print ""
            }
            emitted = 1
        }
        /^\[\[jails\]\][[:space:]]*$/ {
            if (selected && !emitted) emit_limits()
            in_jail = 1
            selected = 0
            emitted = 0
            skipping = 0
            print
            next
        }
        {
            if (skipping) {
                if ($0 ~ /^\[/) skipping = 0
                else next
            }
            if (in_jail && /^[[:space:]]*name[[:space:]]*=/) {
                selected = section_name($0) == requested
                print
                next
            }
            if (selected && /^\[jails\.resources\][[:space:]]*$/) {
                emit_limits()
                skipping = 1
                next
            }
            if (selected && !emitted && /^\[jails\.healthcheck\][[:space:]]*$/) emit_limits()
            print
        }
        END { if (selected && !emitted) emit_limits() }
    ' "$manifest_file" >"$destination"
}

blackship_write_without_jail() {
    requested="$1"
    destination="$2"
    manifest_file="$(blackship_jail_manifest_path "$requested" 2>/dev/null || true)"
    [ -r "$manifest_file" ] || return 1
    awk -v requested="$requested" '
        function setting(line, value) {
            value = line
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            return value
        }
        function flush(i) {
            if (!in_jail) return
            if (jail_name != requested)
                for (i = 1; i <= buffered; i++) print buffer[i]
            delete buffer
            buffered = 0
            jail_name = ""
        }
        /^\[\[jails\]\][[:space:]]*$/ {
            flush()
            in_jail = 1
            buffer[++buffered] = $0
            next
        }
        in_jail && /^\[/ && $0 !~ /^\[jails\./ && $0 !~ /^\[\[jails\./ {
            flush()
            in_jail = 0
        }
        in_jail {
            buffer[++buffered] = $0
            if (jail_name == "" && /^[[:space:]]*name[[:space:]]*=/)
                jail_name = setting($0)
            next
        }
        { print }
        END { flush() }
    ' "$manifest_file" >"$destination"
}

append_blackship_delete_failure() {
    failure="$1"
    if [ -n "$cleanup_failures" ]; then
        cleanup_failures="$(printf '%s\n%s' "$cleanup_failures" "$failure")"
    else
        cleanup_failures="$failure"
    fi
}

do_blackship_delete() {
    name="${1:-}"
    confirmation="${2:-}"

    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    [ "$confirmation" = "$name" ] || { emit_action_result false "Jail deletion confirmation did not match." "Type the jail name exactly. Nothing was deleted."; exit 1; }
    blackship_status_values
    [ "$blackship_compatible" = true ] || { emit_action_result false "Blackship is not ready." "Install Blackship 0.6.2 or newer first."; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }

    values="$(blackship_manifest_entry_values "$name" 2>/dev/null || true)"
    [ -n "$values" ] || { emit_action_result false "Unable to read the managed jail definition." "$name"; exit 1; }
    old_ifs="$IFS"
    IFS='|'
    set -- $values
    IFS="$old_ifs"
    address="${2:-}"
    context="${3:-}"
    tags="${4:-}"
    expected_context="$blackship_context_dir/$name"
    if [ "$context" != "$expected_context" ] || ! printf '%s\n' "$tags" | grep -F '"bsdrunner"' >/dev/null 2>&1; then
        emit_action_result false "BSDRunner refused to delete an unverified Blackship jail." "The manifest build context or ownership tag does not match BSDRunner's managed project."
        exit 1
    fi
    valid_jail_ipv4 "$address" || { emit_action_result false "BSDRunner refused an invalid managed jail address." "$address"; exit 1; }
    if blackship_jail_running "$name"; then
        emit_action_result false "Stop ${name} before deleting it." "BSDRunner never force-deletes a running jail. Stop it cleanly, then return to Delete jail."
        exit 1
    fi
    if ! source_attachments_detach_all "$name"; then
        emit_action_result false "Unable to detach a source folder from ${name}." "A process may still be using /workspace. Close it, detach the folder, and retry deletion."
        exit 1
    fi

    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-delete.XXXXXX")"
    manifest_file="$(blackship_jail_manifest_path "$name")"
    blackship_write_without_jail "$name" "$candidate"
    blackship_check_candidate "$candidate" "$manifest_file" || { rm -f "$candidate"; emit_action_result false "Blackship rejected the manifest cleanup." "Nothing was deleted and the installed manifest was not changed."; exit 1; }

    if ! remove_output="$(blackship_run_privileged --non-interactive rm "$name" --volumes 2>&1)"; then
        rm -f "$candidate"
        write_last_result "error" "Unable to delete ${name}."
        emit_action_result false "Unable to delete ${name}." "Blackship left the jail definition and BSDRunner settings intact.\n${remove_output}"
        exit 1
    fi

    cleanup_failures=""
    case "$remove_output" in
        *"Retained datasets"*) append_blackship_delete_failure "Blackship retained one or more ZFS datasets; review its output below." ;;
    esac
    manifest_updated=false
    if [ "$manifest_file" != "$blackship_manifest" ]; then
        if ! run_privileged rm -f -- "$manifest_file"; then
            append_blackship_delete_failure "Jail manifest fragment could not be removed; the generated build context was retained for recovery."
        else
            manifest_updated=true
        fi
    elif ! install_managed_file "$candidate" "$blackship_manifest"; then
        append_blackship_delete_failure "Manifest entry could not be removed; the generated build context was retained for recovery."
    else
        manifest_updated=true
    fi
    rm -f "$candidate"

    if [ "$manifest_updated" = true ] && [ -e "$expected_context" ] && ! run_privileged rm -rf -- "$expected_context"; then
        append_blackship_delete_failure "Generated build context could not be removed: ${expected_context}"
    fi
    address_ipv4="${address%%/*}"
    if [ -r "$pf_backend" ]; then
        if ! pf_output="$(sh "$pf_backend" jail-cleanup "$name" "$address_ipv4" 2>&1)" || ! printf '%s\n' "$pf_output" | grep -q '"ok":true'; then
            append_blackship_delete_failure "Firewall policy or port-forward cleanup failed."
        fi
    else
        append_blackship_delete_failure "BSDRunner's firewall backend was unavailable."
    fi
    if [ "$manifest_updated" = true ]; then
        if ! blackship_sync_autostart_service; then
            append_blackship_delete_failure "The starts-at-boot service could not be reconciled."
        fi
        source_attachment_records_remove "$name"
    else
        append_blackship_delete_failure "Starts-at-boot could not be reconciled while the stale manifest entry remains."
    fi

    details="$(printf '%s\n%s\n%s' \
        "Blackship removed the jail filesystem and associated ZFS storage." \
        "Removed BSDRunner manifest, generated context, autostart tag, outbound policy, and port forwards." \
        "$remove_output")"
    if [ -n "$cleanup_failures" ]; then
        write_last_result "warning" "Deleted ${name}, but cleanup is incomplete."
        failure_details="$(printf '%s\n%s\n\n%s' "The jail data is gone, but these records need attention:" "$cleanup_failures" "$remove_output")"
        emit_action_result false "Deleted ${name}, but cleanup is incomplete." "$failure_details"
        exit 1
    fi
    write_last_result "success" "Permanently deleted ${name}."
    emit_action_result true "Permanently deleted ${name}." "$details"
}

do_blackship_resource_limits() {
    name="${1:-}"
    profile="${2:-}"
    requested_memory_mib="${3:-0}"
    requested_cpu_cores="${4:-0}"
    requested_maxproc="${5:-0}"
    confirmation="${6:-}"

    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    case "$profile" in none|recommended|custom) ;; *) emit_action_result false "Invalid resource profile." "$profile"; exit 1 ;; esac
    [ "$confirmation" = "$name" ] || { emit_action_result false "Resource-limit confirmation did not match." "Return to the selected jail and confirm again."; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    blackship_status_values
    [ "$blackship_compatible" = true ] || { emit_action_result false "Blackship is not ready." "Install Blackship 0.6.2 or newer first."; exit 1; }
    preset="$(blackship_manifest_preset "$name" 2>/dev/null || true)"
    [ -n "$preset" ] || preset=blank

    if blackship_resources_have_advanced_settings "$name"; then
        emit_action_result false "This jail has advanced resource settings." "BSDRunner will not overwrite cpusets, swap, open-file, thread, or custom RCTL rules. Review the manifest instead."
        exit 1
    fi
    if [ "$profile" = none ] && [ "$preset" = ollama ]; then
        emit_action_result false "Ollama must keep resource limits." "The experimental Ollama starter requires an enforceable memory ceiling. Choose Recommended or Custom."
        exit 1
    fi

    memory_mib=0
    cpu_cores=0
    maxproc=0
    if [ "$profile" = recommended ]; then
        recommendation="$(blackship_recommended_resources "$preset")"
        memory_mib="${recommendation%%|*}"
        remainder="${recommendation#*|}"
        cpu_cores="${remainder%%|*}"
        maxproc="${remainder##*|}"
    elif [ "$profile" = custom ]; then
        memory_mib="$requested_memory_mib"
        cpu_cores="$requested_cpu_cores"
        maxproc="$requested_maxproc"
        case "$memory_mib:$cpu_cores:$maxproc" in *[!0-9:]*|::*|:*:|*::* )
            emit_action_result false "Invalid custom resource limits." "Use whole numbers for memory, CPU cores, and processes."
            exit 1
            ;;
        esac
    fi

    if [ "$profile" != none ]; then
        blackship_rctl_enabled || { emit_action_result false "RCTL is not enabled." "Set kern.racct.enable=1 in /boot/loader.conf and reboot before applying enforceable limits."; exit 1; }
        physical="$(host_physical_memory)"
        physical_mib="$((physical / 1024 / 1024))"
        cpus="$(host_cpu_count)"
        [ "$cpus" -ge 1 ] 2>/dev/null || cpus=1
        minimum_memory=128
        maximum_percent=90
        if [ "$preset" = ollama ]; then minimum_memory=4096; maximum_percent=75; fi
        maximum_memory="$((physical_mib * maximum_percent / 100))"
        [ "$memory_mib" -ge "$minimum_memory" ] 2>/dev/null || { emit_action_result false "The memory limit is too small." "Choose at least ${minimum_memory} MiB for this jail."; exit 1; }
        if [ "$physical_mib" -gt 0 ] && [ "$memory_mib" -gt "$maximum_memory" ]; then
            emit_action_result false "The memory limit leaves too little for the host." "Choose no more than ${maximum_memory} MiB (${maximum_percent}% of physical RAM)."
            exit 1
        fi
        [ "$cpu_cores" -ge 1 ] 2>/dev/null && [ "$cpu_cores" -le "$cpus" ] 2>/dev/null || { emit_action_result false "Invalid CPU limit." "Choose from 1 through ${cpus} CPU cores."; exit 1; }
        [ "$maxproc" -ge 32 ] 2>/dev/null && [ "$maxproc" -le 4096 ] 2>/dev/null || { emit_action_result false "Invalid process limit." "Choose from 32 through 4096 processes."; exit 1; }
    fi

    cpu_percent="$((cpu_cores * 100))"
    manifest_file="$(blackship_jail_manifest_path "$name")"
    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-resources.XXXXXX")"
    backup="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-resources-backup.XXXXXX")"
    cp "$manifest_file" "$backup"
    blackship_write_resources_candidate "$name" "$profile" "$memory_mib" "$cpu_percent" "$maxproc" "$candidate"
    blackship_check_candidate "$candidate" "$manifest_file" || { rm -f "$candidate" "$backup"; emit_action_result false "Blackship rejected the resource limits." "The manifest was not changed."; exit 1; }
    if ! install_managed_file "$candidate" "$manifest_file"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "Unable to save the resource limits." "Privilege escalation was denied; the manifest was not changed."
        exit 1
    fi
    rm -f "$candidate"

    apply_note="Saved for the next jail start."
    if blackship_jail_running "$name"; then
        if ! eva_output="$(blackship_run_privileged --non-interactive eva "$name" 2>&1)"; then
            rollback_note=""
            if install_managed_file "$backup" "$manifest_file"; then
                blackship_run_privileged --non-interactive eva "$name" >/dev/null 2>&1 || rollback_note=" The previous live rules could not be fully restored."
            else
                rollback_note=" The previous manifest could not be restored."
            fi
            rm -f "$backup"
            emit_action_result false "Blackship could not apply the resource limits." "The manifest update was rolled back.${rollback_note}\n${eva_output}"
            exit 1
        fi
        apply_note="Applied immediately with Blackship Eva; no restart was needed."
    fi
    rm -f "$backup"

    if [ "$profile" = none ]; then
        summary="No RCTL ceilings are configured. ${apply_note}"
    else
        summary="Memory: ${memory_mib} MiB\nCPU: ${cpu_cores} core(s) (${cpu_percent}%)\nProcesses: ${maxproc}\n${apply_note}\nThese are ceilings, not reserved resources."
    fi
    emit_action_result true "Updated resource limits for ${name}." "$summary"
}

do_blackship_autostart() {
    name="${1:-}"
    desired="${2:-}"
    confirmation="${3:-}"
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    case "$desired" in yes|no) ;; *) emit_action_result false "Invalid autostart choice." "$desired"; exit 1 ;; esac
    [ "$confirmation" = "$name" ] || { emit_action_result false "Autostart confirmation did not match." "Type the jail name exactly."; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    manifest_file="$(blackship_jail_manifest_path "$name")"
    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-manifest.XXXXXX")"
    awk -v requested="$name" -v desired="$desired" '
        function section_name(line, value) {
            value = line
            sub(/^[^=]*=[[:space:]]*"/, "", value)
            sub(/"[[:space:]]*$/, "", value)
            return value
        }
        /^\[\[jails\]\]/ { in_jail = 1; selected = 0 }
        in_jail && /^[[:space:]]*name[[:space:]]*=/ { selected = section_name($0) == requested }
        selected && /^[[:space:]]*tags[[:space:]]*=/ {
            line = $0
            gsub(/,[[:space:]]*"autostart"/, "", line)
            gsub(/"autostart"[[:space:]]*,[[:space:]]*/, "", line)
            gsub(/"autostart"/, "", line)
            gsub(/,[[:space:]]*,/, ",", line)
            if (desired == "yes") sub(/][[:space:]]*$/, ", \"autostart\"]", line)
            print line
            next
        }
        { print }
    ' "$manifest_file" >"$candidate"
    blackship_check_candidate "$candidate" "$manifest_file" || { rm -f "$candidate"; emit_action_result false "Blackship rejected the autostart update." "The manifest was not changed."; exit 1; }
    install_managed_file "$candidate" "$manifest_file"
    rm -f "$candidate"
    blackship_sync_autostart_service || { emit_action_result false "Updated the manifest, but could not synchronize the boot service." "Retry after checking privileges."; exit 1; }
    emit_action_result true "Updated starts-at-boot for ${name}." "Autostart is ${desired}."
}

do_blackship_details() {
    name="${1:-}"
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    blackship_status_values
    [ "$blackship_compatible" = true ] || { emit_action_result false "Blackship is not compatible." "Version 0.6.2 or newer with JSON schema 1 is required."; exit 1; }
    stats="$(blackship_read_json stats "$name" 2>/dev/null || true)"
    health="$(blackship_read_json_privileged --non-interactive health "$name" 2>/dev/null || true)"
    ports="$(blackship_read_json ports "$name" 2>/dev/null || true)"
    audit="$(blackship_read_json audit "$name" 2>/dev/null || true)"
    printf '{"ok":true,"schema_version":2,"name":"%s","stats":' "$(printf '%s' "$name" | json_escape)"
    if valid_json_or_empty "$stats"; then printf '%s' "$stats"; else printf 'null'; fi
    printf ',"health":'
    if valid_json_or_empty "$health"; then printf '%s' "$health"; else printf 'null'; fi
    printf ',"ports":'
    if valid_json_or_empty "$ports"; then printf '%s' "$ports"; else printf 'null'; fi
    printf ',"audit":'
    if valid_json_or_empty "$audit"; then printf '%s' "$audit"; else printf 'null'; fi
    printf '}\n'
}

do_blackship_manifest_view() {
    name="${1:-}"
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }

    manifest_file="$(blackship_jail_manifest_path "$name")"

    manifest_content=""
    if [ -r "$manifest_file" ]; then
        manifest_content="$(cat "$manifest_file")"
    elif ! manifest_content="$(run_privileged cat "$manifest_file" 2>/dev/null)"; then
        emit_action_result false "Unable to read the jail manifest." "$manifest_file"
        exit 1
    fi

    revision="$(blackship_manifest_revision "$name")"
    printf '{"ok":true,"schema_version":2,"path":"%s","revision":"%s","content":"%s"}\n' \
        "$(printf '%s' "$manifest_file" | json_escape)" \
        "$(printf '%s' "$revision" | json_escape)" \
        "$(printf '%s' "$manifest_content" | json_escape)"
}

blackship_manifest_candidate_keeps_scope() {
    requested="$1"
    manifest_file="$2"
    candidate="$3"
    if [ "$manifest_file" = "$blackship_manifest" ]; then
        [ -z "$(blackship_manifest_missing_jails "$candidate")" ]
        return
    fi
    candidate_names="$(blackship_manifest_jail_names "$candidate" 2>/dev/null || true)"
    [ "$candidate_names" = "$requested" ]
}

do_blackship_manifest_preview() {
    name="${1:-}"
    expected_revision="${2:-}"
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    manifest_file="$(blackship_jail_manifest_path "$name")"
    blackship_manifest_revision_matches "$expected_revision" "$name" || {
        emit_action_result false "The manifest changed after you opened it." "Reload the editor before running another dry run."
        exit 1
    }

    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-editor.XXXXXX")"
    if ! blackship_read_manifest_candidate "$candidate"; then
        rm -f "$candidate"
        emit_action_result false "Unable to read the edited manifest." "The editor accepts a non-empty manifest up to 1 MiB."
        exit 1
    fi
    if ! blackship_manifest_candidate_keeps_scope "$name" "$manifest_file" "$candidate"; then
        rm -f "$candidate"
        emit_action_result false "The edited jail fragment changed its ownership boundary." "A per-jail fragment must contain exactly one [[jails]] entry named ${name}. Use the dedicated Delete jail workflow for removal."
        exit 1
    fi
    if ! blackship_check_candidate "$candidate" "$manifest_file"; then
        rm -f "$candidate"
        emit_action_result false "Blackship rejected the edited manifest." "Fix the TOML or unsupported settings, then run the dry run again."
        exit 1
    fi

    diff_output="$(diff -u "$manifest_file" "$candidate" 2>&1 || true)"
    if [ -z "$diff_output" ]; then
        rm -f "$candidate"
        emit_action_result true "The manifest is valid and unchanged." "There is nothing to apply."
        return
    fi
    if ! eva_output="$(blackship_run_with_candidate_privileged "$manifest_file" "$candidate" --format json --non-interactive eva "$name" --dry-run 2>&1)"; then
        rm -f "$candidate"
        emit_action_result false "Blackship could not plan the edited manifest." "$eva_output"
        exit 1
    fi
    rm -f "$candidate"
    emit_action_result true "Dry run complete; nothing was changed." "Manifest diff:\n${diff_output}\n\nBlackship Eva plan:\n${eva_output}"
}

do_blackship_manifest_apply() {
    name="${1:-}"
    expected_revision="${2:-}"
    valid_name "$name" || { emit_action_result false "Invalid jail name." "$name"; exit 1; }
    blackship_manifest_has_name "$name" || { emit_action_result false "The Blackship jail is not managed by BSDRunner." "$name"; exit 1; }
    manifest_file="$(blackship_jail_manifest_path "$name")"
    blackship_manifest_revision_matches "$expected_revision" "$name" || {
        emit_action_result false "The manifest changed after you opened it." "Reload the editor before applying your changes."
        exit 1
    }

    candidate="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-editor.XXXXXX")"
    backup="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-blackship-editor-backup.XXXXXX")"
    if ! blackship_read_manifest_candidate "$candidate"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "Unable to read the edited manifest." "The editor accepts a non-empty manifest up to 1 MiB."
        exit 1
    fi
    if cmp -s "$candidate" "$manifest_file"; then
        rm -f "$candidate" "$backup"
        emit_action_result true "The manifest is already up to date." "There is nothing to apply."
        return
    fi
    if ! blackship_manifest_candidate_keeps_scope "$name" "$manifest_file" "$candidate"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "The edited jail fragment changed its ownership boundary." "A per-jail fragment must contain exactly one [[jails]] entry named ${name}. Use the dedicated Delete jail workflow for removal."
        exit 1
    fi
    if ! blackship_check_candidate "$candidate" "$manifest_file"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "Blackship rejected the edited manifest." "Nothing was saved. Fix the TOML or unsupported settings and try again."
        exit 1
    fi
    if ! plan_output="$(blackship_run_with_candidate_privileged "$manifest_file" "$candidate" --format json --non-interactive eva "$name" --dry-run 2>&1)"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "Blackship could not plan the edited manifest." "$plan_output"
        exit 1
    fi
    if ! blackship_manifest_revision_matches "$expected_revision" "$name"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "The manifest changed during the dry run." "Reload the editor before applying your changes."
        exit 1
    fi
    cp "$manifest_file" "$backup"
    if ! install_managed_file "$candidate" "$manifest_file"; then
        rm -f "$candidate" "$backup"
        emit_action_result false "Unable to save the edited manifest." "Privilege escalation was denied; the current manifest was not changed."
        exit 1
    fi
    rm -f "$candidate"

    if ! eva_output="$(blackship_run_privileged --non-interactive eva "$name" 2>&1)"; then
        rollback_note="The previous manifest was restored."
        if install_managed_file "$backup" "$manifest_file"; then
            blackship_run_privileged --non-interactive eva "$name" >/dev/null 2>&1 || rollback_note="The previous manifest was restored, but its live rules could not be fully reconciled."
        else
            rollback_note="The previous manifest could not be restored."
        fi
        rm -f "$backup"
        failure_details="$(printf '%s\n%s' "$rollback_note" "$eva_output")"
        emit_action_result false "Blackship could not apply the edited manifest." "$failure_details"
        exit 1
    fi
    rm -f "$backup"
    revision="$(blackship_manifest_revision "$name")"
    write_last_result success "Applied Blackship manifest changes."
    emit_action_result true "Applied the Blackship manifest." "Blackship validated and installed the candidate, then reconciled running jails with Eva.\nRevision: ${revision}\n\nDry-run plan:\n${plan_output}\n\nApply result:\n${eva_output}"
}

if [ -n "$fixture_file" ]; then
    case "$action" in
        snapshot)
            if [ ! -r "$fixture_file" ]; then
                emit_action_result false "Unable to load Jails demo data." "$fixture_file"
                exit 1
            fi
            cat "$fixture_file"
            exit 0
            ;;
        preview|storage-preview|network-preview|blackship-install-preview|blackship-project-preview|blackship-preset-preview)
            ;;
        *)
            emit_action_result false "Actions are disabled in demo mode." "Restart Jails normally to manage real jails."
            exit 1
            ;;
    esac
fi

# Jail lifecycle and policy operations can reload PF or its anchors. Share the
# firewall lock so they cannot race kill-switch activation or recovery.
case "$action" in
    start|stop|restart|policy-set|forward-add|forward-remove|network-setup|create|blackship-project-setup|blackship-manifest-split|blackship-preset-create|blackship-manifest-apply|blackship-resource-limits|blackship-delete)
        if [ "${BSDRUNNER_PF_LOCK_HELD:-}" != 1 ]; then
            firewall_dir="${HOME}/.config/bsdrunner/pf"
            if [ "$test_mode" = 1 ]; then firewall_dir="${state_dir}/pf-lock"; fi
            mkdir -p "$firewall_dir"
            exec lockf -k -t 15 "$firewall_dir/firewall.lock" env BSDRUNNER_PF_LOCK_HELD=1 sh "$0" "$@"
        fi
        if [ -f /var/run/bsdrunner-killswitch/session ]; then
            emit_action_result false 'The WireGuard kill switch is active or needs recovery.' 'Disable or recover it before changing jail networking or lifecycle.'
            exit 1
        fi
        ;;
esac

case "$action" in
    snapshot)
        emit_snapshot
        ;;
    start|stop|restart)
        do_lifecycle "$action" "${2:-}" "${3:-native}"
        ;;
    console)
        do_console "${2:-}" "${3:-native}"
        ;;
    policy-set)
        do_policy_set "${2:-}" "${3:-}" "${4:-}" "${5:-}"
        ;;
    forward-add)
        do_port_forward add "${2:-}" "${3:-}" "${4:-}" "${5:-}" "${6:-}" "${7:-}"
        ;;
    forward-remove)
        do_port_forward remove "${2:-}" "${3:-}" "${4:-}" "${5:-}" "${6:-}" "${7:-}"
        ;;
    service-action)
        do_simple_service "${2:-}" "${3:-}" "${4:-}" "${5:-}" "${6:-}"
        ;;
    preview)
        do_preview "${2:-}" "${3:-}" "${4:-}" "${5:-yes}" "${6:-thick}" "${7:-internet-only}"
        ;;
    storage-preview)
        do_storage_preview "${2:-}"
        ;;
    storage-setup)
        do_storage_setup "${2:-}" "${3:-}"
        ;;
    network-preview)
        do_network_preview "${2:-}"
        ;;
    network-setup)
        do_network_setup "${2:-}" "${3:-}"
        ;;
    bootstrap)
        do_bootstrap "${2:-}" "${3:-}"
        ;;
    create)
        do_create "${2:-}" "${3:-}" "${4:-}" "${5:-yes}" "${6:-}" "${7:-thick}" "${8:-internet-only}"
        ;;
    blackship-install-preview)
        do_blackship_install_preview
        ;;
    blackship-install)
        do_blackship_install "${2:-}"
        ;;
    blackship-project-preview)
        do_blackship_project_preview "${2:-}" "${3:-10.0.1.10/24}"
        ;;
    blackship-project-setup)
        do_blackship_project_setup "${2:-}" "${3:-}" "${4:-}"
        ;;
    blackship-manifest-split)
        do_blackship_manifest_split "${2:-}"
        ;;
    blackship-preset-preview)
        do_blackship_preset_preview "${2:-}" "${3:-}" "${4:-}" "${5:-}" "${6:-no}" "${7:-internet-only}"
        ;;
    blackship-preset-create)
        do_blackship_preset_create "${2:-}" "${3:-}" "${4:-}" "${5:-}" "${6:-no}" "${7:-}" "${8:-internet-only}"
        ;;
    blackship-details)
        do_blackship_details "${2:-}"
        ;;
    blackship-manifest-view)
        do_blackship_manifest_view "${2:-}"
        ;;
    blackship-manifest-preview)
        do_blackship_manifest_preview "${2:-}" "${3:-}"
        ;;
    blackship-manifest-apply)
        do_blackship_manifest_apply "${2:-}" "${3:-}"
        ;;
    blackship-postgres-reset)
        do_blackship_postgres_reset "${2:-}" "${3:-}"
        ;;
    blackship-autostart)
        do_blackship_autostart "${2:-}" "${3:-}" "${4:-}"
        ;;
    blackship-resource-limits)
        do_blackship_resource_limits "${2:-}" "${3:-}" "${4:-0}" "${5:-0}" "${6:-0}" "${7:-}"
        ;;
    blackship-source-attach)
        do_blackship_source_attach "${2:-}" "${3:-}" "${4:-}" "${5:-}"
        ;;
    blackship-source-detach)
        do_blackship_source_detach "${2:-}" "${3:-}" "${4:-}"
        ;;
    blackship-delete)
        do_blackship_delete "${2:-}" "${3:-}"
        ;;
    *)
        emit_action_result false "Unknown Jails action." "$action"
        exit 1
        ;;
esac
