#!/bin/sh

set -eu
PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin${PATH:+:$PATH}"

action="${1:-snapshot}"
case "$action" in
    snapshot|recover)
        iface_arg="${2:-}"
        ;;
    *)
        iface_arg=""
        ;;
esac
action_arg="${2:-}"
action_secret="${3:-}"
action_bssid="${4:-}"
state_dir="${HOME}/.config/bsdrunner/network"
state_file="$state_dir/last-result.conf"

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

json_string() {
    printf '"%s"' "$(printf '%s' "${1:-}" | json_escape)"
}

run_privileged() {
    if command -v mdo >/dev/null 2>&1; then
        mdo "$@"
    else
        "$@"
    fi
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
    printf '{"ok":%s,"message":%s,"details":%s}\n' \
        "$ok" \
        "$(json_string "$message")" \
        "$(json_string "$details")"
}

valid_lookup_name() {
    case "${1:-}" in
        ''|*[!A-Za-z0-9._:-]*|.*|*..*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

valid_http_url() {
    case "${1:-}" in
        http://*|https://*)
            case "$1" in
                *[[:space:]]*|*'"'*|*'\'*)
                    return 1
                    ;;
                *)
                    return 0
                    ;;
            esac
            ;;
        *)
            return 1
            ;;
    esac
}

valid_join_value() {
    case "${1:-}" in
        *'
'*|*'"'*|*'\'*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

default_iface() {
    route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}'
}

iface_config() {
    LC_ALL=C.UTF-8 ifconfig "$1" 2>/dev/null || true
}

ssid_from_config() {
    printf '%s\n' "${1:-}" | awk '
        {
            line = $0
            if (line ~ /(^|[[:space:]])ssid[[:space:]]/) {
                if (line ~ /^ssid[[:space:]]/)
                    sub(/^ssid[[:space:]]+/, "", line)
                else
                    sub(/^.*[[:space:]]ssid[[:space:]]+/, "", line)
                sub(/[[:space:]]+channel[[:space:]].*$/, "", line)
                sub(/^"/, "", line)
                sub(/"$/, "", line)
                print line
                exit
            }
        }
    '
}

is_wireless_iface() {
    iface_config "$1" | awk '
        /IEEE 802\.11/ { found = 1 }
        {
            for (i = 1; i <= NF; i++) {
                if ($i == "ssid") {
                    found = 1
                }
            }
        }
        END { exit found ? 0 : 1 }
    '
}

wireless_iface() {
    if [ -n "${1:-}" ] && is_wireless_iface "$1"; then
        printf '%s\n' "$1"
        return 0
    fi

    for iface_name in $(ifconfig -l 2>/dev/null); do
        if is_wireless_iface "$iface_name"; then
            printf '%s\n' "$iface_name"
            return 0
        fi
    done

    return 1
}

first_up_iface() {
    for iface_name in $(ifconfig -l 2>/dev/null); do
        if iface_config "$iface_name" | awk '/inet /{found=1} END{exit found ? 0 : 1}'; then
            printf '%s\n' "$iface_name"
            return 0
        fi
    done
    return 1
}

active_iface() {
    [ -n "$iface_arg" ] && {
        printf '%s\n' "$iface_arg"
        return
    }
    default_iface || wireless_iface || first_up_iface || true
}

json_bool() {
    if "$@" >/dev/null 2>&1; then
        printf 'true'
    else
        printf 'false'
    fi
}

band_for_channel() {
    case "${1:-}" in
        ''|*[!0-9]*)
            printf 'unknown'
            ;;
        1|2|3|4|5|6|7|8|9|10|11|12|13|14)
            printf '2.4 GHz'
            ;;
        *)
            printf '5 GHz'
            ;;
    esac
}

scan_networks() {
    scan_iface="$1"

    # ifconfig can truncate non-ASCII names into hexadecimal. Prefer the full
    # wpa_cli name for those entries, then keep ifconfig signal information for
    # the remaining access points.
    wpa_scan="$(wpa_cli -i "$scan_iface" scan_results 2>/dev/null || true)"
    format_wpa_scan() {
        only_escaped="$1"
        printf '%s\n' "$wpa_scan" |
        awk -F '\t' -v escaped="$only_escaped" 'NR > 1 && (escaped != "yes" || $5 ~ /\\x[[:xdigit:]][[:xdigit:]]/) {print}' |
        sh "$(dirname "$0")/bsdrunner-wifi-decode.sh" |
        awk -F '\t' '
        function channel(freq) {
            if (freq == 2484)
                return 14
            if (freq >= 2412 && freq <= 2472)
                return int((freq - 2407) / 5)
            if (freq >= 5000 && freq <= 5900)
                return int((freq - 5000) / 5)
            return "?"
        }

        NF >= 5 {
            ssid = $5
            for (i = 6; i <= NF; i++)
                ssid = ssid "\t" $i
            if (ssid == "")
                ssid = "(hidden)"
            flags = $4
            gsub(/\]\[/, " ", flags)
            gsub(/[][]/, "", flags)
            printf "%s %s %s 54M %s:-96 100 %s\n", ssid, $1, channel($2), $3, flags
        }
        '
    }
    format_wpa_scan yes
    ifconfig "$scan_iface" list scan 2>/dev/null || true
    format_wpa_scan all
}

emit_scan_json() {
    scan_iface="$1"

    if [ -z "$scan_iface" ]; then
        printf '[]'
        return
    fi

    scan_networks "$scan_iface" |
    awk '
        BEGIN { first = 1 }

        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }

        function band(value) {
            if (value ~ /^[0-9]+$/ && value >= 1 && value <= 14)
                return "2.4 GHz"
            if (value ~ /^[0-9]+$/)
                return "5 GHz"
            return "unknown"
        }

        function hotspot(value, lower) {
            lower = tolower(value)
            return lower ~ /(^|[^[:alnum:]])(iphone|ipad|android|pixel|galaxy|hotspot|tether|mobile)([^[:alnum:]]|$)/
        }

        /^SSID[[:space:]]/ { next }
        {
            bssid_index = 0
            for (i = 1; i <= NF; i++) {
                if ($i ~ /^([[:xdigit:]][[:xdigit:]]:){5}[[:xdigit:]][[:xdigit:]]$/) {
                    bssid_index = i
                    break
                }
            }
            if (bssid_index == 0)
                next

            ssid = ""
            for (i = 1; i < bssid_index; i++)
                ssid = ssid (ssid == "" ? "" : " ") $i
            if (ssid == "")
                ssid = "(hidden)"

            bssid = $bssid_index
            if (seen[bssid]++)
                next

            channel = $(bssid_index + 1)
            rate = $(bssid_index + 2)
            signal_noise = $(bssid_index + 3)
            split(signal_noise, sn, ":")
            signal = sn[1]
            noise = sn[2]
            caps = ""
            for (i = bssid_index + 6; i <= NF; i++)
                caps = caps (caps == "" ? "" : " ") $i

            if (first)
                first = 0
            else
                printf ","
            printf "{\"ssid\":\"%s\",\"bssid\":\"%s\",\"channel\":\"%s\",\"band\":\"%s\",\"rate\":\"%s\",\"signal\":\"%s\",\"noise\":\"%s\",\"caps\":\"%s\",\"hotspot\":%s}", esc(ssid), esc(bssid), esc(channel), band(channel), esc(rate), esc(signal), esc(noise), esc(caps), hotspot(ssid) ? "true" : "false"
        }
        END { }
    ' |
    awk 'BEGIN { printf "[" } { printf "%s", $0 } END { printf "]" }'
}

