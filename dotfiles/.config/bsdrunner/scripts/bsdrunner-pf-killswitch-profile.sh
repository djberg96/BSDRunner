#!/bin/sh
# Render a temporary VPN policy from a BSDRunner-managed PF profile.
# This script only renders; it does not load or activate PF.
set -eu

fail() { printf 'kill-switch profile: %s\n' "$*" >&2; exit 1; }
[ "$#" = 4 ] || fail 'expected profile, interface, IPv4 endpoint and UDP port'
profile=$1 interface=$2 endpoint=$3 port=$4
[ -f "$profile" ] && [ ! -L "$profile" ] || fail 'profile is unavailable or is a symlink'
case "$interface" in ''|[!A-Za-z0-9]*|*[!A-Za-z0-9_-]*) fail 'invalid interface' ;; esac
[ "${#interface}" -le 15 ] || fail 'invalid interface'
case "$port" in ''|*[!0-9]*) fail 'invalid UDP port' ;; esac
[ "${#port}" -le 5 ] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || fail 'invalid UDP port'
printf '%s\n' "$endpoint" | awk -F. '
  NF != 4 { exit 1 }
  { for (i=1; i<=4; i++) if ($i !~ /^[0-9]+$/ || length($i)>3 || $i>255 || (length($i)>1 && substr($i,1,1)=="0")) exit 1 }
  $1 == 0 || $1 >= 224 || ($1 == 255 && $2 == 255 && $3 == 255 && $4 == 255) { exit 1 }
' || fail 'endpoint must be a numeric unicast IPv4 address'

# Refuse shapes we do not understand. The caller must also verify that this is
# the current unmodified managed profile before it ever loads the result.
awk '
  NR == 1 && $0 != "# BSDRunner managed pf profile." { bad=1 }
  /^set skip / && $0 != "set skip on lo" && $0 != "set skip on lo0" { bad=1 }
  /^set skip on lo(0)?$/ { skips++ }
  /^set state-policy / || /bsdrunner_killswitch_/ { bad=1 }
  /^pass / && $0 !~ /keep state/ { bad=1 }
  /^anchor / && $0 != "anchor \"bastille/*\"" && $0 != "anchor \"blackship\"" && $0 != "anchor \"blackship/*\"" { bad=1 }
  /^set reassemble yes$/ { options++ }
  /^(block( log)? all|pass all keep state)$/ { baselines++ }
  /^rdr-anchor / && $0 != "rdr-anchor \"rdr/*\"" && $0 != "rdr-anchor \"blackship\"" { bad=1 }
  END { if (NR == 0 || bad || skips != 1 || options != 1 || baselines != 1) exit 1 }
' "$profile" || fail 'unsupported managed PF profile layout'

awk -v iface="$interface" -v endpoint="$endpoint" -v port="$port" '
  /^set skip on lo$/ { print "set skip on lo0"; next }
  /^rdr-anchor "(rdr\/\*|blackship)"$/ { print "# Temporarily disabled by the VPN kill switch: " $0; next }
  /^anchor "(bastille\/\*|blackship|blackship\/\*)"$/ { print "# Temporarily disabled by the VPN kill switch: " $0; next }
  /^rdr pass / { sub(/^rdr pass /, "rdr ") }
  /^pass / {
    if ($0 ~ /keep state \(/) sub(/keep state \(/, "keep state (if-bound, ")
    else sub(/keep state/, "keep state (if-bound)")
  }
  /^(block( log)? all|pass all keep state( \(if-bound\))?)$/ {
    print "# Session-only VPN kill switch, before all managed quick pass rules."
    print "pass out quick on ! " iface " inet proto udp to " endpoint " port " port " label \"bsdrunner_killswitch_endpoint\" keep state (if-bound)"
    print "pass out quick on ! " iface " inet proto udp from any port 68 to any port 67 label \"bsdrunner_killswitch_dhcp4\" keep state (if-bound)"
    print "pass out quick on ! " iface " inet6 proto udp from any port 546 to { fe80::/10, ff02::1:2 } port 547 label \"bsdrunner_killswitch_dhcp6\" keep state (if-bound)"
    print "pass out quick on ! " iface " inet6 proto ipv6-icmp to { fe80::/10, ff02::/16 } icmp6-type { routersol, neighbrsol, neighbradv } label \"bsdrunner_killswitch_nd\" keep state (if-bound)"
    print "block drop out quick on ! " iface " all label \"bsdrunner_killswitch_block\""
    # Inbound passes can otherwise create a state that permits replies over the
    # same physical interface, even with interface-bound state policy.
    print "pass in quick on ! " iface " inet proto udp from " endpoint " port " port " to any label \"bsdrunner_killswitch_peer_in\" keep state (if-bound)"
    print "pass in quick on ! " iface " inet proto udp from any port 67 to any port 68 label \"bsdrunner_killswitch_dhcp4_in\" keep state (if-bound)"
    print "pass in quick on ! " iface " inet6 proto udp from any port 547 to any port 546 label \"bsdrunner_killswitch_dhcp6_in\" keep state (if-bound)"
    print "pass in quick on ! " iface " inet6 proto ipv6-icmp from { ::, fe80::/10 } to any icmp6-type { routeradv, neighbrsol, neighbradv } label \"bsdrunner_killswitch_nd_in\" keep state (if-bound)"
    print "block drop in quick on ! " iface " all label \"bsdrunner_killswitch_block_in\""
  }
  { print }
' "$profile"
