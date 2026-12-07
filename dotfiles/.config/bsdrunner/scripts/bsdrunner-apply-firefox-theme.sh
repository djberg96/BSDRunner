#!/bin/sh

set -eu

theme="${1:-}"
runner_home="$HOME/.config/bsdrunner"
status_only="no"

if [ "$theme" = "--status" ]; then
    status_only="yes"
    theme=""
fi

if [ -z "$theme" ] && [ -f "$runner_home/current-theme" ]; then
    theme="$(tr -d '\n' < "$runner_home/current-theme")"
fi

[ -n "$theme" ] || theme="default"

palette_file="$runner_home/themes/$theme/palette.conf"
[ -f "$palette_file" ] || palette_file="$runner_home/themes/default/palette.conf"

palette_value() {
    key="$1"
    fallback="$2"
    value="$(awk -F '=' -v key="$key" '
        $1 == key {
            print substr($0, length(key) + 2)
            exit
        }
    ' "$palette_file" 2>/dev/null || true)"
    if [ -n "$value" ]; then
        printf '%s\n' "$value"
    else
        printf '%s\n' "$fallback"
    fi
}

theme_name="$(palette_value theme_name "$theme")"
background="$(palette_value background '#101418')"
surface="$(palette_value surface '#1a2128')"
text="$(palette_value text '#d8e1ea')"
accent="$(palette_value accent '#6aa9d8')"
accent_strong="$(palette_value accent_strong '#b7d9f2')"
warning="$(palette_value warning '#ffb86b')"

case "$theme_name" in
    jinteki)
        light_background="#fff5f6"
        light_surface="#fffafa"
        light_surface_alt="#fbe3e6"
        light_tab_chrome="#b94a59"
        light_nav_chrome="#8f2232"
        light_chrome_text="#fff1f3"
        light_text="#271316"
        light_muted="#735159"
        ;;
    haas-bioroid)
        light_background="#f4fbff"
        light_surface="#ffffff"
        light_surface_alt="#e1f3ff"
        light_tab_chrome="#5f86a0"
        light_nav_chrome="#375f78"
        light_chrome_text="#eef7fc"
        light_text="#10202b"
        light_muted="#516a78"
        ;;
    nbn)
        light_background="#fff9e8"
        light_surface="#fffdf5"
        light_surface_alt="#fff0c7"
        light_tab_chrome="#bd9130"
        light_nav_chrome="#80600f"
        light_chrome_text="#fff6dd"
        light_text="#241b08"
        light_muted="#755d20"
        ;;
    weyland)
        light_background="#f7fbf1"
        light_surface="#ffffff"
        light_surface_alt="#e5efd8"
        light_tab_chrome="#71885a"
        light_nav_chrome="#4e613c"
        light_chrome_text="#f2f7e8"
        light_text="#172214"
        light_muted="#56664a"
        ;;
    *)
        light_background="#f5f9fc"
        light_surface="#ffffff"
        light_surface_alt="#e8f2f8"
        light_tab_chrome="#6e8798"
        light_nav_chrome="#496173"
        light_chrome_text="#eef5fb"
        light_text="#17212a"
        light_muted="#536473"
        ;;
esac

firefox_homes=""
for candidate in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox"; do
    if [ -d "$candidate" ]; then
        firefox_homes="${firefox_homes}${firefox_homes:+
}$candidate"
    fi
done

[ -n "$firefox_homes" ] || {
    echo ":: Firefox profile directory not found; skipping Firefox theme"
    exit 0
}

