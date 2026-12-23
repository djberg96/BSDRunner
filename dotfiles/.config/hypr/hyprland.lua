-- BSDRunner configuration for Hyprland 0.56 and later.

local theme = require("bsdrunner-theme")

hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})

local terminal = "kitty"
local fileManager = "sh ~/.config/bsdrunner/scripts/bsdrunner-files.sh"
local menu = "hyprlauncher"

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Adwaita 24")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-start-wallpaper.sh")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-lid-watch.sh")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-start-idle.sh")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-start-welcome.sh")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-apps-menu.sh --preload")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-start-waybar.sh")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-start-clipboard.sh")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-timezone-auto.sh startup")
    hl.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-wireguard-autostart.sh startup")
end)

hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Keep the first group persistent; the Waybar workspace selector also provides
-- buttons for workspaces 5–8 even before those workspaces exist.
for i = 1, 4 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 20,
        border_size = 3,
        col = {
            active_border = theme.active_border,
            inactive_border = theme.inactive_border,
        },
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 10,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = "rgba(1a1a1aee)",
        },
        blur = {
            enabled = true,
            size = 3,
            passes = 1,
            vibrancy = 0.1696,
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        focus_on_activate = true,
    },
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 } } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 } } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 } } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

hl.device({
    name = "epic-mouse-v1",
    sensitivity = -0.5,
})

local mainMod = "SUPER"

hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal), { description = "Open terminal" })
hl.bind(mainMod .. " + C", hl.dsp.window.close(), { description = "Close active window" })
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch exit"), { description = "Open shutdown menu" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { description = "Open file manager" })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating window" })
hl.bind(mainMod .. " + Z", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Maximize or restore window" })
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu), { description = "Open application launcher" })
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Toggle pseudo tiling" })
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Toggle split direction" })
hl.bind(mainMod .. " + X", hl.dsp.exit(), { description = "Exit Hyprland" })
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd("firefox"), { description = "Open Firefox" })
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("rofi -show drun"), { description = "Open application menu" })
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-settings.sh"), { description = "Open Settings" })
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-welcome.sh"), { description = "Open Welcome" })

hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }), { description = "Focus window to the left" })
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Focus window to the right" })
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }), { description = "Focus window above" })
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }), { description = "Focus window below" })

for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Switch to workspace " .. i })
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Move window to workspace " .. i })
end

hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"), { description = "Toggle special workspace" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }), { description = "Move window to special workspace" })
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { description = "Drag window with left mouse button", mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { description = "Resize window with right mouse button", mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-audio-step.sh up"), { description = "Raise volume", locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-audio-step.sh down"), { description = "Lower volume", locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-audio-mute.sh"), { description = "Toggle sound mute", locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-microphone-mute.sh"), { description = "Toggle microphone mute", locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-brightness-step.sh up"), { description = "Increase screen brightness", locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-brightness-step.sh down"), { description = "Decrease screen brightness", locked = true, repeating = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { description = "Next track", locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Play or pause media", locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Play or pause media", locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { description = "Previous track", locked = true })
hl.bind("XF86NotificationCenter", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-notifications.sh"), { description = "Open or close notifications" })
hl.bind("F12", hl.dsp.exec_cmd("sh ~/.config/bsdrunner/scripts/bsdrunner-clipboard.sh"), { description = "Open or close clipboard history" })

hl.bind("Print", hl.dsp.exec_cmd([=[grim ~/Pictures/$(date +%Y-%m-%d_%H-%M-%S).png && paplay /usr/local/share/sounds/freedesktop/stereo/camera-shutter.oga && hyprctl notify 1 3000 "rgb(a6e3a1)" "Screenshot saved to ~/Pictures"]=]), { description = "Save screenshot of entire screen" })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd([=[grim -g "$(slurp)" ~/Pictures/$(date +%Y-%m-%d_%H-%M-%S).png && paplay /usr/local/share/sounds/freedesktop/stereo/camera-shutter.oga && hyprctl notify 1 3000 "rgb(a6e3a1)" "Region screenshot saved to ~/Pictures"]=]), { description = "Save screenshot of selected region" })
hl.bind("CTRL + Print", hl.dsp.exec_cmd([=[grim -g "$(slurp)" - | wl-copy]=]), { description = "Copy screenshot of selected region" })

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

hl.window_rule({
    name = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name = "fit-preferences-dialogs",
    match = {
        float = true,
        fullscreen = false,
        title = "^(Configure|Preferences|Settings|Options).*$",
    },
    size = "1180 680",
    move = "50 75",
})

pcall(require, "conf.custom")
