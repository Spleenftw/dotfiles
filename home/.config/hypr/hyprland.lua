local mainMod = "ALT"
local terminal = "alacritty"
local browser = "brave-browser"
local editor = "nvim"
local menu = "rofi -show drun -modi drun"

-------------------------
---- GENERAL / LOOK -----
-------------------------
hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 5,
        border_size = 2,
    },
    decoration = {
        rounding = 0,
    },
    input = {
        kb_layout = "fr",
        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.config({
    animations = {
        enabled = true,
    },
})

hl.animation({
    leaf = "windows",
    enabled = true,
    speed = 0.5,
    bezier = "default",
    style = "popin 80%",
})

hl.animation({
    leaf = "workspaces",
    enabled = true,
    speed = 1.0,
    bezier = "default",
})

---------------------
---- AUTOSTART -------
---------------------
hl.on("hyprland.start", function()
    -- Fix: the path was missing its leading slash, so wal failed and swaybg never started.
    hl.exec_cmd('"' .. os.getenv("HOME") .. '/.local/bin/dotfiles-wallpaper" --restore')
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaync")
    hl.exec_cmd("hypridle")
    -- Agent polkit : fenêtres de mot de passe administrateur.
    hl.exec_cmd('for a in /usr/lib/*/libexec/polkit-kde-authentication-agent-1 /usr/lib/polkit-kde-authentication-agent-1 /usr/bin/lxpolkit; do [ -x "$a" ] && exec "$a"; done')
    hl.exec_cmd("mailspring --background")
    hl.exec_cmd("/opt/Bitwarden/bitwarden")
    hl.exec_cmd("discord --start-minimized")
end)

-------------------------
---- KEYBINDINGS ---------
-------------------------

-- Core / session
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exit())          -- was modkey+Shift+q "quit awesome"
hl.bind(mainMod .. " + CONTROL + R", hl.dsp.exec_cmd("hyprctl reload")) -- closest analog to "reload awesome"

-- Window focus / swap (Tab cycles focus, Left/Right swap by index)
hl.bind(mainMod .. " + TAB", hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + Right", hl.dsp.window.swap({ next = true }))
hl.bind(mainMod .. " + Left", hl.dsp.window.swap({ prev = true }))

-- Floating / fullscreen / pin
hl.bind(mainMod .. " + CONTROL + Space", hl.dsp.window.float())
hl.bind(mainMod .. " + Up", hl.dsp.window.fullscreen())   -- was "(un)maximize"
hl.bind(mainMod .. " + T", hl.dsp.window.pin())            -- was "toggle keep on top"

-- Minimize: tag the window, then send it to special:minimized
hl.bind(mainMod .. " + Down", function()
    hl.dispatch(hl.dsp.window.tag({ tag = "minimized", window = hl.get_active_window() }))
    hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized", follow = false }))
end)

-- Restore: bring tagged windows back to the current workspace, without taking focus
hl.bind(mainMod .. " + CONTROL + N", function()
    if hl.get_workspace("special:minimized") then
        hl.dispatch(hl.dsp.window.move({
            workspace = hl.get_active_workspace(),
            window = "tag:minimized",
            follow = false,
        }))
        hl.dispatch(hl.dsp.window.clear_tags({ window = "tag:minimized" }))
    end
end)

-- Move focus to another monitor (was modkey+o "move to screen" in awesome)
hl.bind(mainMod .. " + O", hl.dsp.focus({ monitor = "+1" }))

-- Launchers
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd('"' .. os.getenv("HOME") .. '/.local/bin/dotfiles-run"'))
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("command -v code >/dev/null && exec code; exec " .. terminal .. " -e " .. editor))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd(terminal .. " --class nvim -e " .. editor .. " %F"))

hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))

-- Notification center (swaync)
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t -sw"))

-- Screenshot (grim + slurp + wl-copy, Wayland native)
hl.bind(mainMod .. " + SHIFT + S",
    hl.dsp.exec_cmd([[bash -c 'g=$(slurp) || exit; f=$HOME/Pictures/Screenshots/Screenshot_$(date +%y%m%d_%H%M%S).png; mkdir -p "${f%/*}"; grim -g "$g" "$f" && wl-copy < "$f"']]))

-- Volume
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("amixer -q set Master 5%+"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("amixer -q set Master 5%-"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("amixer -q set Master toggle"))

-- Backlight
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -c backlight set 5%+"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -c backlight set 5%-"))

-------------------------
---- WORKSPACES ----------
-------------------------
local workspaceKeys = { "ampersand", "eacute", "quotedbl", "apostrophe", "parenleft", "minus" }
for i, key in ipairs(workspaceKeys) do
    local ws = tostring(i)
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = ws }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = ws, follow = false }))
end

-------------------------
-------- RULES ----------
-------------------------
hl.window_rule({
    name  = "bitwarden-popup",
    match = { class = "^brave-nngceckbapebfimnlniiiahkandclblb-Default$" },
    float = true,
    center = true,
})

-- Bitwarden desktop : vient sur le workspace actif quand il demande un
-- déverrouillage ou une autorisation SSH.
hl.on("window.urgent", function(w)
    if not w or not (w.class or ""):lower():find("bitwarden", 1, true) then return end

    local ws = hl.get_active_workspace()
    if not ws then return end

    hl.dispatch(hl.dsp.window.move({ workspace = ws, window = w, follow = false }))
    hl.dispatch(hl.dsp.focus({ window = w }))
end)

-- Sélecteur réseau dans une fenêtre flottante.
hl.window_rule({
    name = "wifi-menu",
    match = { class = "^dotfiles-wifi$" },
    float = true,
    center = true,
})


-- Confirmation des associations Bluetooth.
hl.window_rule({
    name = "bluetooth-menu",
    match = { class = "^dotfiles-bluetooth$" },
    float = true,
    center = true,
})


-- Frosted menu backgrounds: preserve a readable tint over a blurred wallpaper.
hl.config({
    decoration = {
        blur = { enabled = true, size = 8, passes = 3, popups = true },
    },
})
hl.layer_rule({
    name = "dotfiles-menu-blur",
    match = { namespace = "^wofi$" },
    blur = true,
    xray = true,
    ignore_alpha = 0.01,
})

-- Réglages propres à cette machine (facultatif, ignoré par Git).
local localConfig = os.getenv("HOME") .. "/.config/hypr/local.lua"
local localFile = io.open(localConfig, "r")
if localFile then
    localFile:close()
    dofile(localConfig)
end
