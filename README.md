# BSDRunner

Hyprland config for FreeBSD 15. Primarly designed for my IBM ThinkPad X1 Gen 9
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
This repo is intentionally small:

- a modular Hyprland config with a thin top-level loader
- Waybar in the default startup path
- `swww` in the themed startup path
- automatic session locking through `hypridle` and `hyprlock`
- a searchable BSDRunner Settings hub for the desktop control panels
- no generated monitor config
- a neutral base with optional corp theme layers

The goal is a nice, bootable base session for Hyprland `0.56.x` on FreeBSD.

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

## Quick Start

```sh
./scripts/install-dotfiles.sh
```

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
- `Super+F`: open `firefox`
- `Super+V`: toggle floating
- `Super+W`: open the optional welcome window
- `Super+X`: exit Hyprland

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

## Files

BSDRunner includes a lightweight Quickshell file manager for normal directory
navigation and opening files with the system default application.

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-files.sh
```

V1 is browse/open only. Dolphin remains a useful fallback for heavier file
operations such as copy, move, rename, trash, archive handling, and remote
locations.

## Theme Switching

BSDRunner currently supports two in-session theme switching paths:

- the optional welcome window on `Super+W`
- the Waybar theme button on the left side of the bar

Both paths call the same theme apply script and update:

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

## Firewall

BSDRunner includes a desktop-focused PF baseline and a first-pass Quickshell firewall control surface.

Launch the graphical firewall after installing the dotfiles:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-pf.sh
```

The GUI manages a BSDRunner desktop profile, not arbitrary PF syntax. See `docs/pf.md` for the baseline, validation commands, smoke tests, and rollback path.

## DNS Cache

BSDRunner includes a first-pass Quickshell control surface for FreeBSD's base `local_unbound` service.

Launch it after installing the dotfiles:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-dns.sh
```

The GUI starts in read-only status mode until you choose an action. See `docs/dns.md` for backend commands and manual acceptance checks.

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
Blackship 0.5.0+ managed services; existing Bastille and native jails remain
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

The current repo includes Waybar, themed `swww` wallpapers, greetd login, and configurable automatic session locking. Suspend and deeper display power management remain intentionally separate follow-up layers.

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