emit_log_json() {
    if [ ! -r /var/log/messages ]; then
        printf '[]'
        return
    fi

    tail -n 240 /var/log/messages 2>/dev/null |
    awk '
        /wlan[0-9]|iwlwifi|wpa_supplicant|dhclient/ {
            lines[++count] = $0
            if (count > 60) {
                for (i = 2; i <= count; i++)
                    lines[i - 1] = lines[i]
                count = 60
            }
        }
        END {
            printf "["
            for (i = 1; i <= count; i++) {
                line = lines[i]
                gsub(/\\/, "\\\\", line)
                gsub(/"/, "\\\"", line)
                if (i > 1)
                    printf ","
                printf "\"%s\"", line
            }
            printf "]"
        }
    '
}

emit_configured_printers_json() {
    if ! command -v lpstat >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    lpstat -v 2>/dev/null |
    awk '
        BEGIN { first = 1 }

        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }

        /^device for / {
            name = $3
            sub(/:$/, "", name)
            uri = substr($0, index($0, ": ") + 2)

            if (!first)
                printf ","
            first = 0
            printf "{\"name\":\"%s\",\"uri\":\"%s\"}", esc(name), esc(uri)
        }
    ' |
    awk 'BEGIN { printf "[" } { printf "%s", $0 } END { printf "]" }'
}

emit_ippfind_json() {
    if ! command -v ippfind >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    timeout 5 ippfind 2>/dev/null |
    awk '
        BEGIN { first = 1 }

        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }

        NF > 0 {
            if (!first)
                printf ","
            first = 0
            printf "\"%s\"", esc($0)
        }
    ' |
    awk 'BEGIN { printf "[" } { printf "%s", $0 } END { printf "]" }'
}

emit_avahi_printers_json() {
    if ! command -v avahi-browse >/dev/null 2>&1; then
        printf '[]'
        return
    fi

    timeout 5 avahi-browse -rt _ipp._tcp 2>/dev/null |
    awk '
        BEGIN { first = 1 }

        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }

        function value_for(key, source,    pattern, start, rest, stop) {
            pattern = "\"" key "="
            start = index(source, pattern)
            if (start == 0)
                return ""
            rest = substr(source, start + length(pattern))
            stop = index(rest, "\"")
            if (stop > 0)
                return substr(rest, 1, stop - 1)
            stop = index(rest, " ")
            if (stop > 0)
                return substr(rest, 1, stop - 1)
            return rest
        }

        function reset_record() {
            service = ""
            iface = ""
            proto = ""
            hostname = ""
            address = ""
            port = ""
            txt = ""
            type = "_ipp._tcp"
            printer_type = ""
            admin_url = ""
            resource = ""
            color = ""
            duplex = ""
            scan = ""
        }

        function emit_record(    key) {
            if (service == "")
                return
            key = service "|" address "|" hostname
            if (seen[key])
                return
            seen[key] = 1

            if (txt != "") {
                printer_type = value_for("ty", txt)
                admin_url = value_for("adminurl", txt)
                resource = value_for("rp", txt)
                color = value_for("Color", txt)
                duplex = value_for("Duplex", txt)
                scan = value_for("Scan", txt)
            }

            if (!first)
                printf ","
            first = 0
            printf "{\"name\":\"%s\",\"iface\":\"%s\",\"protocol\":\"%s\",\"hostname\":\"%s\",\"address\":\"%s\",\"port\":\"%s\",\"type\":\"%s\",\"admin_url\":\"%s\",\"resource\":\"%s\",\"color\":\"%s\",\"duplex\":\"%s\",\"scan\":\"%s\",\"txt\":\"%s\"}", esc(service), esc(iface), esc(proto), esc(hostname), esc(address), esc(port), esc(printer_type), esc(admin_url), esc(resource), esc(color), esc(duplex), esc(scan), esc(txt)
        }

        /^= / {
            emit_record()
            reset_record()
            iface = $2
            proto = $3
            for (i = 4; i <= NF - 2; i++)
                service = service (service == "" ? "" : " ") $i
            next
        }

        /^[[:space:]]+hostname = / {
            hostname = $0
            sub(/^.*\[/, "", hostname)
            sub(/\].*$/, "", hostname)
            next
        }

        /^[[:space:]]+address = / {
            address = $0
            sub(/^.*\[/, "", address)
            sub(/\].*$/, "", address)
            next
        }

        /^[[:space:]]+port = / {
            port = $0
            sub(/^.*\[/, "", port)
            sub(/\].*$/, "", port)
            next
        }

        /^[[:space:]]+txt = / {
            txt = $0
            sub(/^[[:space:]]+txt = /, "", txt)
            next
        }

        END {
            emit_record()
        }
    ' |
    awk 'BEGIN { printf "[" } { printf "%s", $0 } END { printf "]" }'
}

emit_printers_json() {
    printf '{"available":{"lpstat":%s,"ippfind":%s,"avahi_browse":%s},"configured":' \
        "$(json_bool command -v lpstat)" \
        "$(json_bool command -v ippfind)" \
        "$(json_bool command -v avahi-browse)"
    emit_configured_printers_json
    printf ',"ipp_uris":'
    emit_ippfind_json
    printf ',"discovered":'
    emit_avahi_printers_json
    printf '}'
}

emit_resolver_json() {
    if [ ! -r /etc/resolv.conf ]; then
        printf '[]'
        return
    fi

    awk '
        function esc(value) {
            gsub(/\\/, "\\\\", value)
            gsub(/"/, "\\\"", value)
            return value
        }
        $1 == "nameserver" && $2 != "" {
            if (!first)
                first = 1
            else
                printf ","
            printf "\"%s\"", esc($2)
        }
    ' /etc/resolv.conf |
    awk 'BEGIN { printf "[" } { printf "%s", $0 } END { printf "]" }'
}