emit_status() {
    echo ":: Firefox theme: $theme_name"
    echo ":: Palette: $palette_file"

    found="no"
    while IFS= read -r firefox_home; do
        [ -n "$firefox_home" ] || continue
        echo ":: Profile root: $firefox_home"
        while IFS= read -r profile_dir; do
            [ "$profile_dir" != "$firefox_home" ] || continue
            if [ ! -f "$profile_dir/prefs.js" ] && [ ! -f "$profile_dir/compatibility.ini" ]; then
                continue
            fi

            found="yes"
            echo ":: Profile: $(basename "$profile_dir")"
            if [ -f "$profile_dir/chrome/userChrome.css" ] && grep -Fq 'bsdrunner-userChrome.css' "$profile_dir/chrome/userChrome.css"; then
                echo "   chrome import: yes"
            else
                echo "   chrome import: no"
            fi
            if [ -f "$profile_dir/chrome/bsdrunner-userChrome.css" ]; then
                echo "   generated chrome: yes"
            else
                echo "   generated chrome: no"
            fi
            if [ -f "$profile_dir/user.js" ] && grep -Fq 'toolkit.legacyUserProfileCustomizations.stylesheets' "$profile_dir/user.js"; then
                echo "   user.js pref: yes"
            else
                echo "   user.js pref: no"
            fi
        done <<EOF
$(find "$firefox_home" -maxdepth 1 -type d | sort)
EOF
    done <<EOF
$firefox_homes
EOF

    if [ "$found" = "no" ]; then
        echo ":: No initialized Firefox profiles found"
    fi
}

if [ "$status_only" = "yes" ]; then
    emit_status
    exit 0
fi

write_user_chrome() {
    target="$1"

    cat > "$target" <<EOF
/*
 * BSDRunner Firefox chrome theme.
 * Generated from $theme_name by bsdrunner-apply-firefox-theme.sh.
 */

:root {
    --bsdrunner-bg: $light_background;
    --bsdrunner-tab-chrome-bg: $light_tab_chrome;
    --bsdrunner-nav-chrome-bg: $light_nav_chrome;
    --bsdrunner-surface: $light_surface;
    --bsdrunner-surface-alt: $light_surface_alt;
    --bsdrunner-text: $light_text;
    --bsdrunner-chrome-text: $light_chrome_text;
    --bsdrunner-muted: $light_muted;
    --bsdrunner-accent: $accent;
    --bsdrunner-accent-strong: $accent;
    --bsdrunner-warning: $warning;

    --lwt-accent-color: var(--bsdrunner-tab-chrome-bg) !important;
    --lwt-text-color: var(--bsdrunner-chrome-text) !important;
    --lwt-selected-tab-background-color: var(--bsdrunner-surface) !important;
    --toolbar-bgcolor: var(--bsdrunner-nav-chrome-bg) !important;
    --toolbar-color: var(--bsdrunner-chrome-text) !important;
    --toolbar-field-background-color: var(--bsdrunner-bg) !important;
    --toolbar-field-color: var(--bsdrunner-text) !important;
    --toolbar-field-border-color: var(--bsdrunner-accent) !important;
    --toolbarbutton-hover-background: color-mix(in srgb, var(--bsdrunner-accent) 20%, transparent) !important;
    --toolbarbutton-active-background: color-mix(in srgb, var(--bsdrunner-accent) 34%, transparent) !important;
    --arrowpanel-background: var(--bsdrunner-surface) !important;
    --arrowpanel-color: var(--bsdrunner-text) !important;
    --arrowpanel-border-color: var(--bsdrunner-accent) !important;
    --urlbar-box-bgcolor: color-mix(in srgb, var(--bsdrunner-accent) 18%, var(--bsdrunner-bg)) !important;
    --tabs-navbar-separator-color: var(--bsdrunner-accent) !important;
    --chrome-content-separator-color: var(--bsdrunner-accent) !important;
}

#main-window,
#browser,
#navigator-toolbox {
    background-color: var(--bsdrunner-nav-chrome-bg) !important;
    color: var(--bsdrunner-chrome-text) !important;
}

#navigator-toolbox {
    border-bottom: 2px solid var(--bsdrunner-accent) !important;
}

#TabsToolbar,
#nav-bar,
#PersonalToolbar {
    color: var(--bsdrunner-chrome-text) !important;
}

#TabsToolbar {
    background:
        linear-gradient(90deg, var(--bsdrunner-accent) 0 3px, transparent 3px),
        var(--bsdrunner-tab-chrome-bg) !important;
}

#nav-bar,
#PersonalToolbar {
    background-color: var(--bsdrunner-nav-chrome-bg) !important;
}

#nav-bar {
    border-top: 1px solid color-mix(in srgb, var(--bsdrunner-accent) 48%, transparent) !important;
}

