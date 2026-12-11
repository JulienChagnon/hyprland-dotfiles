-- =============================================================================
-- Hyprland configuration (0.57+ Lua syntax)
-- Converted 2026-11-23 from the v0.55 hyprland.conf (Atlas), same settings.
-- Docs: https://wiki.hypr.land/configuring/   API stubs: /usr/share/hypr/stubs/hl.meta.lua
-- =============================================================================

-- Per-machine settings (GPU env vars), kept out of the dotfiles repo: host.lua next to this file.
-- pcall so a machine without host.lua still loads the rest. host.lua may return a table
-- of overrides (for example main_monitor); anything else counts as "no overrides".
local ok, host = pcall(require, "host")
if not ok or type(host) ~= "table" then host = {} end


----------------
--- MONITORS ---
----------------

-- Pin positions so a resume/hotplug can't reorder the layout (it did on 2026-11-09:
-- DP-1 moved, waybar kept the old coordinates and drew off-screen).
-- Samsung main screen on the left, MacroSilicon HDMI output to its right.
-- Matched by description, not port (ports renumber after reboots).
-- "samsung" is the main screen; host.lua can name a different one (Predator: LG on HDMI).
--
-- displays.lua is written by ~/.local/bin/hypr-displays (Displays menu, SUPER+SHIFT+P) for
-- the screens connected right now: layout, main screen, resolution, scale, orientation.
-- Its rules come after the defaults below and replace them for the screens it names.
-- package.loaded reset: make `hyprctl reload` re-read the file instead of a cached copy.
package.loaded["displays"] = nil
local okd, displays = pcall(require, "displays")
if not okd or type(displays) ~= "table" then displays = {} end
local managed = {}
for _, spec in ipairs(displays.monitors or {}) do managed[spec.output] = true end

local samsung   = displays.main_monitor or host.main_monitor
                  or "desc:Samsung Electric Company LS24C33xG H9TX501912"
local converter = "desc:HJW MACROSILICON 0x0002E9BD"

if not managed[samsung] then
    hl.monitor({ output = samsung, mode = "preferred", position = "0x0", scale = 1 })
end
-- 720x480 at 59.94 Hz: native NTSC for the CVBS converter (no scaling, one picture per field).
-- Sits right of everything else (right_edge from displays.lua) so it never overlaps a screen.
hl.monitor({ output = converter, mode = "720x480@59.94",
             position = tostring(displays.right_edge or 1920) .. "x0", scale = 1 })
-- Fallback for anything else plugged in (hypr-displays then gives it explicit rules)
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
for _, spec in ipairs(displays.monitors or {}) do hl.monitor(spec) end

-- Workspaces 1-8 belong to the main screen. The converter output (OpenVRX bench) gets a
-- NAMED workspace "bench" instead of a number: named workspaces are skipped by the +1/-1
-- workspace cycling (wheel, SUPER+,/.), and waybar hides it (ignore-workspaces), so the
-- bench never shows up as desktop 9/10. mpv finds the converter by output name, not workspace.
-- Without these a newly connected monitor takes the first free workspace id.
hl.workspace_rule({ workspace = "1", monitor = samsung, default = true })
for i = 2, 8 do
    hl.workspace_rule({ workspace = tostring(i), monitor = samsung })
end
hl.workspace_rule({ workspace = "name:bench", monitor = converter, default = true })


-------------------
--- MY PROGRAMS ---
-------------------

local terminal    = "kitty"
local fileManager = "thunar"
local menu        = "wofi --show drun"
local bin         = "~/.local/bin/"


-----------------
--- AUTOSTART ---
-----------------

hl.on("hyprland.start", function()
    -- Finish starting the keyring daemon that SDDM's PAM launched with --login.
    -- Until its components are up, hyprlock's pam_gnome_keyring cannot unlock
    -- the login keyring ("couldn't create login credential"), so it stays locked
    -- and the first app that needs a secret prompts for the password.
    hl.exec_cmd("gnome-keyring-daemon --start --components=pkcs11,secrets")
    -- Lock immediately on session start: SDDM autologins into this session,
    -- so hyprlock (not the SDDM greeter) is the screen you unlock at boot.
    hl.exec_cmd("hyprlock")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("mako")
    hl.exec_cmd("waybar")
    hl.exec_cmd("flatpak run com.dropbox.Client")
    hl.exec_cmd("bash -c 'nohup /home/JulienMTB/.local/bin/waybar-ram-logger >/dev/null 2>&1 &'")
    -- Desktop portal: bring up graphical-session.target so xdg-desktop-portal
    -- starts (full-screen / window sharing in Chromium, screenshots, etc.)
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    -- Sync window border colour to the active waybar theme
    hl.exec_cmd(bin .. "hypr-border-sync")
    -- Display layouts: apply the saved one for the screens present, then follow hotplugs
    hl.exec_cmd(bin .. "hypr-displays --watch")
    -- Remembers the last closed window (class, cwd, command) for SUPER+T
    hl.exec_cmd(bin .. "hypr-window-tracker")
    -- keeps the Chromium PiP window out of the cursor's way (rule "chromium-pip")
    hl.exec_cmd(bin .. "hypr-pip-dodge")
    -- Clipboard history for SUPER+V: every copy (text and images) goes into cliphist
    hl.exec_cmd("wl-paste --type text --watch cliphist -max-items 100 store")
    hl.exec_cmd("wl-paste --type image --watch cliphist -max-items 100 store")
end)