dns_check_object() {
    host="$1"

    if ! command -v drill >/dev/null 2>&1; then
        printf '{"host":%s,"ok":false,"rcode":%s,"cname":%s,"address":%s,"server":%s,"classification":%s}' \
            "$(json_string "$host")" \
            "$(json_string "unavailable")" \
            "$(json_string "")" \
            "$(json_string "")" \
            "$(json_string "")" \
            "$(json_string "drill unavailable")"
        return
    fi

    output="$(drill "$host" 2>&1 || true)"
    rcode="$(printf '%s\n' "$output" | awk -F 'rcode: ' '/rcode:/{ split($2, parts, ","); print parts[1]; exit }')"
    cname="$(printf '%s\n' "$output" | awk '{ for (i = 1; i <= NF; i++) if ($i == "CNAME" && (i + 1) <= NF) { print $(i + 1); exit } }')"
    address="$(printf '%s\n' "$output" | awk '{ for (i = 1; i <= NF; i++) if ($i == "A" && (i + 1) <= NF) { print $(i + 1); exit } }')"
    server="$(printf '%s\n' "$output" | awk '/^;; SERVER:/{ print $3; exit }')"
    combined="$(printf '%s %s %s\n' "$host" "$cname" "$address")"
    classification="normal"

    case "$combined" in
        *restrictmoderate.youtube.com*)
            classification="youtube moderate"
            ;;
        *restrict.youtube.com*)
            classification="youtube strict"
            ;;
    esac

    if [ "$rcode" = "NOERROR" ] && { [ -n "$cname" ] || [ -n "$address" ]; }; then
        ok=true
    else
        ok=false
    fi

    printf '{"host":%s,"ok":%s,"rcode":%s,"cname":%s,"address":%s,"server":%s,"classification":%s}' \
        "$(json_string "$host")" \
        "$ok" \
        "$(json_string "$rcode")" \
        "$(json_string "$cname")" \
        "$(json_string "$address")" \
        "$(json_string "$server")" \
        "$(json_string "$classification")"
}

drill_lookup() {
    host="${1:-}"

    if ! valid_lookup_name "$host"; then
        write_last_result error "Invalid DNS lookup name."
        emit_action_result false "Invalid DNS lookup name." "$host"
        exit 1
    fi

    if ! command -v drill >/dev/null 2>&1; then
        write_last_result error "drill is not installed."
        emit_action_result false "drill is not installed." ""
        exit 1
    fi

    output="$(drill "$host" 2>&1 || true)"
    rcode="$(printf '%s\n' "$output" | awk -F 'rcode: ' '/rcode:/{ split($2, parts, ","); print parts[1]; exit }')"
    cname="$(printf '%s\n' "$output" | awk '{ for (i = 1; i <= NF; i++) if ($i == "CNAME" && (i + 1) <= NF) { print $(i + 1); exit } }')"
    address="$(printf '%s\n' "$output" | awk '{ for (i = 1; i <= NF; i++) if ($i == "A" && (i + 1) <= NF) { print $(i + 1); exit } }')"
    server="$(printf '%s\n' "$output" | awk '/^;; SERVER:/{ print $3; exit }')"

    details="Host: $host
Rcode: ${rcode:-unknown}
Server: ${server:-unknown}"
    [ -n "$cname" ] && details="${details}
CNAME: $cname"
    [ -n "$address" ] && details="${details}
Address: $address"
    details="${details}

$output"

    if [ "$rcode" = "NOERROR" ] && { [ -n "$cname" ] || [ -n "$address" ]; }; then
        write_last_result success "DNS lookup completed."
        emit_action_result true "DNS lookup completed." "$details"
    else
        write_last_result warning "DNS lookup returned no address."
        emit_action_result false "DNS lookup returned no address." "$details"
        exit 1
    fi
}

ping_host() {
    host="${1:-}"

    if ! valid_lookup_name "$host"; then
        write_last_result error "Invalid ping host."
        emit_action_result false "Invalid ping host." "$host"
        exit 1
    fi

    if ! command -v ping >/dev/null 2>&1; then
        write_last_result error "ping is not installed."
        emit_action_result false "ping is not installed." ""
        exit 1
    fi

    output="$(timeout 8 ping -c 4 "$host" 2>&1 || true)"
    transmitted="$(printf '%s\n' "$output" | awk -F ' packets transmitted' '/packets transmitted/{print $1; exit}')"
    received="$(printf '%s\n' "$output" | awk -F ', ' '/packets transmitted/{for (i = 1; i <= NF; i++) if ($i ~ /packets received/) { sub(/ packets received/, "", $i); print $i; exit }}')"
    loss="$(printf '%s\n' "$output" | awk -F ', ' '/packet loss/{for (i = 1; i <= NF; i++) if ($i ~ /packet loss/) { print $i; exit }}')"
    rtt="$(printf '%s\n' "$output" | awk -F ' = ' '/round-trip|rtt/{print $2; exit}')"

    details="Host: $host"
    [ -n "$transmitted" ] && details="${details}
Transmitted: $transmitted"
    [ -n "$received" ] && details="${details}
Received: $received"
    [ -n "$loss" ] && details="${details}
Loss: $loss"
    [ -n "$rtt" ] && details="${details}
Round trip: $rtt"
    details="${details}

$output"

    if [ "${received:-0}" != "0" ]; then
        write_last_result success "Ping completed."
        emit_action_result true "Ping completed." "$details"
    else
        write_last_result warning "Ping returned no replies."
        emit_action_result false "Ping returned no replies." "$details"
        exit 1
    fi
}

trace_route() {
    host="${1:-}"

    if ! valid_lookup_name "$host"; then
        write_last_result error "Invalid traceroute host."
        emit_action_result false "Invalid traceroute host." "$host"
        exit 1
    fi

    if ! command -v traceroute >/dev/null 2>&1; then
        write_last_result error "traceroute is not installed."
        emit_action_result false "traceroute is not installed." ""
        exit 1
    fi

    output="$(timeout 20 traceroute -m 12 "$host" 2>&1 || true)"
    hop_count="$(printf '%s\n' "$output" | awk '/^[[:space:]]*[0-9]+[[:space:]]/ { count++ } END { print count + 0 }')"
    last_hop="$(printf '%s\n' "$output" | awk '/^[[:space:]]*[0-9]+[[:space:]]/ { line = $0 } END { print line }')"

    details="Host: $host"
    [ -n "$hop_count" ] && details="${details}
Hops shown: $hop_count"
    [ -n "$last_hop" ] && details="${details}
Last hop: $last_hop"
    details="${details}

$output"

    if [ "$hop_count" -gt 0 ]; then
        write_last_result success "Traceroute completed."
        emit_action_result true "Traceroute completed." "$details"
    else
        write_last_result warning "Traceroute returned no hops."
        emit_action_result false "Traceroute returned no hops." "$details"
        exit 1
    fi
}