.tabbrowser-tab .tab-background {
    border-radius: 8px 8px 0 0 !important;
    margin-block: 5px 0 !important;
    margin-inline: 2px !important;
    background-color: color-mix(in srgb, var(--bsdrunner-nav-chrome-bg) 55%, transparent) !important;
    outline: 1px solid color-mix(in srgb, #ffffff 24%, transparent) !important;
    outline-offset: -1px !important;
    box-shadow: none !important;
}

.tabbrowser-tab[visuallyselected] .tab-background {
    background-color: color-mix(in srgb, var(--bsdrunner-surface) 50%, var(--bsdrunner-tab-chrome-bg)) !important;
    border-top: 3px solid var(--bsdrunner-accent) !important;
    outline: 1px solid color-mix(in srgb, var(--bsdrunner-surface) 60%, var(--bsdrunner-tab-chrome-bg)) !important;
    outline-offset: -1px !important;
    box-shadow: 0 -1px 0 color-mix(in srgb, #ffffff 35%, transparent) inset !important;
}

.tabbrowser-tab:not([visuallyselected]):hover .tab-background {
    background-color: color-mix(in srgb, var(--bsdrunner-nav-chrome-bg) 75%, transparent) !important;
    outline-color: color-mix(in srgb, #ffffff 65%, transparent) !important;
}

.tabbrowser-tab .tab-label,
.tabbrowser-tab .tab-secondary-label {
    color: var(--bsdrunner-chrome-text) !important;
}

.tabbrowser-tab[visuallyselected] .tab-label,
.tabbrowser-tab[visuallyselected] .tab-secondary-label {
    color: var(--bsdrunner-text) !important;
    font-weight: 700 !important;
}

.tabbrowser-tab:not([visuallyselected]) .tab-content {
    color: var(--bsdrunner-chrome-text) !important;
}

#urlbar-background,
#searchbar {
    background-color: var(--bsdrunner-surface) !important;
    border: 1px solid color-mix(in srgb, var(--bsdrunner-accent) 50%, var(--bsdrunner-surface-alt)) !important;
    border-radius: 8px !important;
    box-shadow: none !important;
}

#urlbar[focused="true"] #urlbar-background {
    border-color: var(--bsdrunner-accent-strong) !important;
    box-shadow: 0 0 0 2px color-mix(in srgb, var(--bsdrunner-accent) 28%, transparent) !important;
}

#urlbar:hover #urlbar-background,
#searchbar:hover {
    background-color: color-mix(in srgb, var(--bsdrunner-surface-alt) 54%, var(--bsdrunner-surface)) !important;
    border-color: color-mix(in srgb, var(--bsdrunner-accent) 78%, var(--bsdrunner-surface-alt)) !important;
}

#urlbar-input,
.searchbar-textbox {
    color: var(--bsdrunner-text) !important;
}

#identity-box {
    border-inline-end: 1px solid color-mix(in srgb, var(--bsdrunner-accent) 48%, transparent) !important;
}

toolbarbutton,
.toolbarbutton-icon,
.urlbar-icon,
#identity-icon {
    color: var(--bsdrunner-chrome-text) !important;
    fill: currentColor !important;
}

menupopup,
panel {
    --panel-background: var(--bsdrunner-surface) !important;
    --panel-color: var(--bsdrunner-text) !important;
    --panel-border-color: var(--bsdrunner-accent) !important;
}

menupopup,
panel,
panelview,
panelmultiview,
.panel-viewstack,
.panel-subview-body,
#appMenu-popup,
#appMenu-mainView {
    background-color: var(--bsdrunner-surface) !important;
    color: var(--bsdrunner-text) !important;
}

menupopup menu,
menupopup menuitem,
panel toolbarbutton,
panel .subviewbutton,
panel .toolbarbutton-text,
panel .toolbarbutton-icon,
panel .toolbarbutton-badge-stack,
#appMenu-popup toolbarbutton,
#appMenu-popup .subviewbutton,
#appMenu-popup .toolbarbutton-text,
#appMenu-popup .toolbarbutton-icon,
#appMenu-popup .toolbarbutton-badge-stack {
    color: var(--bsdrunner-text) !important;
    fill: currentColor !important;
}

menupopup menu:hover,
menupopup menuitem:hover,
panel toolbarbutton:hover,
panel .subviewbutton:hover,
#appMenu-popup toolbarbutton:hover,
#appMenu-popup .subviewbutton:hover {
    background-color: var(--bsdrunner-surface-alt) !important;
    color: var(--bsdrunner-text) !important;
}

