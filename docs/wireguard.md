# BSDRunner WireGuard VPN

The WireGuard VPN panel manages client profiles in `/usr/local/etc/wireguard`.
Open it from BSDRunner Settings or Apps, or run:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard.sh
```

The interface lists profiles, reports whether their WireGuard interface is up,
and offers confirmed connect, disconnect, and restart actions. For active
interfaces it shows the peer endpoint, last handshake, and transfer counters.
An interface can be up without a working handshake; a quiet tunnel can also have
an old handshake. Neither state alone proves that traffic is protected.

Connecting a different profile prompts to switch: BSDRunner disconnects the
current profile, then connects the new one. Traffic can use the normal network
between those steps or if the new connection fails. A kill switch must be
disarmed or recovered before switching, then armed again for the new profile.

**Check IP** makes separate IPv4 and IPv6 HTTPS requests to
[ipify](https://www.ipify.org/) and shows the addresses it returns. The service
sees the source address of each request. An unavailable result can have several
causes and does not prove that traffic is blocked. Browser proxies and other
applications can use different paths, so a successful result does not prove
that all traffic is protected. A VPN connection change clears the previous
results; use Check IP again to get fresh addresses.

**Random at login** optionally selects one of the valid installed profiles and
starts it when the BSDRunner desktop starts. It is off by default and leaves an
existing WireGuard connection alone. The desktop reports connection failures.
This runs after login, does not arm the kill switch, and does not protect traffic
before the VPN is connected. A started interface still needs a handshake to
confirm connectivity.

Import selects a `.conf` file and a 1–15 character interface name. BSDRunner
copies it into the profile directory with root ownership and mode 600. It does
not delete or change permissions on the original: protect or remove that file
separately because it contains a private key. Existing profiles are never
overwritten. The panel also discovers existing root-owned mode-600 profiles in
that directory, including a previously configured `proton.conf`.

For safety, the initial implementation accepts a single peer and a narrow set
of standard profile fields. It rejects unknown options, `Table`, `SaveConfig`,
and executable `PreUp`, `PostUp`, `PreDown`, and `PostDown` hooks. Profiles
are validated again before each action. It will not connect a profile while
another WireGuard interface is active. It does not manage server accounts,
keys, or automatic startup.

Profile routes and DNS are displayed as requested settings. The system resolver
is shown separately: FreeBSD's `resolvconf` configuration and local Unbound can
cause the active DNS resolver to differ from the profile's DNS request. For the
tested Proton profile on the original BSDRunner system, local Unbound remained
the resolver while traffic was routed through the tunnel. DNS and PF policy can
vary on other systems; verify them for each setup.

## Optional kill switch

The kill switch is off by default. To use it, select a profile and choose
**Arm Kill Switch**, then confirm. PF must already be enabled, and the installed PF rules
must match BSDRunner's current managed firewall profile. The profile must have
one numeric IPv4 peer endpoint. Arm it before connecting or while the selected
profile is connected; the switch remains armed if connection fails, the tunnel
drops, or you disconnect it. Choose **Disarm Kill Switch** and confirm to restore the saved
firewall profile and allow normal network access again.

Arming clears existing PF states, interrupting established connections. The
policy blocks ordinary traffic outside the selected WireGuard interface,
including LAN traffic. Jail access, jail networking, and port forwards can
stop working. BSDRunner prevents its managed firewall and jail controls from
reloading the rules while the session is present. The policy allows WireGuard
UDP to the configured endpoint, DHCP, and limited IPv6 neighbor discovery;
those are network exceptions and are not restricted to a particular process.

Protection does not persist across reboot. Other privileged tools can disable
PF or replace its rules; traffic can escape before the panel detects the
change. The status reports the result of the last check, not a continuous
guarantee. If status is **degraded** or unavailable, do not rely on the kill
switch; use **Recover Kill Switch** to recover or inspect PF directly. An interface or
handshake alone does not prove working routes, DNS, or connectivity.

The kill switch does not reconfigure Unbound or the DNS Cache panel. DNS
requests to the local resolver continue to use loopback; external resolver
traffic must follow an allowed route and can fail while the tunnel is down.

## Backend and tests

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-backend.sh snapshot
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-killswitch.sh snapshot
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-ip.sh
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-ip.sh
sh scripts/test-pf-killswitch-profile.sh
sh scripts/test-wireguard-killswitch.sh
sh scripts/test-wireguard-backend.sh
sh scripts/test-wireguard-ip.sh
sh scripts/test-wireguard-ip.sh
sh scripts/check-qml.sh
```

The snapshot uses `mdo` to read root-only profile metadata and WireGuard
status; it never returns private or preshared keys. Connection actions use
FreeBSD's `wg-quick` through `mdo` and do not print raw profile contents.

For a real profile, confirm that the panel correctly reports disconnected
state, connect it, verify handshake, IPv4 and IPv6 routes and internet access,
and check which DNS resolver is actually used. Disconnect and verify routes and
DNS return to their previous behavior. Avoid including profile contents or keys
in logs or bug reports.

## DNS observations

The VPN panel reads the DNS Cache snapshot and shows the system resolver,
configured public Unbound forwarders and their transport, route-table interfaces
for numeric destinations, and whether the profile's requested DNS appears in
the system resolver or public forwarders. A route lookup describes the current
route table; it does not prove the path taken by an existing connection. Named
or unresolved forwarders have an unknown route. Local network zones can use
different forwarders, and apps can use their own encrypted DNS.

**Check DNS** performs one `freebsd.org` A lookup using the system resolver,
with an eight-second timeout. A successful response may come from the local
cache. It does not test Firefox's DNS settings, verify all traffic, or establish
that DNS cannot leak. This action does not change resolver settings or the DNS
Cache panel's last-result state.

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-dns.sh summary
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-dns.sh check
sh scripts/test-wireguard-dns.sh
```