http_check() {
    url="${1:-}"

    if ! valid_http_url "$url"; then
        write_last_result error "Invalid HTTP URL."
        emit_action_result false "Invalid HTTP URL." "$url"
        exit 1
    fi

    if command -v curl >/dev/null 2>&1; then
        headers_tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-network-http.XXXXXX")"
        if output="$(timeout 20 curl -L -sS -o /dev/null -D "$headers_tmp" -w 'HTTP status: %{http_code}
Effective URL: %{url_effective}
Remote IP: %{remote_ip}
Content type: %{content_type}
Download size: %{size_download}
Total time: %{time_total}s
' "$url" 2>&1)"; then
            rc=0
        else
            rc=$?
        fi

        status="$(printf '%s\n' "$output" | awk -F ': ' '/^HTTP status:/{print $2; exit}')"
        details="URL: $url
Tool: curl"
        [ -n "$output" ] && details="${details}

$output"
        if [ -s "$headers_tmp" ]; then
            details="${details}
Response headers:
$(awk 'NF > 0 { print }' "$headers_tmp" | tail -40)"
        fi
        rm -f "$headers_tmp"

        if [ "$rc" -eq 0 ] && [ -n "$status" ] && [ "$status" -ge 200 ] && [ "$status" -lt 400 ]; then
            write_last_result success "HTTP check completed."
            emit_action_result true "HTTP check completed." "$details"
        else
            write_last_result warning "HTTP check returned a warning."
            emit_action_result false "HTTP check returned a warning." "$details"
            exit 1
        fi
        return
    fi

    if ! command -v fetch >/dev/null 2>&1; then
        write_last_result error "Neither curl nor fetch is installed."
        emit_action_result false "Neither curl nor fetch is installed." ""
        exit 1
    fi

    if output="$(timeout 20 fetch -qo /dev/null "$url" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    details="URL: $url
Tool: fetch"
    [ -n "$output" ] && details="${details}

$output"

    if [ "$rc" -eq 0 ]; then
        write_last_result success "HTTP check completed."
        emit_action_result true "HTTP check completed." "$details"
    else
        write_last_result warning "HTTP check returned a warning."
        emit_action_result false "HTTP check returned a warning." "$details"
        exit 1
    fi
}

port_check() {
    target="${1:-}"

    case "$target" in
        *:*)
            host="${target%:*}"
            port="${target##*:}"
            ;;
        *)
            host=""
            port=""
            ;;
    esac

    if ! valid_lookup_name "$host" || [ -z "$port" ] || [ "$port" != "$(printf '%s' "$port" | tr -cd '0-9')" ] || [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
        write_last_result error "Invalid port target."
        emit_action_result false "Invalid port target." "$target"
        exit 1
    fi

    if ! command -v nc >/dev/null 2>&1; then
        write_last_result error "nc is not installed."
        emit_action_result false "nc is not installed." ""
        exit 1
    fi

    if output="$(timeout 8 nc -vz -w 3 "$host" "$port" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    details="Target: $host:$port
Tool: nc"
    [ -n "$output" ] && details="${details}

$output"

    if [ "$rc" -eq 0 ]; then
        write_last_result success "Port is reachable."
        emit_action_result true "Port is reachable." "$details"
    else
        write_last_result warning "Port is not reachable."
        emit_action_result false "Port is not reachable." "$details"
        exit 1
    fi
}

emit_dns_policy_json() {
    checks_tmp="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-network-dns.XXXXXX")"
    trap 'rm -f "$checks_tmp"' EXIT HUP INT TERM

    for host in www.youtube.com m.youtube.com youtubei.googleapis.com google.com; do
        dns_check_object "$host" >>"$checks_tmp"
        printf '\n' >>"$checks_tmp"
    done

    if grep -q '"classification":"youtube strict"' "$checks_tmp"; then
        status="Diagnostics warning"
        tone="warning"
        summary="This network appears to enforce YouTube Restricted Mode through DNS."
    elif grep -q '"classification":"youtube moderate"' "$checks_tmp"; then
        status="Diagnostics warning"
        tone="warning"
        summary="This network appears to enforce YouTube moderate Restricted Mode through DNS."
    elif grep -q '"ok":false' "$checks_tmp"; then
        status="Diagnostics warning"
        tone="warning"
        summary="One or more DNS checks failed."
    else
        status="Diagnostics healthy"
        tone="success"
        summary="The checked hostnames resolved normally."
    fi

    printf '{"available":%s,"status":%s,"tone":%s,"summary":%s,"resolvers":' \
        "$(json_bool command -v drill)" \
        "$(json_string "$status")" \
        "$(json_string "$tone")" \
        "$(json_string "$summary")"
    emit_resolver_json
    printf ',"checks":['
    awk '
        NF > 0 {
            if (seen)
                printf ","
            seen = 1
            printf "%s", $0
        }
    ' "$checks_tmp"
    printf ']}'
}

bluetooth_node() {
    hccontrol read_node_list 2>/dev/null | awk '$1 ~ /^[[:alnum:]_]+hci$/ { print $1; exit }'
}

bluetooth_scan_flags() {
    hccontrol -n "$1" read_scan_enable 2>/dev/null | sed -n 's/.*\[0x\([0-3]\)\].*/\1/p' | head -n 1
}

emit_bluetooth_json() {
    bt_node="$(bluetooth_node)"
    bt_flags=""
    [ -z "$bt_node" ] || bt_flags="$(bluetooth_scan_flags "$bt_node")"
    case "$bt_flags" in
        0|2) printf '{"available":true,"discoverable":false,"node":%s}' "$(json_string "$bt_node")" ;;
        1|3) printf '{"available":true,"discoverable":true,"node":%s}' "$(json_string "$bt_node")" ;;
        *) printf '{"available":false,"discoverable":false,"node":%s}' "$(json_string "$bt_node")" ;;
    esac
}

set_bluetooth_visibility() {
    case "$1" in
        show) bt_visibility_bit=1; bt_message="Bluetooth is visible to nearby devices." ;;
        hide) bt_visibility_bit=0; bt_message="Bluetooth is hidden from nearby devices." ;;
        *) emit_action_result false "Invalid Bluetooth visibility setting." ""; return 1 ;;
    esac
    bt_node="$(bluetooth_node)"
    bt_flags=""
    [ -z "$bt_node" ] || bt_flags="$(bluetooth_scan_flags "$bt_node")"
    case "$bt_flags" in
        0|1|2|3) ;;
        *) emit_action_result false "Bluetooth is unavailable." "Check that the Bluetooth controller is powered on."; return 1 ;;
    esac
    bt_target=$(( (bt_flags & 2) | bt_visibility_bit ))
    if [ "$bt_target" -ne "$bt_flags" ]; then
        if ! bt_output="$(run_privileged hccontrol -n "$bt_node" write_scan_enable "$bt_target" 2>&1)"; then
            emit_action_result false "Could not change Bluetooth visibility." "$bt_output"
            return 1
        fi
    fi
    bt_actual="$(bluetooth_scan_flags "$bt_node")"
    if [ "$bt_actual" != "$bt_target" ]; then
        emit_action_result false "Could not confirm Bluetooth visibility." "The controller did not report the requested setting."
        return 1
    fi
    write_last_result success "$bt_message"
    emit_action_result true "$bt_message" ""
}

