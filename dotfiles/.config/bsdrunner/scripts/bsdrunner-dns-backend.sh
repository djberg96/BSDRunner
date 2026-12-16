#!/bin/sh

set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"

action="${1:-snapshot}"
state_dir="${HOME}/.config/bsdrunner/dns"
state_file="$state_dir/last-result.conf"
resolv_backup_file="$state_dir/resolv.conf.before-network-dns"
public_forwarders_dir="/var/unbound/conf.d"
public_forwarders_file="$public_forwarders_dir/public-forwarders.conf"
legacy_public_forwarders_file="$public_forwarders_file.bsdrunner-legacy"
ca_bundle_file="/etc/ssl/cert.pem"
tls_forwarders="1.1.1.1@853#cloudflare-dns.com 1.0.0.1@853#cloudflare-dns.com 8.8.8.8@853#dns.google 8.8.4.4@853#dns.google"
plain_forwarders="1.1.1.1 8.8.8.8"
pf_network_dns_table="bsdrunner_network_dns"
pf_profile_file="${HOME}/.config/bsdrunner/pf/profile.conf"
pf_jail_policy_file="${HOME}/.config/bsdrunner/pf/jail-policies.conf"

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

bool_json() {
    case "$1" in
        yes|YES|true|TRUE|1|on|ON)
            printf 'true'
            ;;
        *)
            printf 'false'
            ;;
    esac
}

sysrc_value() {
    name="$1"
    if command -v sysrc >/dev/null 2>&1; then
        sysrc -n "$name" 2>/dev/null || printf 'NO\n'
    else
        printf 'unknown\n'
    fi
}

service_state() {
    if ! command -v service >/dev/null 2>&1; then
        printf 'unavailable\n'
        return
    fi

    if service local_unbound onestatus >/dev/null 2>&1; then
        printf 'running\n'
        return
    fi

    output="$(service local_unbound onestatus 2>&1 || true)"
    if printf '%s\n' "$output" | grep -qi 'not running'; then
        printf 'stopped\n'
    elif printf '%s\n' "$output" | grep -qi 'does not exist'; then
        printf 'unavailable\n'
    else
        printf 'stopped\n'
    fi
}

resolv_nameservers() {
    [ -r /etc/resolv.conf ] || return 0
    awk '
        $1 == "nameserver" && $2 != "" {
            print $2
        }
    ' /etc/resolv.conf
}

resolv_search() {
    [ -r /etc/resolv.conf ] || return 0
    awk '
        ($1 == "search" || $1 == "domain") {
            for (i = 2; i <= NF; i++)
                printf "%s%s", (i == 2 ? "" : " "), $i
            printf "\n"
            exit
        }
    ' /etc/resolv.conf
}

network_nameservers() {
    if command -v resolvconf >/dev/null 2>&1; then
        resolvconf -l 2>/dev/null | awk '
            $1 == "nameserver" && $2 != "" && $2 != "127.0.0.1" && $2 != "::1" {
                if (!seen[$2]++)
                    print $2
            }
        '
        return
    fi

    [ -d /var/run/resolvconf/interfaces ] || return 0
    awk '
        $1 == "nameserver" && $2 != "" && $2 != "127.0.0.1" && $2 != "::1" {
            if (!seen[$2]++)
                print $2
        }
    ' /var/run/resolvconf/interfaces/* 2>/dev/null || true
}

network_search() {
    if command -v resolvconf >/dev/null 2>&1; then
        resolvconf -l 2>/dev/null | awk '
            ($1 == "search" || $1 == "domain") && NF > 1 {
                for (i = 2; i <= NF; i++)
                    printf "%s%s", (i == 2 ? "" : " "), $i
                printf "\n"
                exit
            }
        '
        return
    fi

    [ -d /var/run/resolvconf/interfaces ] || return 0
    awk '
        ($1 == "search" || $1 == "domain") && NF > 1 {
            for (i = 2; i <= NF; i++)
                printf "%s%s", (i == 2 ? "" : " "), $i
            printf "\n"
            exit
        }
    ' /var/run/resolvconf/interfaces/* 2>/dev/null || true
}

local_resolver_active() {
    if resolv_nameservers | grep -Eq '^(127\.0\.0\.1|::1)$'; then
        printf 'yes\n'
    else
        printf 'no\n'
    fi
}

nameservers_json() {
    first=1
    printf '['
    resolv_nameservers | while IFS= read -r server; do
        [ -n "$server" ] || continue
        if [ "$first" -eq 0 ]; then
            printf ','
        fi
        first=0
        printf '"%s"' "$(printf '%s' "$server" | json_escape)"
    done
    printf ']'
}

