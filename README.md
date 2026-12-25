# BSDRunner

Hyprland desktop for FreeBSD 15. Primarily designed for my IBM ThinkPad X1 Gen 9,
but maybe it will work for you, too.

## Screenshots

### Welcome Screen

![BSDRunner welcome screen](docs/screenshots/bsdrunner_welcome.png)

### Sample Desktop

![BSDRunner sample background](docs/screenshots/bsdrunner_sample_background1.png)

# Netrunner
The themes are based on the four corporations from the card game Android: Netrunner.
Note that while based on that game, the artwork here is all AI generated.

# Overview
BSDRunner combines a Hyprland session with theme-aware desktop tools:

- a modular Hyprland config with a thin top-level loader
- Waybar in the default startup path
- `swww` in the themed startup path
- automatic session locking through `hypridle` and `hyprlock`
- a searchable Settings hub and Quickshell panels for network, power, software,
  firewall, DNS, ZFS, and jails
- a file browser, clipboard history, notifications, and desktop status panels
- no generated monitor config
- a neutral base with optional corp theme layers

The target is Hyprland `0.56.x` on FreeBSD 15, with hardware-specific helpers
for the ThinkPad where appropriate.

## Files

- `dotfiles/.config/hypr/hyprland.lua`
- `dotfiles/.config/hypr/conf/`
- `dotfiles/.config/kitty/kitty.conf`
- `dotfiles/.config/quickshell/`
- `dotfiles/.config/waybar/`
- `dotfiles/.config/bsdrunner/themes/`
- `dotfiles/.config/bsdrunner/pf/`
- `system/etc/pf.conf`
- `scripts/install-dotfiles.sh`
- `docs/freebsd-setup.md`
- `docs/freebsd-dev-lab.md`
- `docs/rails-on-jails/README.md`
- `docs/themes.md`
- `docs/software-center.md`
- `docs/login-screen.md`
- `docs/power.md`
- `docs/settings.md`
- `docs/pf.md`
- `docs/dns.md`
- `docs/zfs.md`
- `docs/jails.md`
- `docs/wireguard.md`
- `docs/privacy-isolation-roadmap.md` (historical planning; parts of the jail plan have since changed)

## Quick Start

First install the required FreeBSD packages and configure the session as described
in [FreeBSD Setup](docs/freebsd-setup.md). The dotfile installer does not install
those packages or set up the graphical login service.

```sh
./scripts/install-dotfiles.sh
```

The installer copies configuration into your home directory and backs up
replaced files with a `.pre-bsdrunner` suffix. Without `--theme`, it preserves
an existing BSDRunner theme selection, or uses the neutral default on a fresh
install. See [Wayland Login](docs/login-screen.md) for the separate greetd setup.

Install and apply a corp theme:

```sh
./scripts/install-dotfiles.sh --theme jinteki
```

Implemented corp themes:

- `jinteki`
- `haas-bioroid`
- `nbn`
- `weyland`

Each implemented corp theme currently ships:

- a Kitty theme fragment
- a Rofi theme
- a generated Firefox profile theme
- Waybar styling
- bundled wallpapers for `swww`
- a Kitty watermark asset

Wallpaper selection is automatic during install. Themes that ship multiple wallpapers rotate them by workspace number through the `swww` helper.

Return to the neutral baseline:

```sh
./scripts/install-dotfiles.sh --theme default
```

## Default Binds

- `Super+Q`: open `kitty`
- `Super+C`: close focused window
- `Super+E`: open BSDRunner Files
- `Super+D`: open `rofi -show drun`
- `Super+R`: open the application launcher
- `Super+F`: open `firefox`
- `Super+I`: open BSDRunner Settings
- `Super+V`: toggle floating
- `Super+Z`: maximize or restore the active window
- `Super+W`: open the optional welcome window
- `Super+X`: exit Hyprland
- `F12`: open clipboard history
- `Super+1` through `Super+0`: switch to workspaces 1–10
- `Super+Shift+1` through `Super+Shift+0`: move the focused window to that workspace

The workspace buttons show 1–4 or 5–8 automatically, based on the active
workspace. Workspaces 9 and 10 remain accessible by keyboard.

The welcome window includes a **Key Bindings** button that opens the full
desktop binding reference.

## Validated Apps

The following have been tested in the current FreeBSD/Hyprland bring-up:

- terminal: `kitty`
- browser: `firefox`
- launcher: `rofi`
- file manager: BSDRunner Files (`quickshell` + `xdg-open`)
- webcam viewer: `webcamoid` with the integrated Sonix camera

Validated fallback:

- `dolphin`

Possible lighter Qt alternative:

- `pcmanfm-qt`

## Webcam

The ThinkPad X1 Gen 9's integrated Sonix camera works with `webcamd` and
Webcamoid on FreeBSD 15 and Hyprland. Open the physical privacy shutter before
testing. Install the packages and enable the service and kernel module:

```sh
mdo pkg install webcamd webcamoid
mdo sysrc webcamd_enable=YES
mdo sysrc kld_list+=cuse
mdo kldload cuse
mdo pw groupmod webcamd -m "$(whoami)"
mdo webcamd -l
```

If `cuse` is already loaded, the `kldload` step is unnecessary. Log out and
back in after adding your user to the group. Find the integrated camera in the
`webcamd -l` output and use its device identifier below; on this laptop it was
`ugen1.3`, but the identifier can differ:

```sh
mdo sysrc webcamd_0_flags="-d ugen1.3"
mdo service webcamd start
webcamoid
```

Select the camera in Webcamoid if needed. A live image confirms video capture;
the tested setup reported 1280×720 at 30 fps. The `pwcview` snapshot test also
worked, but its live preview did not appear in the Wayland session where
`DISPLAY` was unset. Webcamoid showed a live preview in that same session.

## BSDRunner Files

BSDRunner includes a lightweight Quickshell file manager for normal directory
navigation and opening files with the system default application.
For common image formats, it prefers `imv` when installed.

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-files.sh
```

Right-click an item to copy, cut, rename, or move it to Trash. Navigate to a
destination and use **Paste Here**, or right-click a folder and choose **Paste
into Folder**. `Ctrl+C`, `Ctrl+X`, and `Ctrl+V` provide the same copy, cut, and
paste actions while the file list has focus. This file clipboard is local to the
Files window. Existing destination names are not overwritten. Trash items can
be moved out again or permanently deleted after confirmation. Dolphin remains a
useful fallback for archive handling and remote locations.

The file context menu also has **GPG → Encrypt, Decrypt, Sign, Verify**. Encrypt
uses a recipient already in your GPG keyring; Sign creates a detached `.sig`
using your default signing key. To verify a detached signature, keep its
original beside it with the same name before the `.sig` or `.asc` suffix.

Files loads custom places and mounted-media shortcuts in the background so a
slow network share does not delay an unrelated folder listing. A shortcut may
appear later if its filesystem is slow. Opening an unavailable network folder
can still wait for the operating system to respond.
Verification reports the signing fingerprint and GPG's trust assessment.
Decrypt asks for an output name; existing outputs are never overwritten.
Install GnuPG and a graphical pinentry, and configure the necessary keys first.
For password-protected keys, `gpg-agent` must be configured to use a graphical
pinentry (for example, `pinentry-program /usr/local/bin/pinentry-gnome3` in
`~/.gnupg/gpg-agent.conf`, followed by `gpgconf --reload gpg-agent`).

## Theme Switching

BSDRunner supports in-session theme switching from:

- the optional welcome window on `Super+W`
- the Waybar theme button on the left side of the bar
- Appearance in BSDRunner Settings

These controls apply the theme to:

- Kitty config for new windows
- Rofi theme
- Firefox profile chrome/content CSS
- Waybar config and style
- wallpaper selection and `swww` rotation
- Hyprland border colors

Waybar also includes a few lightweight control-surface actions:

- theme switcher
- apps launcher
- power menu

Existing Kitty windows will not fully restyle in place. Open a fresh Kitty window after switching themes. Firefox reads profile chrome CSS on startup, so restart Firefox after switching BSDRunner themes.
Qt and Dolphin theme assets require manual setup; see [Themes](docs/themes.md).

## Settings and Desktop Tools

Open BSDRunner Settings with `Super+I`, the Waybar gear, or the Apps menu.
The hub provides access to system information, appearance, shortcuts, network,
WireGuard VPN, power and locking, firewall, DNS, software, ZFS, jails, date and time, and battery
settings. Some entries open separate panels. See [Settings](docs/settings.md)
for the available controls and hardware-specific options.

The desktop also includes clipboard history and a Mako notification panel.
Clipboard history requires `cliphist` and `wl-clipboard` and lasts until the
runtime directory is cleared. Automatic locking is configurable; automatic
suspend and display power-off are not enabled. See [Power](docs/power.md).

BSDRunner Software provides a graphical interface to FreeBSD packages, including
package browsing and guarded package actions. See the
[software center notes](docs/software-center.md) for its design and action flow.

## Firewall

BSDRunner includes a desktop-focused PF baseline and a first-pass Quickshell firewall control surface.

Launch the graphical firewall after installing the dotfiles:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-pf.sh
```