findbar {
    background-color: var(--bsdrunner-surface) !important;
    color: var(--bsdrunner-text) !important;
    border-top: 2px solid var(--bsdrunner-accent) !important;
    box-shadow: 0 -1px 0 color-mix(in srgb, var(--bsdrunner-accent) 30%, transparent) !important;
}

findbar toolbarbutton,
findbar .toolbarbutton-icon,
findbar .toolbarbutton-text,
findbar .findbar-find-previous,
findbar .findbar-find-next,
findbar .findbar-closebutton {
    color: var(--bsdrunner-text) !important;
    fill: currentColor !important;
}

findbar toolbarbutton {
    background-color: color-mix(in srgb, var(--bsdrunner-accent) 12%, var(--bsdrunner-surface)) !important;
    border: 1px solid color-mix(in srgb, var(--bsdrunner-accent) 62%, var(--bsdrunner-surface-alt)) !important;
    border-radius: 6px !important;
}

findbar toolbarbutton:hover {
    background-color: color-mix(in srgb, var(--bsdrunner-accent) 24%, var(--bsdrunner-surface)) !important;
    border-color: var(--bsdrunner-accent) !important;
}

findbar toolbarbutton:hover,
findbar toolbarbutton:hover .toolbarbutton-icon,
findbar toolbarbutton:hover .toolbarbutton-text,
findbar toolbarbutton[checked="true"],
findbar toolbarbutton[open="true"],
findbar toolbarbutton:active {
    color: var(--bsdrunner-text) !important;
    fill: currentColor !important;
}

findbar .findbar-closebutton {
    background-color: color-mix(in srgb, var(--bsdrunner-warning) 16%, var(--bsdrunner-surface)) !important;
    border-color: color-mix(in srgb, var(--bsdrunner-warning) 70%, var(--bsdrunner-surface-alt)) !important;
}

findbar .findbar-closebutton:hover {
    background-color: color-mix(in srgb, var(--bsdrunner-warning) 30%, var(--bsdrunner-surface)) !important;
    border-color: var(--bsdrunner-warning) !important;
}

findbar .findbar-textbox {
    background-color: var(--bsdrunner-bg) !important;
    color: var(--bsdrunner-text) !important;
    border: 1px solid color-mix(in srgb, var(--bsdrunner-accent) 58%, var(--bsdrunner-surface-alt)) !important;
}
EOF
}

write_user_content() {
    target="$1"

    cat > "$target" <<EOF
/*
 * BSDRunner Firefox content theme.
 * Generated from $theme_name by bsdrunner-apply-firefox-theme.sh.
 */

@-moz-document url("about:home"), url("about:newtab"), url("about:privatebrowsing") {
    :root {
        --newtab-background-color: $light_background !important;
        --newtab-background-color-secondary: $light_surface !important;
        --newtab-text-primary-color: $light_text !important;
        --newtab-primary-action-background: $accent !important;
    }

    body,
    .outer-wrapper {
        background: $light_background !important;
        color: $light_text !important;
    }

    .search-wrapper .search-handoff-button,
    .tile,
    .top-site-outer .tile,
    .card-outer,
    .ds-card {
        background-color: $light_surface !important;
        color: $light_text !important;
        border-color: $accent !important;
        box-shadow: none !important;
    }

    a,
    .search-handoff-button .fake-textbox,
    .context-menu-button,
    .icon {
        color: $accent !important;
        fill: currentColor !important;
    }
}

@-moz-document url-prefix("about:preferences"), url-prefix("about:addons") {
    :root {
        --in-content-page-background: $light_background !important;
        --in-content-page-color: $light_text !important;
        --in-content-text-color: $light_text !important;
        --in-content-deemphasized-text: $light_muted !important;
        --in-content-box-background: $light_surface !important;
        --in-content-box-background-odd: $light_background !important;
        --in-content-box-border-color: $light_surface_alt !important;
        --in-content-border-color: $light_surface_alt !important;
        --in-content-link-color: $accent !important;
        --in-content-accent-color: $accent !important;
        --in-content-primary-button-background: $accent !important;
        --in-content-primary-button-background-hover: $accent_strong !important;
        --in-content-button-background: $light_surface !important;
        --in-content-button-background-hover: $light_surface_alt !important;
        --in-content-item-hover: $light_surface_alt !important;
        --in-content-item-selected: color-mix(in srgb, $accent 18%, $light_surface) !important;
    }

    body,
    main,
    groupbox,
    deck,
    richlistbox,
    tree,
    .main-content,
    .main-content-container,
    .pane-container,
    .content-blocking-category,
    .subcategory,
    .card,
    .addon-card {
        background-color: $light_background !important;
        color: $light_text !important;
    }

    h1,
    h2,
    h3,
    label,
    description,
    legend,
    caption,
    checkbox,
    radio,
    menulist,
    richlistitem,
    .text-link,
    .sidebar-footer-label,
    .category-name,
    .addon-name,
    .addon-description {
        color: $light_text !important;
    }

    .category,
    .navigation,
    .sidebar,
    .sidebar-footer-list,
    .sidebar-footer-link,
    .sticky-container,
    .search-container {
        background-color: $light_surface !important;
        color: $light_text !important;
    }

    .category[selected],
    .category:hover,
    richlistitem[selected],
    richlistitem:hover {
        background-color: color-mix(in srgb, $accent 16%, $light_surface) !important;
        color: $light_text !important;
    }

    input,
    textarea,
    search-textbox,
    menulist,
    select,
    button {
        background-color: $light_surface !important;
        color: $light_text !important;
        border-color: color-mix(in srgb, $accent 45%, $light_surface_alt) !important;
    }

    input:focus,
    textarea:focus,
    search-textbox:focus,
    menulist:focus,
    select:focus,
    button:focus {
        border-color: $accent !important;
        box-shadow: 0 0 0 2px color-mix(in srgb, $accent 24%, transparent) !important;
    }
}
EOF
}

