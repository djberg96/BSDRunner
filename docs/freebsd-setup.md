# FreeBSD Setup

This repo targets a minimal Hyprland `0.56.x` session on FreeBSD 15.

## Packages

Install the smallest useful set first:

```sh
sudo pkg install \
  hyprland \
  swww \
  foot \
  rofi-wayland \
  dbus \
  seatd \
  polkit \
  mate-polkit
```

Recommended next layer after the base session works:

```sh
sudo pkg install \
  quickshell \
  jq \
  waybar \
  wlogout \
  hypridle \
  hyprlock \
  xdg-desktop-portal \
  xdg-desktop-portal-hyprland \
  xdg-desktop-portal-gtk \
  xdg-utils \
  pipewire \
  wireplumber \
  pavucontrol \
  cliphist \
  wl-clipboard \
  playerctl
```

BSDRunner Files uses `xdg-open` from `xdg-utils` to open files with their
default applications. For a lightweight Wayland image viewer, install `imv`:

```sh
sudo pkg install imv
```

BSDRunner Files prefers `imv` for common image formats when it is installed;
other installed image applications and the desktop opener are fallbacks. Press
`q` to close the viewer.

For the graphical Wayland login path, also install:

```sh
mdo pkg install quickshell rust
```

The BSDRunner greetd port must also be installed. It is currently built from
the FreeBSD-enabled greetd fork rather than the FreeBSD package repository.

If you want the heavier fallback file manager validated in BSDRunner testing,
also install:

```sh
sudo pkg install dolphin
```

If you prefer a lighter Qt file manager to experiment with later:

```sh
sudo pkg install pcmanfm-qt
```

The bundled power menu uses `wlogout` for the initial choice and Quickshell for
BSDRunner's interactive shutdown handoff. If applications remain open, the
handoff leaves their save and confirmation dialogs usable. If you use
BSDRunner's `mdo`, the power helper invokes `shutdown` through it. Other
installations can use a passwordless `doas` rule for `shutdown` instead.

## Recommended Fonts

For a practical desktop and terminal font stack, install:

```sh
sudo pkg install \
  noto \
  font-awesome
```

If you want a nicer monospace font for terminals and editors, also install:

```sh
sudo pkg install jetbrains-mono
```

The included `kitty.conf` uses:

- `JetBrains Mono`
- `font_size 14.0`

If the X1 panel makes text look too small, try `13.0` or `14.0`.

## Services

```sh
sudo sysrc dbus_enable=YES
sudo sysrc seatd_enable=YES

sudo service dbus start
sudo service seatd start
```

## Install The Dotfiles

From the repo root:

```sh
./scripts/install-dotfiles.sh
```

That copies `dotfiles/` into your home directory with `.pre-bsdrunner` backups.

To apply a corp theme during install:

```sh
./scripts/install-dotfiles.sh --theme jinteki
```

Implemented corp themes:

- `jinteki`
- `haas-bioroid`
- `nbn`
- `weyland`

All four implemented corp themes currently ship bundled wallpaper sets and Kitty watermark assets. Theme install writes `~/.config/bsdrunner/current-wallpaper` automatically, then the `swww` helper rotates the available wallpaper set by workspace number.

To return to the neutral baseline:

```sh
./scripts/install-dotfiles.sh --theme default
```

## First Test

Do the first test with only the shipped BSDRunner stack:

- `hyprland.lua`
- autostarted `bsdrunner-start-waybar.sh`
- autostarted `swww` wallpaper helper when a theme is active

Add the idle daemon and lock screen only after the base session is proven stable. BSDRunner's Power Settings panel then manages the automatic-lock delay without enabling suspend or display power-off behavior.

The currently validated application stack for the early BSDRunner setup is:

- terminal: `kitty`
- browser: `firefox`
- launcher: `rofi`
- file manager: BSDRunner Files

Dolphin remains the validated fallback for heavier file operations.

On some FreeBSD Hyprland sessions, Waybar may need a DBus session wrapper even when manual launch works. BSDRunner currently autostarts it with:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-start-waybar.sh
```

If you install `quickshell`, BSDRunner also ships an optional welcome window. Launch it manually with:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-welcome.sh
```

To show it automatically on login later:

```sh
touch ~/.config/bsdrunner/show-welcome-at-startup
```

If you need to launch Waybar manually in the current session, use the same wrapper:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-start-waybar.sh
```

## Wayland Login Screen

BSDRunner uses greetd for the login lifecycle and ships its own themed
Quickshell greeter. greetd runs the greeter in a small dedicated Hyprland
session on `ttyv8`/VT 9 and leaves `ttyv0` as a normal recovery console. The
guarded installation and rollback procedure is in
[login-screen.md](login-screen.md).

For quick theme switching after install, BSDRunner supports:

- the Waybar theme button
- the welcome window theme picker

Both paths call:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-apply-theme.sh THEME
```

where `THEME` is one of:

- `default`
- `jinteki`
- `haas-bioroid`
- `nbn`
- `weyland`

## Manual Qt Theme Test For Dolphin

If your session already uses `qt6ct`, you can test the Jinteki Qt palette without touching Hyprland itself:

```sh
mkdir -p ~/.config/qt6ct/colors
cp ~/.config/bsdrunner/themes/jinteki/qt6ct.conf ~/.config/qt6ct/colors/jinteki.conf
```

Then change `color_scheme_path` in `~/.config/qt6ct/qt6ct.conf` from the system scheme to your user copy, for example:

```ini
color_scheme_path=/home/YOUR_USER/.config/qt6ct/colors/jinteki.conf
```

Fully quit Dolphin and reopen it. To revert, restore the previous `color_scheme_path`.

## ThinkPad X1 Gen 9 Notes

The shipped config uses:

- a fallback monitor rule using the preferred mode and automatic placement and scale
- conservative touchpad options that are valid for Hyprland `0.56`
- no custom GPU environment overrides
- `brightnessctl` keybinds are still present in the current base config and may need a FreeBSD-specific replacement later

That keeps the first startup path as hardware-agnostic as possible for either the 1920x1200 or higher-DPI X1 Gen 9 panels.