-----------------------------
--- ENVIRONMENT VARIABLES ---
-----------------------------

hl.env("XCURSOR_THEME", "BreezeX-RosePine-Linux")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "rose-pine-hyprcursor")


---------------------
--- LOOK AND FEEL ---
---------------------

hl.config({
    general = {
        gaps_in  = 2,
        gaps_out = 6,
        border_size = 2,
        col = {
            active_border   = "rgba(1ae6ccee)", -- overridden at login by hypr-border-sync per waybar theme
            inactive_border = "rgba(595959aa)",
        },
        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },
        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = { enabled = true },

    dwindle   = { preserve_split = true },
    master    = { new_status = "master" },
    scrolling = { fullscreen_on_one_column = true },

    misc = {
        key_press_enables_dpms = true, -- wake displays after using Remote access mode
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        -- Honour "activate" requests: opening a link from another app
        -- switches to the browser's workspace and focuses it.
        focus_on_activate       = true,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = -0.4,
        touchpad = { natural_scroll = false },
    },
})


------------------
--- ANIMATIONS ---
------------------

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}    } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}  } })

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
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.5,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 3.0,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 3.5,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })


-------------------
--- KEYBINDINGS ---
-------------------

local mainMod = "SUPER"
local function key(k) return mainMod .. " + " .. k end
local function skey(k) return mainMod .. " + SHIFT + " .. k end

hl.bind(skey("R"), hl.dsp.reload_config())

hl.bind(key("Q"),      hl.dsp.exec_cmd(terminal))
hl.bind(key("E"),      hl.dsp.exec_cmd(fileManager))
hl.bind(key("R"),      hl.dsp.exec_cmd(menu))
hl.bind(key("W"),      hl.dsp.exec_cmd(bin .. "wallpaper-picker"))
hl.bind(key("SPACE"),  hl.dsp.exec_cmd(bin .. "hypr-launcher"))
hl.bind(key("O"),      hl.dsp.exec_cmd(bin .. "waybar-theme-picker"))
hl.bind(skey("P"),     hl.dsp.exec_cmd(bin .. "hypr-displays"))          -- display settings (like Win+P)
hl.bind(key("T"),      hl.dsp.exec_cmd(bin .. "hypr-reopen-last"))       -- reopen the last closed window
hl.bind(key("I"),      hl.dsp.exec_cmd(bin .. "hypr-settings-picker"))
hl.bind(key("S"),      hl.dsp.exec_cmd(bin .. "hypr-system-menu"))   -- network profiles, net-speed toggle, headless Claude runs, snapshots
hl.bind(key("Return"), hl.dsp.exec_cmd(bin .. "hypr-send-enter-all"))
hl.bind(key("C"),      hl.dsp.exec_cmd('kitty --title "Claude" -e claude'))
hl.bind(key("G"),      hl.dsp.exec_cmd(bin .. "hypr-pip-dodge toggle"))   -- pause/resume PiP dodging (to click its controls)
hl.bind(key("Z"),      hl.dsp.window.fullscreen_state({ internal = 2, client = 0, action = "toggle" }))
hl.bind(key("A"),      hl.dsp.exec_cmd(bin .. "hypr-app-launcher"))
hl.bind(key("D"),      hl.dsp.exec_cmd("flatpak run com.github.flxzt.rnote"))
hl.bind(key("V"),      hl.dsp.exec_cmd(bin .. "hypr-clipboard"))   -- clipboard history popup at the mouse
hl.bind("Print",       hl.dsp.exec_cmd(bin .. "hypr-screenshot"))   -- region -> clipboard + file; click notification to edit

hl.bind(key("X"), hl.dsp.window.close())
hl.bind(key("F"), hl.dsp.window.float({ action = "toggle" }))