ensure_import() {
    css_file="$1"
    import_line="$2"

    if [ -f "$css_file" ] && grep -Fxq "$import_line" "$css_file"; then
        return
    fi

    tmp_file="$(mktemp "${TMPDIR:-/tmp}/bsdrunner-firefox-css.XXXXXX")"
    {
        printf '%s\n' "$import_line"
        [ ! -f "$css_file" ] || cat "$css_file"
    } > "$tmp_file"
    mv "$tmp_file" "$css_file"
}

ensure_user_pref() {
    profile_dir="$1"
    user_js="$profile_dir/user.js"

    ensure_user_pref_line "$user_js" \
        "// BSDRunner: enable profile chrome CSS." \
        'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
    ensure_user_pref_line "$user_js" \
        "// BSDRunner: use the portal file picker to avoid GTK/Wayland hit-test glitches." \
        'user_pref("widget.use-xdg-desktop-portal.file-picker", 1);'
}

ensure_user_pref_line() {
    user_js="$1"
    comment="$2"
    pref="$3"

    if [ -f "$user_js" ] && grep -Fxq "$pref" "$user_js"; then
        return
    fi

    {
        printf '\n%s\n' "$comment"
        printf '%s\n' "$pref"
    } >> "$user_js"
}

profile_count=0

while IFS= read -r firefox_home; do
    [ -n "$firefox_home" ] || continue
    while IFS= read -r profile_dir; do
        [ "$profile_dir" != "$firefox_home" ] || continue
        if [ ! -f "$profile_dir/prefs.js" ] && [ ! -f "$profile_dir/compatibility.ini" ]; then
            continue
        fi

        profile_count=$((profile_count + 1))
        chrome_dir="$profile_dir/chrome"
        mkdir -p "$chrome_dir"

        write_user_chrome "$chrome_dir/bsdrunner-userChrome.css"
        write_user_content "$chrome_dir/bsdrunner-userContent.css"
        ensure_import "$chrome_dir/userChrome.css" '@import url("bsdrunner-userChrome.css");'
        ensure_import "$chrome_dir/userContent.css" '@import url("bsdrunner-userContent.css");'
        ensure_user_pref "$profile_dir"

        echo ":: Applied BSDRunner Firefox theme to $(basename "$profile_dir")"
    done <<EOF
$(find "$firefox_home" -maxdepth 1 -type d | sort)
EOF
done <<EOF
$firefox_homes
EOF

if [ "$profile_count" -eq 0 ]; then
    echo ":: No initialized Firefox profiles found; skipping Firefox theme"
fi