The GUI manages a BSDRunner desktop profile, not arbitrary PF syntax. See `docs/pf.md` for the baseline, validation commands, smoke tests, and rollback path.
The bundled PF template is not installed by the dotfile installer.

## DNS Cache

BSDRunner includes a first-pass Quickshell control surface for FreeBSD's base `local_unbound` service.

Launch it after installing the dotfiles:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-dns.sh
```

The GUI starts in read-only status mode until you choose an action. See `docs/dns.md` for backend commands and manual acceptance checks.

## WireGuard VPN

BSDRunner includes a WireGuard client panel for importing profiles and managing
tunnels. Open **WireGuard VPN** from Settings or Apps, or run:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard.sh
```

The panel shows interface state, handshake age, traffic, profile routes, DNS
settings, and the external IP observed by ipify. It also offers an optional
session-only PF kill switch. See [WireGuard](docs/wireguard.md) for its limits,
profile requirements, DNS behavior, and testing.

## Wayland Login

BSDRunner includes a native graphical greetd client built with Quickshell. The
small Rust bridge speaks greetd's IPC protocol; greetd continues to own PAM,
the TTY, privilege changes, and session cleanup. `ttyv0` remains available for
recovery. Each greeter appearance randomly pairs one of the four corp themes
with one of its wallpapers and applies the matching palette to the login UI.
See [docs/login-screen.md](docs/login-screen.md) for installation, testing, and
rollback.

## ZFS

BSDRunner includes a laptop-focused ZFS snapshot surface for pool health, datasets, and basic snapshot actions.

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-zfs.sh
```

See `docs/zfs.md` for the backend commands and scope.

## Jails

BSDRunner includes a beginner-focused FreeBSD jails surface. New jails are
Blackship 0.6.2+ managed services; existing Bastille and native jails remain
listed and keep their guarded lifecycle actions.

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-jails.sh
```

Use `--demo` to explore a healthy nginx service, stopped PostgreSQL service,
experimental Ollama starter, and an external Bastille jail. The guarded
**Create a Service Jail** wizard can install the pinned/verified Blackship
binary, select `POOL/bsdrunner/blackship`, create a route-safe private network,
and review Blank FreeBSD, nginx, PostgreSQL, or CPU-only Ollama starters. No
inbound port is exposed automatically and autostart defaults off. See
`docs/jails.md` for the guarded per-jail resource-limit editor, stop-first
typed-name deletion flow, backend commands, fixture-backed tests, and the
retained legacy compatibility path.

## Scope

This starter is targeted at:

- FreeBSD 15
- Hyprland `0.56.x`
- ThinkPad X1 Gen 9

The repo includes Waybar, themed `swww` wallpapers, an optional greetd login,
and configurable automatic session locking. Automatic suspend and display
power-off remain separate follow-up work. The
[privacy roadmap](docs/privacy-isolation-roadmap.md) contains older planning
details; the individual feature documents describe the current implementation.

## Animated Wallpaper

For the curious, Haas-Bioroid also supports an animated wallpaper setup with a per-workspace play/pause toggle on the bar:

![Haas-Bioroid animated wallpaper](docs/screenshots/haas_bioroid_wallpaper2_take2.gif)

# About Pull Requests
I'll be blunt. This is really, mainly, a personal project that I keep online for
convenience. I've made this desktop for me, not for you. While I won't outright
reject a PR without looking at it first, please keep in mind that I am largely
uninterested in external input.

That said, if you think you've found a bug, by all means report it. If you have a
UI enhancement that you think would be nice, please include your reasoning and
some screenshots.

# Creator
Daniel J. Berger

# License
MIT