-- Esc closes the waybar popups (GPU view, Mission Center) as well as SUPER+X. Every
-- other window keeps Esc: the bind is non-consuming, so the key still reaches the app,
-- and the function only closes when the focused window is one of these classes.
local ESC_CLOSES = { ["waybar-chart"] = true, ["io.missioncenter.MissionCenter"] = true }
hl.bind("Escape", function()
    local w = hl.get_active_window()
    if w and ESC_CLOSES[w.class] then hl.dispatch(hl.dsp.window.close()) end
end, { non_consuming = true })
hl.bind(key("P"), hl.dsp.window.pseudo())
hl.bind(key("J"), hl.dsp.layout("togglesplit"))

hl.bind(key("left"),  hl.dsp.focus({ direction = "left" }))
hl.bind(key("right"), hl.dsp.focus({ direction = "right" }))
hl.bind(key("up"),    hl.dsp.focus({ direction = "up" }))
hl.bind(key("down"),  hl.dsp.focus({ direction = "down" }))

hl.bind(key("L"), hl.dsp.exec_cmd("hyprlock"))
hl.bind(key("M"), hl.dsp.exec_cmd(bin .. "hypr-power-menu"))

-- Workspaces: SUPER+N goes there, SUPER+SHIFT+N moves the window there (0 = 10).
-- SUPER+SHIFT+7 is hypr-close-workspace instead.
for i = 1, 10 do
    local k = tostring(i % 10)
    hl.bind(key(k), hl.dsp.focus({ workspace = i }))
    if i == 7 then
        hl.bind(skey(k), hl.dsp.exec_cmd(bin .. "hypr-close-workspace"))
    else
        hl.bind(skey(k), hl.dsp.window.move({ workspace = i }))
    end
end

-- Scratchpad (moved from S to N on 2026-11-04; SUPER+S is hypr-system-menu)
hl.bind(key("N"),  hl.dsp.workspace.toggle_special("magic"))
hl.bind(skey("N"), hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind(key("mouse_down"), hl.dsp.focus({ workspace = "+1" }))
hl.bind(key("mouse_up"),   hl.dsp.focus({ workspace = "-1" }))
hl.bind(key("comma"),      hl.dsp.focus({ workspace = "-1" }))
hl.bind(key("period"),     hl.dsp.focus({ workspace = "+1" }))

-- Send focused window to prev/next OPEN desktop (skips empty ones), follow it
hl.bind(skey("comma"),  hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(skey("period"), hl.dsp.window.move({ workspace = "e+1" }))

hl.bind(key("mouse:272"), hl.dsp.window.drag(),   { mouse = true })
hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })
-- SUPER + middle-click: quick menu at the cursor, over any app (kitty also opens it on plain right-click)
hl.bind(key("mouse:274"), hl.dsp.exec_cmd(bin .. "hypr-quick-menu"))

local el = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), el)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      el)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     el)
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   el)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  el)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  el)

local l = { locked = true }
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       l)
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), l)
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), l)
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   l)

-- SUPER+H shows the keybinds cheatsheet (persistent; close with SUPER+X)
hl.bind(key("H"), hl.dsp.exec_cmd(bin .. "hypr-cheatsheet"))   -- popup; any key closes, SUPER+H toggles


------------------------------
--- WINDOWS AND WORKSPACES ---
------------------------------

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({ name = "hyprland-run", match = { class = "^(hyprland-run)$" }, float = true, move = "20 960" })
hl.window_rule({ name = "pavucontrol",  match = { class = ".*[Pp]avucontrol.*" }, float = true, center = true })
hl.window_rule({ name = "waybar-chart", match = { class = "^(waybar-chart)$" },   float = true, center = true })
-- Mission Center (waybar CPU / RAM click, ~/.local/bin/sysmon): a popup like the GPU view
hl.window_rule({ name = "missioncenter", match = { class = "^(io.missioncenter.MissionCenter)$" },
                 float = true, size = "1100 750", center = true })
hl.window_rule({ name = "cheatsheet",   match = { class = "^(hypr-cheatsheet)$" },
                 float = true, size = "880 570", center = true, pin = true })
hl.window_rule({ name = "app-launcher", match = { title = "^(hypr-app-launcher)$" }, float = true, center = true, pin = true })
hl.window_rule({ name = "power-menu",   match = { title = "^(hypr-power-menu)$" },   float = true, center = true, pin = true })
-- Chromium picture-in-picture: floats, pinned so it follows you to every workspace,
-- never steals focus when it opens. hypr-pip-dodge (autostart) places it bottom-right
-- and slides it to another corner when the cursor comes near; SUPER+G pauses that.
hl.window_rule({ name = "chromium-pip",
                 -- title only: Chromium on Wayland gives the PiP window an EMPTY class
                 match = { title = "^([Pp]icture[ -]in[ -][Pp]icture)$" },
                 float = true, pin = true, no_initial_focus = true, keep_aspect_ratio = true })