emit_snapshot() {
    iface="$(active_iface)"
    ifconfig_output=""
    [ -n "$iface" ] && ifconfig_output="$(iface_config "$iface")"

    ipv4="$(printf '%s\n' "$ifconfig_output" | awk '/inet /{print $2; exit}')"
    ipv6="$(printf '%s\n' "$ifconfig_output" | awk '/inet6 / && $2 !~ /^fe80:/{print $2; exit}')"
    status="$(printf '%s\n' "$ifconfig_output" | awk '/status:/{print $2; exit}')"
    ssid="$(ssid_from_config "$ifconfig_output")"
    bssid="$(printf '%s\n' "$ifconfig_output" | awk '{for (i=1;i<=NF;i++) if ($i=="bssid") {print $(i+1); exit}}')"
    channel="$(printf '%s\n' "$ifconfig_output" | awk '{for (i=1;i<=NF;i++) if ($i=="channel") {print $(i+1); exit}}')"
    band="$(band_for_channel "$channel")"
    authmode="$(printf '%s\n' "$ifconfig_output" | awk '{for (i=1;i<=NF;i++) if ($i=="authmode") {print $(i+1); exit}}')"
    parent_iface="$(printf '%s\n' "$ifconfig_output" | awk '/parent interface:/{print $3; exit}')"
    media="$(printf '%s\n' "$ifconfig_output" | awk -F ': ' '/media:/{print $2; exit}')"
    roaming="$(printf '%s\n' "$ifconfig_output" | awk '{for (i=1;i<=NF;i++) if ($i=="roaming") {print $(i+1); exit}}')"
    profile_bssid="$(wpa_cli -i "$iface" list_networks 2>/dev/null | awk -F '\t' '$4 ~ /\[CURRENT\]/ { print $3; exit }')"
    router="$(netstat -rn -f inet 2>/dev/null | awk '$1 == "default" { print $2; exit }')"
    route_iface="$(netstat -rn -f inet 2>/dev/null | awk '$1 == "default" { print $4; exit }')"
    last_tone="$(last_result_value tone)"
    last_message="$(last_result_value message)"
    last_timestamp="$(last_result_value timestamp)"

    printf '{'
    printf '"ok":true,'
    printf '"interface":{"name":%s,"ipv4":%s,"ipv6":%s,"status":%s,"ssid":%s,"bssid":%s,"profile_bssid":%s,"channel":%s,"band":%s,"authmode":%s,"parent":%s,"media":%s,"roaming":%s},' \
        "$(json_string "$iface")" \
        "$(json_string "$ipv4")" \
        "$(json_string "$ipv6")" \
        "$(json_string "$status")" \
        "$(json_string "$ssid")" \
        "$(json_string "$bssid")" \
        "$(json_string "$profile_bssid")" \
        "$(json_string "$channel")" \
        "$(json_string "$band")" \
        "$(json_string "$authmode")" \
        "$(json_string "$parent_iface")" \
        "$(json_string "$media")" \
        "$(json_string "$roaming")"
    printf '"route":{"gateway":%s,"interface":%s},' "$(json_string "$router")" "$(json_string "$route_iface")"
    printf '"bluetooth":'
    emit_bluetooth_json
    printf ','
    printf '"tools":{"mdo":%s,"wpa_supplicant":%s,"dhclient":%s,"rofi":%s},' \
        "$(json_bool command -v mdo)" \
        "$(json_bool command -v wpa_supplicant)" \
        "$(json_bool command -v dhclient)" \
        "$(json_bool command -v rofi)"
    printf '"last_result":{"tone":%s,"message":%s,"timestamp":%s},' \
        "$(json_string "${last_tone:-info}")" \
        "$(json_string "${last_message:-No network action has run yet.}")" \
        "$(json_string "$last_timestamp")"
    printf '"scan":'
    emit_scan_json "$iface"
    printf ',"logs":'
    emit_log_json
    printf ',"dns_policy":'
    emit_dns_policy_json
    printf ',"printers":'
    emit_printers_json
    printf '}\n'
}

recover_network() {
    iface="$(active_iface)"

    if [ -z "$iface" ]; then
        write_last_result error "No wireless interface found."
        emit_action_result false "No wireless interface found." ""
        exit 1
    fi

    output=""
    failed=no

    append_output() {
        label="$1"
        details="$2"

        [ -n "$output" ] && output="${output}
"
        output="${output}${label}"
        [ -n "$details" ] && output="${output}
$details"
    }

    run_step() {
        label="$1"
        shift

        if step_output="$(run_privileged "$@" 2>&1)"; then
            append_output "$label" "$step_output"
        else
            failed=yes
            append_output "Failed: $label" "$step_output"
        fi
    }

    run_step "Brought $iface down" ifconfig "$iface" down
    run_step "Restarted wpa_supplicant for $iface" service wpa_supplicant restart "$iface"
    run_step "Brought $iface up" ifconfig "$iface" up
    run_step "Restarted dhclient for $iface" service dhclient restart "$iface"
    run_step "Restarted netif for $iface" service netif restart "$iface"
    run_step "Restarted routing" service routing restart

    if [ "$failed" = "yes" ]; then
        write_last_result warning "Network recovery finished with warnings."
        emit_action_result false "Network recovery finished with warnings." "$output"
        exit 1
    fi

    write_last_result success "Network recovery completed."
    emit_action_result true "Network recovery completed." "$output"
}

rescan_networks() {
    iface="$(wireless_iface || active_iface)"

    if [ -z "$iface" ]; then
        write_last_result error "No wireless interface found."
        emit_action_result false "No wireless interface found." ""
        exit 1
    fi

    scan_output=""
    if wpa_output="$(run_privileged wpa_cli -i "$iface" scan 2>&1)"; then
        scan_output="wpa_cli scan:
$wpa_output"
        sleep 2
    else
        scan_output="wpa_cli scan failed:
$wpa_output"
    fi

    if ifconfig_output="$(run_privileged ifconfig "$iface" scan 2>&1)"; then
        scan_output="${scan_output}
ifconfig scan:
$ifconfig_output"
        write_last_result success "Wireless scan refreshed."
        emit_action_result true "Wireless scan refreshed." "$scan_output"
    else
        write_last_result warning "Wireless scan finished with warnings."
        emit_action_result false "Wireless scan finished with warnings." "$scan_output
$ifconfig_output"
        exit 1
    fi
}

