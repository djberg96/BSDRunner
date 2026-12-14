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

There is **no kill switch**. Disconnecting or losing the tunnel may allow
traffic to use the normal network. The panel does not promise leak protection,
and an active interface or handshake is not proof of working routes, DNS, or
end-to-end connectivity.

## Backend and tests

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-backend.sh snapshot
sh scripts/test-wireguard-backend.sh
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