network_nameservers_json() {
    first=1
    printf '['
    network_nameservers | while IFS= read -r server; do
        [ -n "$server" ] || continue
        if [ "$first" -eq 0 ]; then
            printf ','
        fi
        first=0
        printf '"%s"' "$(printf '%s' "$server" | json_escape)"
    done
    printf ']'
}

forwarders_json() {
    files=""
    for file in /var/unbound/forward.conf /var/unbound/conf.d/*.conf; do
        [ -r "$file" ] || continue
        files="${files}${files:+ }${file}"
    done

    [ -n "$files" ] || {
        printf '[]'
        return
    }

    awk '
        function trim(value) {
            sub(/^[[:space:]]+/, "", value)
            sub(/[[:space:]]+$/, "", value)
            return value
        }

        function json_escape(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            gsub(/\t/, "\\t", value)
            gsub(/\r/, "", value)
            return value
        }

        function basename(path, parts, count) {
            count = split(path, parts, "/")
            return parts[count]
        }

        function emit_forwarder(i) {
            if (!in_forward || zone == "" || target_count == 0)
                return

            if (!first)
                printf ","
            first = 0

            printf "{\"zone\":\"%s\",\"source\":\"%s\",\"tls\":%s,\"targets\":[", json_escape(zone), json_escape(basename(source_file)), tls_upstream ? "true" : "false"
            for (i = 1; i <= target_count; i += 1) {
                if (i > 1)
                    printf ","
                printf "\"%s\"", json_escape(targets[i])
            }
            printf "]}"
        }

        BEGIN {
            printf "["
            first = 1
            in_forward = 0
        }

        /^[[:space:]]*#/ || /^[[:space:]]*$/ {
            next
        }

        /^[^[:space:]][A-Za-z_-]+:/ && $0 !~ /^[[:space:]]*forward-zone:/ {
            emit_forwarder()
            in_forward = 0
            zone = ""
            target_count = 0
            tls_upstream = 0
            next
        }

        /^[[:space:]]*forward-zone:/ {
            emit_forwarder()
            in_forward = 1
            zone = ""
            source_file = FILENAME
            delete targets
            target_count = 0
            tls_upstream = 0
            next
        }

        in_forward && /^[[:space:]]*name:/ {
            value = $0
            sub(/^[[:space:]]*name:[[:space:]]*/, "", value)
            gsub(/^"/, "", value)
            gsub(/"$/, "", value)
            zone = trim(value)
            next
        }

        in_forward && /^[[:space:]]*forward-(addr|host):/ {
            value = $0
            sub(/^[[:space:]]*forward-(addr|host):[[:space:]]*/, "", value)
            target_count += 1
            targets[target_count] = trim(value)
            next
        }

        in_forward && /^[[:space:]]*forward-tls-upstream:/ {
            value = $0
            sub(/^[[:space:]]*forward-tls-upstream:[[:space:]]*/, "", value)
            value = tolower(trim(value))
            tls_upstream = value == "yes" || value == "true" || value == "1"
            next
        }

        END {
            emit_forwarder()
            printf "]"
        }
    ' $files
}

encrypted_forwarding_enabled() {
    files=""
    for file in /var/unbound/forward.conf /var/unbound/conf.d/*.conf; do
        [ -r "$file" ] || continue
        files="${files}${files:+ }${file}"
    done

    [ -n "$files" ] || {
        printf 'no\n'
        return
    }

    awk '
        function trim(value) {
            sub(/^[[:space:]]+/, "", value)
            sub(/[[:space:]]+$/, "", value)
            return value
        }

        function finish_zone() {
            if (in_forward && zone == "." && tls_upstream)
                found = 1
        }

        BEGIN {
            in_forward = 0
            found = 0
            zone = ""
            tls_upstream = 0
        }

        /^[[:space:]]*#/ || /^[[:space:]]*$/ {
            next
        }

        /^[^[:space:]][A-Za-z_-]+:/ && $0 !~ /^[[:space:]]*forward-zone:/ {
            finish_zone()
            in_forward = 0
            zone = ""
            tls_upstream = 0
            next
        }

        /^[[:space:]]*forward-zone:/ {
            finish_zone()
            in_forward = 1
            zone = ""
            tls_upstream = 0
            next
        }

        in_forward && /^[[:space:]]*name:/ {
            value = $0
            sub(/^[[:space:]]*name:[[:space:]]*/, "", value)
            gsub(/^"/, "", value)
            gsub(/"$/, "", value)
            zone = trim(value)
            next
        }

        in_forward && /^[[:space:]]*forward-tls-upstream:/ {
            value = $0
            sub(/^[[:space:]]*forward-tls-upstream:[[:space:]]*/, "", value)
            value = tolower(trim(value))
            tls_upstream = value == "yes" || value == "true" || value == "1"
            next
        }

        END {
            finish_zone()
            print found ? "yes" : "no"
        }
    ' $files
}