pin_network() {
    target_ssid="${1:-}"
    target_bssid="${2:-}"
    iface="$(wireless_iface || active_iface)"

    if [ -z "$iface" ]; then
        write_last_result error "No wireless interface found."
        emit_action_result false "No wireless interface found." ""
        exit 1
    fi

    if [ -z "$target_ssid" ] || [ "$target_ssid" = "(hidden)" ] || [ -z "$target_bssid" ] || ! valid_join_value "$target_ssid" || ! valid_join_value "$target_bssid"; then
        write_last_result error "Invalid Wi-Fi pin selection."
        emit_action_result false "Invalid Wi-Fi pin selection." "$target_ssid"
        exit 1
    fi

    network_id="$(wpa_cli -i "$iface" list_networks 2>/dev/null | sh "$(dirname "$0")/bsdrunner-wifi-decode.sh" | awk -F '\t' -v ssid="$target_ssid" '$2 == ssid { print $1; exit }')"
    previous_bssid="$(wpa_cli -i "$iface" list_networks 2>/dev/null | sh "$(dirname "$0")/bsdrunner-wifi-decode.sh" | awk -F '\t' -v ssid="$target_ssid" '$2 == ssid { print $3; exit }')"
    if [ -z "$network_id" ]; then
        write_last_result error "Wi-Fi network is not saved."
        emit_action_result false "Wi-Fi network is not saved." "$target_ssid"
        exit 1
    fi

    output="Target: $target_ssid
BSSID: $target_bssid"

    rollback_pin() {
        run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "${previous_bssid:-any}" >/dev/null 2>&1 || true
        run_privileged wpa_cli -i "$iface" select_network "$network_id" >/dev/null 2>&1 || true
        run_privileged wpa_cli -i "$iface" reassociate >/dev/null 2>&1 || true
    }

    if ! pin_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "$target_bssid" 2>&1)"; then
        write_last_result error "Could not pin Wi-Fi access point."
        emit_action_result false "Could not pin Wi-Fi access point." "$output
$pin_output"
        exit 1
    fi
    output="${output}
Pinned saved profile $network_id.
$pin_output"

    current_ssid="$(ssid_from_config "$(iface_config "$iface")")"
    if [ "$current_ssid" = "$target_ssid" ]; then
        select_output="$(run_privileged wpa_cli -i "$iface" select_network "$network_id" 2>&1 || true)"
        run_privileged wpa_cli -i "$iface" reassociate >/dev/null 2>&1 || true
        output="${output}
Selected network.
$select_output"

        pinned=no
        for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
            current="$(iface_config "$iface")"
            current_bssid="$(printf '%s\n' "$current" | awk '{for (i=1;i<=NF;i++) if ($i=="bssid") {print $(i+1); exit}}')"
            current_status="$(printf '%s\n' "$current" | awk '/status:/{print $2; exit}')"
            if [ "$current_bssid" = "$target_bssid" ] && [ "$current_status" = "associated" ]; then
                pinned=yes
                break
            fi
            sleep 1
        done

        if [ "$pinned" != "yes" ]; then
            rollback_pin
            write_last_result warning "Wi-Fi pin failed; restored previous BSSID."
            emit_action_result false "Wi-Fi pin failed; restored previous BSSID." "$output"
            exit 1
        fi
    fi

    save_output="$(run_privileged wpa_cli -i "$iface" save_config 2>&1 || true)"
    output="${output}
Saved Wi-Fi configuration.
$save_output"

    write_last_result success "Pinned $target_ssid to $target_bssid."
    emit_action_result true "Pinned $target_ssid to $target_bssid." "$output"
}

unpin_network() {
    target_ssid="${1:-}"
    iface="$(wireless_iface || active_iface)"

    if [ -z "$iface" ]; then
        write_last_result error "No wireless interface found."
        emit_action_result false "No wireless interface found." ""
        exit 1
    fi

    if [ -z "$target_ssid" ] || [ "$target_ssid" = "(hidden)" ] || ! valid_join_value "$target_ssid"; then
        write_last_result error "Invalid Wi-Fi unpin selection."
        emit_action_result false "Invalid Wi-Fi unpin selection." "$target_ssid"
        exit 1
    fi

    network_id="$(wpa_cli -i "$iface" list_networks 2>/dev/null | sh "$(dirname "$0")/bsdrunner-wifi-decode.sh" | awk -F '\t' -v ssid="$target_ssid" '$2 == ssid { print $1; exit }')"
    if [ -z "$network_id" ]; then
        write_last_result error "Wi-Fi network is not saved."
        emit_action_result false "Wi-Fi network is not saved." "$target_ssid"
        exit 1
    fi

    output="Target: $target_ssid"
    unpin_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid any 2>&1 || true)"
    save_output="$(run_privileged wpa_cli -i "$iface" save_config 2>&1 || true)"
    output="${output}
Set BSSID to any.
$unpin_output
Saved Wi-Fi configuration.
$save_output"

    write_last_result success "Unpinned $target_ssid."
    emit_action_result true "Unpinned $target_ssid." "$output"
}

