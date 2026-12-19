-- Hyprland for Hypr mode (dock → Settings → Windows → Hypr). Same shell, same keys as
-- driftwm where they mean the same thing, Hyprland's workspaces and tiling for the rest.
-- Started by ~/.config/driftwm/shell/bin/session.sh. Super+Alt+R reloads it.
-- Your own Hyprland config (~/.config/hypr) isn't used here and isn't touched.

local home = os.getenv("HOME")
local shell = os.getenv("DRIFT_SHELL") or (home .. "/.config/driftwm/shell")   -- DRIFT_SHELL: a test copy
local bin = shell .. "/bin/"
local function ipc(args) return "qs -p " .. shell .. " ipc call island " .. args end
local nested = os.getenv("DRIFT_NESTED") ~= nil   -- testing inside another desktop

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Monitor: 1920x1080 at its top refresh rate, like driftwm's [[outputs]]
hl.monitor({ output = "DP-3", mode = "1920x1080@239.65Hz", position = "0x0", scale = 1, cm = "srgb" })   -- srgb: no switch to wide gamut (and a black flash) when an app goes fullscreen
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
  general = {
    layout = "dwindle",
    gaps_in = 4,                -- 8 between two windows, like driftwm's snap gap
    gaps_out = 6,
    float_gaps = 6,
    border_size = 1,
    col = {                     -- the theme sets these (theme.lua, below)
      active_border = "rgb(fdf5c9)",
      inactive_border = "rgb(434343)",
    },
    resize_on_border = true,
    extend_border_grab_area = 30,
    allow_tearing = true,       -- games below may tear for lower input lag
  },
  decoration = {
    rounding = 12,
    -- frosted glass: wide enough that what is behind turns to colour, not readable text
    blur = { enabled = true, size = 9, passes = 3, noise = 0.02, vibrancy = 0.25, contrast = 1.0, brightness = 0.9, new_optimizations = true, xray = false },
    shadow = { enabled = false },
  },
  dwindle = { preserve_split = true },
  input = {
    kb_layout = "us",
    repeat_delay = 600,
    repeat_rate = 25,
    accel_profile = "flat",
    follow_mouse = 1,
    touchpad = { natural_scroll = true, disable_while_typing = false },
  },
  misc = {
    focus_on_activate = false,
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgb(141414)",
  },
})

hl.curve("drift", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.animation({ leaf = "windows", enabled = true, speed = 5, bezier = "drift", style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "drift", style = "popin 80%" })
hl.animation({ leaf = "layers", enabled = true, speed = 5, bezier = "drift", style = "fade" })
hl.animation({ leaf = "fade", enabled = true, speed = 5, bezier = "drift" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "drift", style = "slide" })

-- the shell's panels and dock: frosted like driftwm draws them
-- (patterns match the whole name, hence the .*)
hl.layer_rule({ match = { namespace = "^drift-.*$" }, blur = true, ignore_alpha = 0.3 })

-- games: Roblox keeps its own fullscreen in step, games may tear
hl.window_rule({ match = { class = "^(org\\.vinegarhq\\.Sober)$" }, sync_fullscreen = true })
hl.window_rule({ match = { class = "^(steam_app_[0-9]+|org\\.vinegarhq\\.Sober|gamescope)$" }, immediate = true })

-- ---- keys ----
local mod = "SUPER"
local function key(k, cmd, opts) hl.bind(mod .. " + " .. k, hl.dsp.exec_cmd(cmd), opts) end

-- apps
key("Q", "kitty")
key("E", "ski")
key("R", ipc("open run"))                 -- launcher: apps, windows, emoji, files
key("period", ipc("tab emoji"))
key("L", bin .. "lock.sh", { locked = true })
hl.bind(mod .. " + C", function()          -- close, but never Roblox by accident
  local w = hl.get_active_window()
  if w ~= nil and w.class == "org.vinegarhq.Sober" then return end
  hl.dispatch(hl.dsp.window.close())
end)

-- windows
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
for k, d in pairs({ Left = "l", Right = "r", Up = "u", Down = "d" }) do
  hl.bind(mod .. " + " .. k, hl.dsp.focus({ direction = d }))
  hl.bind(mod .. " + CTRL + " .. k, hl.dsp.window.move({ direction = d }))
end
hl.bind(mod .. " + SHIFT + Left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + Right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + Up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + Down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mod .. " + ALT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mod .. " + CTRL + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + Tab", hl.dsp.exec_cmd(ipc("overview")))   -- every workspace side by side (Overview.qml)
hl.bind("ALT + Tab", hl.dsp.exec_cmd(ipc("next")))
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd(ipc("prev")))

-- workspaces: Super+N goes there, Super+Shift+N takes the window you're in along
for i = 1, 9 do
  hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse_down", hl.dsp.exec_cmd(ipc("spot 1")))    -- next workspace, empty ones too (1 to 9)
hl.bind(mod .. " + mouse_up", hl.dsp.exec_cmd(ipc("spot -1")))
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- the shell
key("N", ipc("open ntf"))                 -- notifications
key("V", ipc("open clip"))                -- clipboard history
key("ALT + C", ipc("open clip"))
key("B", ipc("open sys"))                 -- system: stats, Bluetooth, power
key("D", ipc("shelf"))                    -- the shelf: note, focus timer
key("SHIFT + N", ipc("sides"))
key("SHIFT + W", bin .. "walls-toggle.sh") -- wallpaper picker
key("slash", bin .. "welcome.sh")          -- the Welcome guide
key("SPACE", ipc("playpause"), { locked = true })
key("SHIFT + S", ipc("snap"))             -- freeze the screen, then a photo or a video
hl.bind("Print", hl.dsp.exec_cmd(ipc("snap")))
hl.bind(mod .. " + Print", hl.dsp.exec_cmd(bin .. "shot.sh screen"))
hl.bind(mod .. " + ALT + R", hl.dsp.exec_cmd("hyprctl reload"))

-- media keys
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true, locked = true })

-- ---- autostart ----
hl.on("hyprland.start", function()
  if not nested then
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE HALCYON_SESSION")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
  end
  hl.exec_cmd("qs -p " .. shell)          -- the dock, panels, notifications, wallpaper
  hl.exec_cmd(bin .. "reopen.py")          -- the apps you had open before switching
  if not nested then
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("sleep 3; steam -silent")
  end
end)

-- colours from the theme (written by shell/bin/theme.py), if it has run
pcall(require, "theme")