last_result_value() {
    key="$1"
    [ -f "$state_file" ] || return 0
    awk -F '=' -v key="$key" '$1 == key { print substr($0, length(key) + 2); exit }' "$state_file"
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

emit_error() {
    message="$1"
    printf '{"ok":false,"message":"%s"}\n' "$(printf '%s' "$message" | json_escape)"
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

run_privileged() {
    if command -v mdo >/dev/null 2>&1; then
        mdo "$@"
    else
        "$@"
    fi
}

pf_network_dns_table_available() {
    command -v pfctl >/dev/null 2>&1 || return 1

    run_privileged pfctl -s Tables 2>/dev/null | awk -v table="$pf_network_dns_table" '
        {
            value = $1
            gsub(/^</, "", value)
            gsub(/>$/, "", value)
            if (value == table)
                found = 1
        }
        END { exit found ? 0 : 1 }
    '
}

replace_network_dns_exception() {
    pf_network_dns_table_available || return 0

    tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-network-dns-table.XXXXXX")"
    network_nameservers | awk '
        /^[0-9A-Fa-f:.%]+$/ && $0 != "127.0.0.1" && $0 != "::1" {
            if (!seen[$0]++)
                print
        }
    ' >"$tmp"

    if [ ! -s "$tmp" ]; then
        rm -f "$tmp"
        printf 'No valid network DNS servers were available for the PF exception table.\n'
        return 1
    fi

    if output="$(run_privileged pfctl -t "$pf_network_dns_table" -T replace -f "$tmp" 2>&1)"; then
        rm -f "$tmp"
        printf 'Temporarily allowed DHCP-provided resolvers through DNS leak protection.\n%s\n' "$output"
        return 0
    fi

    rm -f "$tmp"
    printf '%s\n' "$output"
    return 1
}

clear_network_dns_exception() {
    pf_network_dns_table_available || return 0

    if ! output="$(run_privileged pfctl -t "$pf_network_dns_table" -T flush 2>&1)"; then
        printf '%s\n' "$output"
        return 1
    fi

    if ! state_output="$(run_privileged pfctl -k label -k "$pf_network_dns_table" 2>&1)"; then
        printf 'The exception table was emptied, but its existing PF states could not be removed.\n%s\n%s\n' "$output" "$state_output"
        return 1
    fi

    printf 'Cleared the temporary Network DNS firewall exception and its states.\n%s\n%s\n' "$output" "$state_output"
}

pf_running() {
    command -v pfctl >/dev/null 2>&1 || return 1
    run_privileged pfctl -s Running >/dev/null 2>&1
}

pf_leak_profile_enabled() {
    [ -f "$pf_profile_file" ] || return 1

    value="$(awk -F '=' '
        $1 == "dns_leak_protection" {
            print tolower($2)
            found = 1
            exit
        }
        END {
            if (!found)
                print "yes"
        }
    ' "$pf_profile_file")"

    case "$value" in
        1|yes|true|on|enabled)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

pf_dns_rules_loaded() {
    command -v pfctl >/dev/null 2>&1 || return 1
    rules="$(run_privileged pfctl -sr 2>/dev/null)" || return 1

    printf '%s\n' "$rules" | grep -q 'label "bsdrunner_plain_dns_block"' &&
        printf '%s\n' "$rules" | grep -q 'label "bsdrunner_unbound_dns"' &&
        printf '%s\n' "$rules" | grep -q 'label "bsdrunner_network_dns"'
}

pf_label_packets() {
    label="$1"
    command -v pfctl >/dev/null 2>&1 || {
        printf '0\n'
        return
    }

    run_privileged pfctl -s labels 2>/dev/null | awk -v label="$label" '
        $1 == label { packets += $3 }
        END { print packets + 0 }
    '
}

pf_network_dns_addresses_json() {
    first=1
    printf '['
    if pf_network_dns_table_available; then
        run_privileged pfctl -t "$pf_network_dns_table" -T show 2>/dev/null | while IFS= read -r address; do
            address="$(printf '%s' "$address" | awk '{$1=$1; print}')"
            [ -n "$address" ] || continue
            if [ "$first" -eq 0 ]; then
                printf ','
            fi
            first=0
            printf '"%s"' "$(printf '%s' "$address" | json_escape)"
        done
    fi
    printf ']'
}

dot_socket_count() {
    if ! command -v sockstat >/dev/null 2>&1; then
        printf '0\n'
        return
    fi

    sockstat -46c 2>/dev/null | awk '
        $2 ~ /^local-unbo/ && $7 ~ /:853$/ { count += 1 }
        END { print count + 0 }
    '
}

dnssec_validation_enabled() {
    if [ -r /var/unbound/unbound.conf ] && [ -r /var/unbound/root.key ] &&
       grep -Eq '^[[:space:]]*auto-trust-anchor-file:' /var/unbound/unbound.conf; then
        printf 'yes\n'
    else
        printf 'no\n'
    fi
}

jail_dns_policies_json() {
    [ -r "$pf_jail_policy_file" ] || {
        printf '[]'
        return
    }

    awk -F '|' '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        BEGIN { printf "["; first = 1 }
        NF == 4 && $1 != "" && $2 != "" && $3 != "" && $4 != "" {
            if (!first)
                printf ","
            first = 0
            printf "{\"name\":\"%s\",\"address\":\"%s\",\"policy\":\"%s\",\"resolver\":\"%s\"}", esc($1), esc($2), esc($3), esc($4)
        }
        END { printf "]" }
    ' "$pf_jail_policy_file"
}

check_unbound_config() {
    output=""
    if command -v local-unbound-checkconf >/dev/null 2>&1; then
        if ! output="$(run_privileged local-unbound-checkconf 2>&1)"; then
            printf '%s\n' "$output"
            return 1
        fi
    elif command -v unbound-checkconf >/dev/null 2>&1; then
        if ! output="$(run_privileged unbound-checkconf /var/unbound/unbound.conf 2>&1)"; then
            printf '%s\n' "$output"
            return 1
        fi
    else
        printf 'No Unbound config checker found; skipping static check.\n'
        return 0
    fi

    printf '%s\n' "$output"
    if printf '%s\n' "$output" | grep -Eqi 'duplicate[[:space:]]+(forward|stub)[[:space:]]+zone|(^|[[:space:]])error:'; then
        printf 'Unbound reported a configuration error despite returning success.\n'
        return 1
    fi
}

restart_unbound_after_config_change() {
    if [ "$(service_state)" != "running" ]; then
        printf 'local_unbound is not running; configuration will apply next start.\n'
        return 0
    fi

    run_privileged service local_unbound restart
}

write_network_resolv_conf() {
    tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-network-resolv.XXXXXX")"
    search_domain="$(network_search)"
    servers="$(network_nameservers)"

    if [ -z "$search_domain" ]; then
        search_domain="$(resolv_search)"
    fi

    if [ -z "$servers" ]; then
        rm -f "$tmp"
        printf 'No non-local network DNS servers were found in resolvconf state.\n'
        return 1
    fi

    mkdir -p "$state_dir"
    if [ -r /etc/resolv.conf ]; then
        cp -p /etc/resolv.conf "$resolv_backup_file"
        printf 'Backed up /etc/resolv.conf to %s.\n' "$resolv_backup_file"
    fi

    {
        printf '# Generated by BSDRunner DNS Cache travel mode.\n'
        printf '# Use the DNS GUI Local Cache action to restore local_unbound.\n'
        if [ -n "$search_domain" ]; then
            printf 'search %s\n' "$search_domain"
        fi
        printf '%s\n' "$servers" | while IFS= read -r server; do
            [ -n "$server" ] || continue
            printf 'nameserver %s\n' "$server"
        done
    } >"$tmp"

    run_privileged install -m 0644 "$tmp" /etc/resolv.conf
    rm -f "$tmp"
    printf 'Installed network DNS servers from resolvconf state.\n'
}

retire_legacy_public_forwarders_config() {
    [ -e "$public_forwarders_file" ] || return 0

    if ! grep -q '^# Managed by BSDRunner DNS Cache\.$' "$public_forwarders_file"; then
        printf '%s already exists and is not managed by BSDRunner. Refusing to replace it.\n' "$public_forwarders_file"
        return 1
    fi

    if [ ! -e "$legacy_public_forwarders_file" ]; then
        run_privileged cp -p "$public_forwarders_file" "$legacy_public_forwarders_file"
        printf 'Preserved the legacy BSDRunner forwarder at %s.\n' "$legacy_public_forwarders_file"
    fi
    run_privileged rm -f "$public_forwarders_file"
    printf 'Removed the legacy duplicate root forwarder from the Unbound include path.\n'
}

configure_public_forwarders() {
    mode="$1"

    if [ "$mode" = "tls" ] && [ ! -r "$ca_bundle_file" ]; then
        printf 'CA certificate bundle not found at %s.\n' "$ca_bundle_file"
        return 1
    fi

    if ! command -v local-unbound-setup >/dev/null 2>&1; then
        printf 'local-unbound-setup is required to configure public forwarding safely.\n'
        return 1
    fi

    if [ "$mode" = "tls" ]; then
        tls_value="YES"
        forwarders="$tls_forwarders"
    else
        tls_value="NO"
        forwarders="$plain_forwarders"
    fi

    if ! retire_output="$(retire_legacy_public_forwarders_config 2>&1)"; then
        printf '%s\n' "$retire_output"
        return 1
    fi

    if ! tls_output="$(run_privileged sysrc "local_unbound_tls=$tls_value" 2>&1)"; then
        printf '%s\n%s\n' "$retire_output" "$tls_output"
        return 1
    fi
    if ! forwarder_output="$(run_privileged sysrc "local_unbound_forwarders=$forwarders" 2>&1)"; then
        printf '%s\n%s\n%s\n' "$retire_output" "$tls_output" "$forwarder_output"
        return 1
    fi
    if ! setup_output="$(run_privileged service local_unbound setup 2>&1)"; then
        printf '%s\n%s\n%s\n%s\n' "$retire_output" "$tls_output" "$forwarder_output" "$setup_output"
        return 1
    fi
    if ! check_output="$(check_unbound_config 2>&1)"; then
        printf '%s\n%s\n%s\n%s\n%s\n' "$retire_output" "$tls_output" "$forwarder_output" "$setup_output" "$check_output"
        return 1
    fi
    if ! restart_output="$(restart_unbound_after_config_change 2>&1)"; then
        printf '%s\n%s\n%s\n%s\n%s\n%s\n' "$retire_output" "$tls_output" "$forwarder_output" "$setup_output" "$check_output" "$restart_output"
        return 1
    fi

    printf '%s\n%s\n%s\n%s\n%s\n%s\n' "$retire_output" "$tls_output" "$forwarder_output" "$setup_output" "$check_output" "$restart_output"
}

emit_resolver_snapshot() {
    state="$(service_state)"
    local_active="$(local_resolver_active)"
    printf '{"ok":true,"service":{"running":%s},"resolver":{"local_active":%s,"nameservers":' \
        "$(if [ "$state" = running ]; then printf true; else printf false; fi)" \
        "$(bool_json "$local_active")"
    nameservers_json
    printf ',"forwarders":'
    forwarders_json
    printf '}}\n'
}

emit_snapshot() {
    state="$(service_state)"
    boot_value="$(sysrc_value local_unbound_enable)"
    local_active="$(local_resolver_active)"
    encrypted_forwarding="$(encrypted_forwarding_enabled)"
    search_domain="$(resolv_search)"
    network_search_domain="$(network_search)"
    last_tone="$(last_result_value tone)"
    last_message="$(last_result_value message)"
    last_timestamp="$(last_result_value timestamp)"
    dnssec_validation="$(dnssec_validation_enabled)"
    dot_connections="$(dot_socket_count)"
    blocked_plain_dns_packets="$(pf_label_packets bsdrunner_plain_dns_block)"
    unbound_plain_dns_packets="$(pf_label_packets bsdrunner_unbound_dns)"
    network_dns_packets="$(pf_label_packets "$pf_network_dns_table")"

    [ -n "$last_tone" ] || last_tone="info"
    [ -n "$last_message" ] || last_message="Loaded DNS cache status."

    printf '{'
    printf '"ok":true,'
    printf '"message":"%s",' "$(printf '%s' "$last_message" | json_escape)"
    printf '"profile_name":"Local DNS Cache",'
    printf '"service":{"name":"local_unbound","state":"%s","running":%s,"available":%s},' \
        "$(printf '%s' "$state" | json_escape)" \
        "$(if [ "$state" = "running" ]; then printf true; else printf false; fi)" \
        "$(if [ "$state" = "unavailable" ]; then printf false; else printf true; fi)"
    printf '"boot":{"local_unbound_enable":"%s","enabled":%s},' \
        "$(printf '%s' "$boot_value" | json_escape)" \
        "$(bool_json "$boot_value")"
    printf '"resolver":{"local_active":%s,"encrypted_forwarding":%s,"ca_bundle":"%s","ca_bundle_available":%s,"search":"%s","network_search":"%s","nameservers":' \
        "$(bool_json "$local_active")" \
        "$(bool_json "$encrypted_forwarding")" \
        "$(printf '%s' "$ca_bundle_file" | json_escape)" \
        "$(if [ -r "$ca_bundle_file" ]; then printf true; else printf false; fi)" \
        "$(printf '%s' "$search_domain" | json_escape)" \
        "$(printf '%s' "$network_search_domain" | json_escape)"
    nameservers_json
    printf ',"network_nameservers":'
    network_nameservers_json
    printf ',"forwarders":'
    forwarders_json
    printf '},'
    printf '"protection":{"pf_available":%s,"pf_running":%s,"profile_enabled":%s,"rules_loaded":%s,"dnssec_validation":%s,"dot_connections":%s,"blocked_plain_dns_packets":%s,"unbound_plain_dns_packets":%s,"network_dns_packets":%s,"temporary_resolvers":' \
        "$(if command -v pfctl >/dev/null 2>&1; then printf true; else printf false; fi)" \
        "$(if pf_running; then printf true; else printf false; fi)" \
        "$(if pf_leak_profile_enabled; then printf true; else printf false; fi)" \
        "$(if pf_dns_rules_loaded; then printf true; else printf false; fi)" \
        "$(bool_json "$dnssec_validation")" \
        "$dot_connections" \
        "$blocked_plain_dns_packets" \
        "$unbound_plain_dns_packets" \
        "$network_dns_packets"
    pf_network_dns_addresses_json
    printf ',"jail_policies":'
    jail_dns_policies_json
    printf '},'
    printf '"tools":{"drill":%s,"local_unbound_setup":%s,"local_unbound_control":%s,"resolvconf":%s},' \
        "$(if command -v drill >/dev/null 2>&1; then printf true; else printf false; fi)" \
        "$(if command -v local-unbound-setup >/dev/null 2>&1; then printf true; else printf false; fi)" \
        "$(if command -v local-unbound-control >/dev/null 2>&1; then printf true; else printf false; fi)" \
        "$(if command -v resolvconf >/dev/null 2>&1; then printf true; else printf false; fi)"
    printf '"last_result":{"tone":"%s","message":"%s","timestamp":"%s"}' \
        "$(printf '%s' "$last_tone" | json_escape)" \
        "$(printf '%s' "$last_message" | json_escape)" \
        "$(printf '%s' "$last_timestamp" | json_escape)"
    printf '}\n'
}

do_enable() {
    if command -v local-unbound-setup >/dev/null 2>&1; then
        if output="$(run_privileged sysrc local_unbound_enable=YES 2>&1 && run_privileged service local_unbound setup 2>&1 && run_privileged service local_unbound start 2>&1)"; then
            write_last_result "success" "Local DNS cache enabled."
            emit_action_result true "Local DNS cache enabled." "$output"
        else
            write_last_result "error" "Unable to enable local DNS cache."
            emit_action_result false "Unable to enable local DNS cache." "$output"
            exit 1
        fi
        return
    fi

    if output="$(run_privileged sysrc local_unbound_enable=YES 2>&1 && run_privileged service local_unbound start 2>&1)"; then
        write_last_result "success" "Local DNS cache enabled."
        emit_action_result true "Local DNS cache enabled." "$output"
    else
        write_last_result "error" "Unable to enable local DNS cache."
        emit_action_result false "Unable to enable local DNS cache." "$output"
        exit 1
    fi
}

do_disable() {
    if output="$(run_privileged service local_unbound stop 2>&1 || true; run_privileged sysrc local_unbound_enable=NO 2>&1)"; then
        write_last_result "warning" "Local DNS cache disabled."
        emit_action_result true "Local DNS cache disabled." "$output"
    else
        write_last_result "error" "Unable to disable local DNS cache."
        emit_action_result false "Unable to disable local DNS cache." "$output"
        exit 1
    fi
}

do_restart() {
    if output="$(run_privileged service local_unbound restart 2>&1)"; then
        write_last_result "success" "Local DNS cache restarted."
        emit_action_result true "Local DNS cache restarted." "$output"
    else
        write_last_result "error" "Unable to restart local DNS cache."
        emit_action_result false "Unable to restart local DNS cache." "$output"
        exit 1
    fi
}

do_flush() {
    if command -v local-unbound-control >/dev/null 2>&1; then
        if output="$(run_privileged local-unbound-control reload 2>&1)"; then
            write_last_result "success" "DNS cache flushed."
            emit_action_result true "DNS cache flushed." "$output"
            return
        fi
    fi

    if output="$(run_privileged service local_unbound restart 2>&1)"; then
        write_last_result "success" "DNS cache restarted to flush cached lookups."
        emit_action_result true "DNS cache restarted to flush cached lookups." "$output"
    else
        write_last_result "error" "Unable to flush DNS cache."
        emit_action_result false "Unable to flush DNS cache." "$output"
        exit 1
    fi
}

do_enable_dot() {
    if output="$(configure_public_forwarders tls 2>&1)"; then
        write_last_result "success" "Encrypted DNS forwarding enabled."
        emit_action_result true "Encrypted DNS forwarding enabled." "$output"
    else
        write_last_result "error" "Unable to enable encrypted DNS forwarding."
        emit_action_result false "Unable to enable encrypted DNS forwarding." "$output"
        exit 1
    fi
}

do_disable_dot() {
    if output="$(configure_public_forwarders plain 2>&1)"; then
        write_last_result "warning" "Encrypted DNS forwarding disabled."
        emit_action_result true "Encrypted DNS forwarding disabled." "$output"
    else
        write_last_result "error" "Unable to disable encrypted DNS forwarding."
        emit_action_result false "Unable to disable encrypted DNS forwarding." "$output"
        exit 1
    fi
}

do_network_dns() {
    pf_output=""
    pf_exception_set=no
    if pf_network_dns_table_available; then
        if ! pf_output="$(replace_network_dns_exception 2>&1)"; then
            write_last_result "error" "Unable to open the temporary Network DNS firewall exception."
            emit_action_result false "Unable to open the temporary Network DNS firewall exception." "$pf_output"
            exit 1
        fi
        pf_exception_set=yes
    fi

    if output="$(write_network_resolv_conf 2>&1)"; then
        write_last_result "warning" "Using network DNS for captive portal or travel."
        emit_action_result true "Using network DNS for captive portal or travel." "$pf_output
$output"
    else
        rollback_output=""
        if [ "$pf_exception_set" = "yes" ]; then
            rollback_output="$(clear_network_dns_exception 2>&1 || true)"
        fi
        write_last_result "error" "Unable to switch to network DNS."
        emit_action_result false "Unable to switch to network DNS." "$output
$rollback_output"
        exit 1
    fi
}

do_local_dns() {
    if command -v local-unbound-setup >/dev/null 2>&1; then
        if output="$(run_privileged sysrc local_unbound_enable=YES 2>&1 && run_privileged service local_unbound setup 2>&1 && run_privileged service local_unbound restart 2>&1)"; then
            if ! pf_output="$(clear_network_dns_exception 2>&1)"; then
                write_last_result "error" "Local DNS cache restored, but the Network DNS firewall exception remains open."
                emit_action_result false "Local DNS cache restored, but the Network DNS firewall exception remains open." "$output
$pf_output"
                exit 1
            fi
            write_last_result "success" "Local DNS cache restored."
            emit_action_result true "Local DNS cache restored." "$output
$pf_output"
        else
            write_last_result "error" "Unable to restore local DNS cache."
            emit_action_result false "Unable to restore local DNS cache." "$output"
            exit 1
        fi
        return
    fi

    tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-local-resolv.XXXXXX")"
    {
        printf '# Generated by BSDRunner DNS Cache.\n'
        printf 'nameserver 127.0.0.1\n'
        printf 'options edns0\n'
    } >"$tmp"

    if output="$(run_privileged install -m 0644 "$tmp" /etc/resolv.conf 2>&1 && run_privileged sysrc local_unbound_enable=YES 2>&1 && run_privileged service local_unbound restart 2>&1)"; then
        rm -f "$tmp"
        if ! pf_output="$(clear_network_dns_exception 2>&1)"; then
            write_last_result "error" "Local DNS cache restored, but the Network DNS firewall exception remains open."
            emit_action_result false "Local DNS cache restored, but the Network DNS firewall exception remains open." "$output
$pf_output"
            exit 1
        fi
        write_last_result "success" "Local DNS cache restored."
        emit_action_result true "Local DNS cache restored." "$output
$pf_output"
    else
        rm -f "$tmp"
        write_last_result "error" "Unable to restore local DNS cache."
        emit_action_result false "Unable to restore local DNS cache." "$output"
        exit 1
    fi
}

do_test() {
    host="${1:-freebsd.org}"
    case "$host" in
        *[!A-Za-z0-9._-]*|""|.*|*..*)
            emit_action_result false "Invalid lookup name." "Use a plain hostname such as freebsd.org."
            exit 1
            ;;
    esac

    server_arg=""
    if [ "$(service_state)" = "running" ]; then
        server_arg="@127.0.0.1"
    fi

    if command -v drill >/dev/null 2>&1; then
        if output="$(drill "$host" $server_arg 2>&1)"; then
            summary="$(printf '%s\n' "$output" | awk -v host="$host" '
                BEGIN {
                    print "Lookup: " host
                }
                /^;; ->>HEADER<</ {
                    for (i = 1; i <= NF; i++) {
                        if ($i ~ /^rcode:/) {
                            value = $(i + 1)
                            gsub(/,/, "", value)
                            print "Status: " value
                        }
                    }
                }
                /^[^;].*[[:space:]]IN[[:space:]](A|AAAA|CNAME)[[:space:]]/ {
                    type = ""
                    value = ""
                    for (i = 1; i <= NF; i++) {
                        if ($i == "IN" && i + 2 <= NF) {
                            type = $(i + 1)
                            value = $(i + 2)
                            break
                        }
                    }
                    if (type != "" && value != "")
                        print type ": " value
                }
                /^;; Query time:/ {
                    print "Query time: " $4 " " $5
                }
                /^;; SERVER:/ {
                    print "Server: " $3
                }
            ')"
            [ -n "$summary" ] || summary="$output"
            rcode="$(printf '%s\n' "$output" | awk '
                /^;; ->>HEADER<</ {
                    for (i = 1; i <= NF; i++) {
                        if ($i ~ /^rcode:/) {
                            value = $(i + 1)
                            gsub(/,/, "", value)
                            print value
                            exit
                        }
                    }
                }
            ')"
            if [ -n "$rcode" ] && [ "$rcode" != "NOERROR" ]; then
                write_last_result "error" "DNS lookup failed."
                emit_action_result false "DNS lookup failed." "$summary"
                exit 1
            fi
            write_last_result "success" "DNS lookup succeeded."
            emit_action_result true "DNS lookup succeeded." "$summary"
        else
            write_last_result "error" "DNS lookup failed."
            emit_action_result false "DNS lookup failed." "$output"
            exit 1
        fi
    elif command -v host >/dev/null 2>&1; then
        if output="$(host "$host" 2>&1)"; then
            write_last_result "success" "DNS lookup succeeded."
            emit_action_result true "DNS lookup succeeded." "$output"
        else
            write_last_result "error" "DNS lookup failed."
            emit_action_result false "DNS lookup failed." "$output"
            exit 1
        fi
    else
        emit_action_result false "No DNS lookup tool found." "Install or expose drill/host in PATH."
        exit 1
    fi
}

do_test_protection() {
    if ! command -v drill >/dev/null 2>&1; then
        write_last_result "error" "DNS protection checks need drill."
        emit_action_result false "DNS protection checks need drill." "Install drill, then run the checks again."
        exit 1
    fi

    failures=0
    details=""

    if local_output="$(drill @127.0.0.1 example.com A 2>&1)" &&
       printf '%s\n' "$local_output" | grep -q 'rcode: NOERROR'; then
        details="Local resolver: PASS"
    else
        details="Local resolver: FAIL"
        failures=$((failures + 1))
    fi

    if pf_running && pf_dns_rules_loaded; then
        details="$details
Firewall rules: ACTIVE"
        if [ "$(pf_network_dns_addresses_json)" != "[]" ]; then
            details="$details
Plain DNS bypass: TEMPORARILY OPEN for Network DNS"
        elif timeout 4 drill @8.8.8.8 example.com A >/dev/null 2>&1; then
            details="$details
Plain DNS bypass: FAIL (direct lookup succeeded)"
            failures=$((failures + 1))
        else
            details="$details
Plain DNS bypass: BLOCKED"
        fi
    else
        details="$details
Firewall rules: INACTIVE
Plain DNS bypass: NOT VERIFIED"
        failures=$((failures + 1))
    fi

    dnssec_good="$(drill -D @127.0.0.1 cloudflare.com A 2>&1 || true)"
    dnssec_bad="$(drill @127.0.0.1 dnssec-failed.org A 2>&1 || true)"
    if printf '%s\n' "$dnssec_good" | grep -Eq '^;; flags:.*[ ;]ad[ ;]' &&
       printf '%s\n' "$dnssec_bad" | grep -q 'rcode: SERVFAIL'; then
        details="$details
DNSSEC validation: PASS"
    else
        details="$details
DNSSEC validation: FAIL"
        failures=$((failures + 1))
    fi

    if [ "$(encrypted_forwarding_enabled)" = "yes" ]; then
        drill @127.0.0.1 "bsdrunner-protection-$(date +%s).example.com" A >/dev/null 2>&1 || true
        dot_connections="$(dot_socket_count)"
        if [ "$dot_connections" -gt 0 ]; then
            details="$details
Upstream transport: DoT active ($dot_connections connections)"
        else
            details="$details
Upstream transport: DoT configured (currently idle)"
        fi
    else
        details="$details
Upstream transport: Plain DNS"
        failures=$((failures + 1))
    fi

    if [ "$failures" -eq 0 ]; then
        write_last_result "success" "DNS protection checks passed."
        emit_action_result true "DNS protection checks passed." "$details"
        return
    fi

    write_last_result "error" "DNS protection checks found a problem."
    emit_action_result false "DNS protection checks found a problem." "$details"
    exit 1
}

case "$action" in
    snapshot)
        emit_snapshot
        ;;
    resolver-snapshot)
        emit_resolver_snapshot
        ;;
    enable)
        do_enable
        ;;
    disable)
        do_disable
        ;;
    restart)
        do_restart
        ;;
    flush)
        do_flush
        ;;
    enable_dot)
        do_enable_dot
        ;;
    disable_dot)
        do_disable_dot
        ;;
    network_dns)
        do_network_dns
        ;;
    local_dns)
        do_local_dns
        ;;
    test)
        do_test "${2:-freebsd.org}"
        ;;
    test_protection)
        do_test_protection
        ;;
    *)
        emit_error "Unknown DNS action: $action"
        exit 1
        ;;
esac