join_network() {
    target_ssid="${1:-}"
    passphrase="${2:-}"
    target_bssid="${3:-}"
    iface="$(wireless_iface || active_iface)"

    if [ -z "$iface" ]; then
        write_last_result error "No wireless interface found."
        emit_action_result false "No wireless interface found." ""
        exit 1
    fi

    if [ -z "$target_ssid" ] || [ "$target_ssid" = "(hidden)" ] || ! valid_join_value "$target_ssid" || ! valid_join_value "$passphrase" || ! valid_join_value "$target_bssid"; then
        write_last_result error "Invalid Wi-Fi network selection."
        emit_action_result false "Invalid Wi-Fi network selection." "$target_ssid"
        exit 1
    fi

    networks="$(wpa_cli -i "$iface" list_networks 2>/dev/null | sh "$(dirname "$0")/bsdrunner-wifi-decode.sh")"
    old_network="$(printf '%s\n' "$networks" | awk -F '\t' '$4 ~ /\[CURRENT\]/ { print $1; exit }')"
    old_ssid="$(printf '%s\n' "$networks" | awk -F '\t' -v id="$old_network" '$1 == id {print $2; exit}')"
    old_bssid="$(wpa_cli -i "$iface" status 2>/dev/null | awk -F= '$1 == "bssid" {print tolower($2); exit}')"
    existing_network="$(printf '%s\n' "$networks" | awk -F '\t' -v ssid="$target_ssid" -v current="$old_network" '
        $2 == ssid { count++; saved=$1; if ($1 == current) active=$1 }
        END { if (active != "") print active; else if (count == 1) print saved; else if (count > 1) print "ambiguous" }
    ')"
    if [ -z "$passphrase" ] && [ "$existing_network" = ambiguous ]; then
        write_last_result error "Multiple saved Wi-Fi profiles have this name. Enter the password to choose credentials."
        emit_action_result false "Multiple saved Wi-Fi profiles have this name. Enter the password to choose credentials." "$target_ssid"
        exit 1
    fi
    network_id=""
    new_network=""
    network_switched=no
    changed_existing_bssid=no
    previous_bssid=""
    output="Target: $target_ssid"
    [ -n "$target_bssid" ] && output="${output}
BSSID: $target_bssid"

    append_output() {
        label="$1"
        details="${2:-}"
        output="${output}
$label"
        [ -n "$details" ] && output="${output}
$details"
        return 0
    }

    restore_enabled_networks() {
        selected_id="$1"
        enabled_ids="$(printf '%s\n' "$networks" | awk -F '\t' -v selected="$selected_id" '$1 ~ /^[0-9]+$/ && $1 != selected && $4 !~ /DISABLED/ {print $1}')"
        availability_ok=yes
        for enabled_id in $enabled_ids; do
            enable_reply="$(run_privileged wpa_cli -i "$iface" enable_network "$enabled_id" 2>/dev/null || true)"
            [ "$enable_reply" = OK ] || availability_ok=no
        done
        [ "$availability_ok" = yes ]
    }

    rollback_join() {
        restored=no
        restore_bssid=no
        restore_config_after=no
        if [ "$changed_existing_bssid" = yes ] && [ -n "$network_id" ]; then
            if [ "$network_switched" = yes ] && [ "$network_id" = "$old_network" ] && [ -n "$old_bssid" ]; then
                restore_config_after=yes
                reply="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "$old_bssid" 2>/dev/null || true)"
                [ "$reply" = OK ] && restore_bssid=yes
            else
                run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "${previous_bssid:-any}" >/dev/null 2>&1 || true
            fi
        fi
        if [ "$network_switched" = yes ] && [ -n "$old_network" ]; then
            reply="$(run_privileged wpa_cli -i "$iface" select_network "$old_network" 2>/dev/null || true)"
            if [ "$restore_bssid" = yes ]; then
                run_privileged wpa_cli -i "$iface" reassociate >/dev/null 2>&1 || true
            fi
        else
            reply=""
        fi
        if [ -n "$new_network" ]; then
            run_privileged wpa_cli -i "$iface" remove_network "$new_network" >/dev/null 2>&1 || true
        fi
        if [ "$network_switched" = no ]; then
            return 0
        fi
        if [ "$reply" = OK ]; then
            for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25; do
                status="$(wpa_cli -i "$iface" status 2>/dev/null || true)"
                restored_id="$(printf '%s\n' "$status" | awk -F= '$1 == "id" {print $2; exit}')"
                restored_state="$(printf '%s\n' "$status" | awk -F= '$1 == "wpa_state" {print $2; exit}')"
                restored_bssid="$(printf '%s\n' "$status" | awk -F= '$1 == "bssid" {print tolower($2); exit}')"
                if [ "$restored_id" = "$old_network" ] && [ "$restored_state" = COMPLETED ] && { [ "$network_id" != "$old_network" ] || [ -z "$old_bssid" ] || [ "$restored_bssid" = "$old_bssid" ]; }; then
                    restored=yes
                    break
                fi
                sleep 1
            done
        fi
        if [ "$restore_config_after" = yes ]; then
            reply="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "${previous_bssid:-any}" 2>/dev/null || true)"
            [ "$reply" = OK ] || restored=no
        fi
        restore_enabled_networks "$old_network" || restored=no
        [ "$restored" = yes ]
    }

    if [ -n "$passphrase" ] || [ -z "$existing_network" ]; then
        if [ -n "$passphrase" ] && { [ "${#passphrase}" -lt 8 ] || [ "${#passphrase}" -gt 63 ]; }; then
            write_last_result error "Wi-Fi password must be 8-63 characters."
            emit_action_result false "Wi-Fi password must be 8-63 characters." "$output"
            exit 1
        fi

        new_network="$(run_privileged wpa_cli -i "$iface" add_network 2>/dev/null | awk '/^[0-9]+$/ { print; exit }')"
        if [ -z "$new_network" ]; then
            write_last_result error "Could not create a Wi-Fi profile."
            emit_action_result false "Could not create a Wi-Fi profile." "$output"
            exit 1
        fi

        network_id="$new_network"
        if ! set_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" ssid "\"$target_ssid\"" 2>&1)" || [ "$set_output" != OK ]; then
            rollback_join || true
            write_last_result error "Could not set Wi-Fi SSID."
            emit_action_result false "Could not set Wi-Fi SSID." "$output
$set_output"
            exit 1
        fi
        append_output "Created temporary profile $network_id." "$set_output"

        if [ -n "$passphrase" ]; then
            if ! set_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" psk "\"$passphrase\"" 2>&1)" || [ "$set_output" != OK ]; then
                rollback_join || true
                write_last_result error "Could not set Wi-Fi password."
                emit_action_result false "Could not set Wi-Fi password." "$output
$set_output"
                exit 1
            fi
        else
            if ! set_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" key_mgmt NONE 2>&1)" || [ "$set_output" != OK ]; then
                rollback_join || true
                write_last_result error "Could not set Wi-Fi security."
                emit_action_result false "Could not set Wi-Fi security." "$output
$set_output"
                exit 1
            fi
        fi
        append_output "Set credentials." "$set_output"
    else
        network_id="$existing_network"
        append_output "Using saved profile $network_id."
    fi

    if [ -z "$target_bssid" ]; then
        scan_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" scan_ssid 1 2>&1 || true)"
        append_output "Enabled directed SSID scan." "$scan_output"
        bssid_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid any 2>&1 || true)"
        append_output "Allowed any BSSID for roaming." "$bssid_output"
    fi

    if [ -n "$target_bssid" ]; then
        if ! printf '%s\n' "$target_bssid" | awk '/^([[:xdigit:]][[:xdigit:]]:){5}[[:xdigit:]][[:xdigit:]]$/ { valid=1 } END { exit !valid }'; then
            rollback_join || true
            write_last_result error "Invalid access point address."
            emit_action_result false "Invalid access point address." "$target_bssid"
            exit 1
        fi
        target_seen() {
            wpa_cli -i "$iface" scan_results 2>/dev/null | awk -F '\t' -v bssid="$target_bssid" 'tolower($1) == tolower(bssid) {found=1} END {exit !found}'
        }
        if ! target_seen; then
            scan_reply="$(run_privileged wpa_cli -i "$iface" scan 2>/dev/null || true)"
            if [ "$scan_reply" = OK ]; then
                for _ in 1 2 3 4 5 6 7 8 9 10; do
                    target_seen && break
                    sleep 1
                done
            fi
            if ! target_seen; then
                rollback_join || true
                write_last_result warning "The selected access point was not found in the refreshed Wi-Fi scan."
                emit_action_result false "The selected access point was not found in the refreshed Wi-Fi scan." "Refresh the scan and try again. Your current connection was not changed."
                exit 1
            fi
        fi
        if [ -z "$new_network" ]; then
            previous_bssid="$(wpa_cli -i "$iface" list_networks 2>/dev/null | awk -F '\t' -v id="$network_id" '$1 == id { print $3; exit }')"
            changed_existing_bssid=yes
        fi
        if ! bssid_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "$target_bssid" 2>&1)" || [ "$bssid_output" != OK ]; then
            rollback_join || true
            write_last_result error "Could not select the requested access point."
            emit_action_result false "Could not select the requested access point." "$bssid_output"
            exit 1
        fi
        append_output "Selected access point temporarily." "$bssid_output"
    fi

    network_switched=yes
    if ! select_output="$(run_privileged wpa_cli -i "$iface" select_network "$network_id" 2>&1)" || [ "$select_output" != OK ]; then
        if rollback_join; then
            message="Could not select Wi-Fi network; restored previous network."
        else
            message="Could not select Wi-Fi network; could not confirm the previous connection. Use wireless recovery if needed."
        fi
        write_last_result error "$message"
        emit_action_result false "$message" "$output
$select_output"
        exit 1
    fi
    append_output "Selected network." "$select_output"

    # Selecting the already-active network can be a no-op even after changing
    # its BSSID restriction. Explicitly reassociate to the requested AP.
    if [ -n "$target_bssid" ] && [ "$network_id" = "$old_network" ] && [ "$old_bssid" != "$(printf '%s' "$target_bssid" | tr '[:upper:]' '[:lower:]')" ]; then
        if ! reassociate_output="$(run_privileged wpa_cli -i "$iface" reassociate 2>&1)" || [ "$reassociate_output" != OK ]; then
            if rollback_join; then
                message="Wi-Fi reassociation failed; restored previous network."
            else
                message="Wi-Fi reassociation failed; could not confirm the previous connection. Use wireless recovery if needed."
            fi
            write_last_result warning "$message"
            emit_action_result false "$message" "$output"
            exit 1
        fi
        append_output "Requested reassociation to the selected access point." "$reassociate_output"
    fi

    joined=no
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        current="$(wpa_cli -i "$iface" status 2>/dev/null || true)"
        current_id="$(printf '%s\n' "$current" | awk -F= '$1 == "id" {print $2; exit}')"
        current_status="$(printf '%s\n' "$current" | awk -F= '$1 == "wpa_state" {print $2; exit}')"
        current_bssid="$(printf '%s\n' "$current" | awk -F= '$1 == "bssid" {print tolower($2); exit}')"
        if [ "$current_id" = "$network_id" ] && [ "$current_status" = "COMPLETED" ] && { [ -z "$target_bssid" ] || [ "$current_bssid" = "$(printf '%s' "$target_bssid" | tr '[:upper:]' '[:lower:]')" ]; }; then
            joined=yes
            break
        fi
        sleep 1
    done

    if [ "$joined" != "yes" ]; then
        if rollback_join; then
            message="Wi-Fi join failed; restored previous network."
        else
            message="Wi-Fi join failed; could not confirm the previous connection. Use wireless recovery if needed."
        fi
        write_last_result warning "$message"
        emit_action_result false "$message" "$output"
        exit 1
    fi

    roaming_restored=yes
    alternate_profile=no
    if [ -n "$target_bssid" ]; then
        if [ -n "$new_network" ] && [ -n "$passphrase" ] && [ "$target_ssid" = "$old_ssid" ]; then
            alternate_profile=yes
            append_output "The separate credentials are tied to the selected access point."
        elif ! bssid_output="$(run_privileged wpa_cli -i "$iface" set_network "$network_id" bssid "${previous_bssid:-any}" 2>&1)" || [ "$bssid_output" != OK ]; then
            roaming_restored=no
        else
            append_output "Restored the previous roaming setting." "$bssid_output"
        fi
    fi

    availability_restored=yes
    restore_enabled_networks "$network_id" || availability_restored=no
    dhcp_output="$(run_privileged service dhclient restart "$iface" 2>&1 || true)"
    append_output "Restarted DHCP." "$dhcp_output"
    if [ "$roaming_restored" != yes ]; then
        write_last_result warning "Joined $target_ssid, but could not restore its roaming setting."
        emit_action_result true "Joined $target_ssid, but could not restore its roaming setting." "$bssid_output"
        return
    fi
    # A targeted switch using an existing profile restores its original BSSID
    # restriction and does not change stored credentials or settings.
    if [ -z "$new_network" ] && [ -n "$target_bssid" ]; then
        append_output "Kept the existing saved profile unchanged."
        if [ "$availability_restored" != yes ]; then
            write_last_result warning "Joined $target_ssid, but could not restore all previously enabled Wi-Fi profiles."
            emit_action_result true "Joined $target_ssid, but could not restore all previously enabled Wi-Fi profiles." "$output"
            return
        fi
        write_last_result success "Joined $target_ssid."
        emit_action_result true "Joined $target_ssid." "$output"
        return
    fi
    save_output="$(run_privileged wpa_cli -i "$iface" save_config 2>&1 || true)"
    if [ "$save_output" != OK ]; then
        append_output "Could not save Wi-Fi configuration." "$save_output"
        write_last_result warning "Joined $target_ssid, but the Wi-Fi profile could not be saved."
        emit_action_result true "Joined $target_ssid, but the Wi-Fi profile could not be saved." "$output"
        return
    fi
    append_output "Saved Wi-Fi configuration." "$save_output"

    if [ "$availability_restored" != yes ]; then
        write_last_result warning "Joined $target_ssid, but could not restore all previously enabled Wi-Fi profiles."
        emit_action_result true "Joined $target_ssid, but could not restore all previously enabled Wi-Fi profiles." "$output"
        return
    fi

    if [ "$alternate_profile" = yes ]; then
        write_last_result success "Joined $target_ssid; the new profile is tied to this access point."
        emit_action_result true "Joined $target_ssid; the new profile is tied to this access point." "$output"
        return
    fi
    write_last_result success "Joined $target_ssid."
    emit_action_result true "Joined $target_ssid." "$output"
}

case "$action" in
    snapshot)
        emit_snapshot
        ;;
    bluetooth-visibility)
        set_bluetooth_visibility "$action_arg"
        ;;
    drill)
        drill_lookup "$action_arg"
        ;;
    ping)
        ping_host "$action_arg"
        ;;
    traceroute)
        trace_route "$action_arg"
        ;;
    http)
        http_check "$action_arg"
        ;;
    port)
        port_check "$action_arg"
        ;;
    recover)
        recover_network
        ;;
    rescan)
        rescan_networks
        ;;
    pin)
        pin_network "$action_arg" "$action_bssid"
        ;;
    unpin)
        unpin_network "$action_arg"
        ;;
    join)
        join_network "$action_arg" "$action_secret" "$action_bssid"
        ;;
    *)
        emit_action_result false "Unknown network action." "$action"
        exit 1
        ;;
esac
