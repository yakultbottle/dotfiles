-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- User window-rule overrides template.
-- Add, override, or customize personal window rules here.
--
-- =============================================================================
-- WINDOW RULE SYNTAX & PROPERTIES (KoolDots Lua)
-- =============================================================================
-- • apply_window_rule({
--     name = "unique-rule-identifier",
--     match = {
--       class = "regex_pattern",          -- Matches window class (WM_CLASS)
--       title = "regex_pattern",          -- Matches window title
--       initial_class = "regex_pattern",  -- Matches class when first opened
--       initial_title = "regex_pattern",  -- Matches title when first opened
--       tag = "tag_name",                 -- Matches assigned tag
--       fullscreen = true | 0 | 1,        -- Matches fullscreen status
--     },
--     -- Action properties:
--     float = true | false,               -- Float the window
--     center = true | false,              -- Center floating window on screen
--     size = "width height",              -- e.g. "800 600" or "(monitor_w*0.6) (monitor_h*0.6)"
--     move = "x y",                       -- e.g. "100 100" or "72% 7%"
--     workspace = "1" | "special:name",   -- Target workspace
--     opacity = 0.95 | "0.95 0.85",       -- Active & inactive opacity
--     pin = true | false,                 -- Pin window across all workspaces
--     tag = "+tagname",                   -- Assign custom tag
--     idle_inhibit = "fullscreen" | "always" | "focus",
--     no_blur = true | false,             -- Disable background blur for this window
--     no_initial_focus = true | false,    -- Prevent stealing focus on spawn
--     keep_aspect_ratio = true | false,   -- Maintain aspect ratio when resized
--   })
--
-- TIP: Run `hyprctl activewindow` or `hyprctl clients` in a terminal to find
--      the exact `class` and `title` of any open window!
--
-- =============================================================================
-- EXAMPLES OF COMMON USER WINDOW RULES
-- =============================================================================
--
-- 1. FLOATING & CENTERING TOOLS & UTILITIES:
--    apply_window_rule({
--      name = "user-float-pavucontrol",
--      match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol)$" },
--      float = true,
--      center = true,
--      size = "(monitor_w*0.5) (monitor_h*0.55)",
--    })
--
--    apply_window_rule({
--      name = "user-float-bluetooth-manager",
--      match = { class = "^(blueman-manager)$" },
--      float = true,
--      center = true,
--      size = "600 500",
--    })
--
-- 2. ASSIGNING APPS TO SPECIFIC WORKSPACES:
--    apply_window_rule({
--      name = "user-spotify-workspace",
--      match = { class = "^([Ss]potify)$" },
--      workspace = "9",
--    })
--
--    apply_window_rule({
--      name = "user-discord-workspace",
--      match = { class = "^([Dd]iscord|[Ww]ebCord|[Vv]esktop)$" },
--      workspace = "10",
--    })
--
-- 3. CUSTOM OPACITY RULES (TRANSPARENCY):
--    apply_window_rule({
--      name = "user-transparent-terminal",
--      match = { class = "^(kitty|ghostty|Alacritty)$" },
--      opacity = "0.90 0.80", -- active=0.90, inactive=0.80
--    })
--
-- 4. PICTURE-IN-PICTURE (FLOAT, MOVE & PIN):
--    apply_window_rule({
--      name = "user-pip-video",
--      match = { title = "^[Pp]icture-in-[Pp]icture$" },
--      float = true,
--      pin = true,
--      move = "72% 7%",
--      size = "(monitor_w*0.25) (monitor_h*0.25)",
--      keep_aspect_ratio = true,
--    })
--
-- 5. PREVENTING FOCUS STEALING ON STARTUP:
--    apply_window_rule({
--      name = "user-no-focus-slack",
--      match = { class = "^(Slack|slack)$" },
--      no_initial_focus = true,
--    })
--
-- =============================================================================
do
  local source = (debug.getinfo(1, "S") or {}).source or ""
  local source_path = source:match("^@(.+)$")
  local source_dir = source_path and source_path:match("^(.*)/[^/]+$") or nil
  local home = os.getenv("HOME") or ""
  local candidate_paths = {
    source_dir and (source_dir .. "/../lua/user_window_rules_helper.lua") or nil,
    home ~= "" and (home .. "/.config/hypr/lua/user_window_rules_helper.lua") or nil,
    home ~= "" and (home .. "/.config/hypr/user_window_rules_helper.lua") or nil,
  }

  local tried_paths = {}
  for _, helper_path in ipairs(candidate_paths) do
    if helper_path then
      table.insert(tried_paths, helper_path)
      local f = io.open(helper_path, "r")
      if f then
        f:close()
        local loaded_ok, loaded_helpers = pcall(dofile, helper_path)
        if loaded_ok and type(loaded_helpers) == "table" and loaded_helpers.apply_window_rule then
          user_window_rules_helper = loaded_helpers
          break
        end
      end
    end
  end

  if not user_window_rules_helper then
    error("Failed to load user_window_rules_helper.lua from: " .. table.concat(tried_paths, ", "))
  end
end

local apply_window_rule = user_window_rules_helper.apply_window_rule

-- Active personal rules migrated from the laptop WindowRules.conf. They load
-- after the vendor rules, so laptop-specific opacity, placement, and workspace
-- choices remain authoritative while newer vendor coverage is retained.
local function rule(name, match, actions)
  actions = actions or {}
  actions.name = "laptop-" .. name
  actions.match = match
  apply_window_rule(actions)
end

-- Placement and idle inhibition.
rule("center-audio", { class = "^(pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol)$" }, { center = true })
rule("center-whatsapp", { class = "^([Ww]hatsapp-for-linux)$" }, { center = true })
rule("center-ferdium", { class = "^([Ff]erdium)$" }, { center = true })
rule("center-cheat", { title = "^(KooL Quick Cheat Sheet)$" }, { center = true })
rule("center-thunar-progress", { class = "([Tt]hunar)", title = "(File Operation Progress)" }, { center = true })
rule("center-thunar-replace", { class = "([Tt]hunar)", title = "(Confirm to replace files)" }, { center = true })
rule("center-rog", { title = "^(ROG Control)$" }, { center = true })
rule("center-keybindings", { title = "^(Keybindings)$" }, { center = true })
rule("idle-class", { class = ".*" }, { idle_inhibit = "fullscreen" })
rule("idle-title", { title = ".*" }, { idle_inhibit = "fullscreen" })
rule("idle-fullscreen", { fullscreen = true }, { idle_inhibit = "fullscreen" })

-- Personal workspace routing.
rule("workspace-firefox", { class = "^(firefox.*)$" }, { workspace = "1" })
rule("workspace-terminal", { class = "^(Alacritty|kitty|kitty-dropterm)$" }, { workspace = "2" })
rule("workspace-virt-manager", { class = "^(virt-manager|.virt-manager-wrapped)$" }, { workspace = "6 silent" })
rule("workspace-audacious", { class = "^([Aa]udacious)$" }, { workspace = "9 silent" })
rule("workspace-xppen", { class = "^([Pp]en[Tt]ablet|xppentablet)$" }, {
  float = true,
  no_initial_focus = true,
  workspace = "special:xppen silent",
})

-- Floating utilities and dialogs.
local float_classes = {
  { "polkit", "^(org.kde.polkit-kde-authentication-agent-1)$" },
  { "zoom-onedriver", "([Zz]oom|onedriver|onedriver-launcher)" },
  { "portal", "(xdg-desktop-portal-gtk)" },
  { "rofi", "^([Rr]ofi)$" },
  { "image-viewer", "^(eog|org.gnome.Loupe)$" },
  { "audio", "^(pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol)$" },
  { "appearance", "^(nwg-look|qt5ct|qt6ct)$" },
  { "clapper", "^(com.github.rafostar.Clapper)$" },
  { "network", "^(nm-applet|nm-connection-editor|blueman-manager)$" },
  { "system-monitor", "^(gnome-system-monitor|org.gnome.SystemMonitor|io.missioncenter.MissionCenter)$" },
  { "yad", "^([Yy]ad)$" },
  { "hotspot", "^(wihotspot(-gui)?)$" },
  { "evince", "^(evince)$" },
  { "archive", "^(file-roller|org.gnome.FileRoller)$" },
  { "baobab", "^([Bb]aobab|org.gnome.[Bb]aobab)$" },
  { "qalculate", "^([Qq]alculate-gtk)$" },
  { "ferdium", "^([Ff]erdium)$" },
}
for _, item in ipairs(float_classes) do
  rule("float-" .. item[1], { class = item[2] }, { float = true })
end
rule("float-ninjabrainbot", { title = "^Ninjabrain Bot ?$" }, { float = true })
-- This was an intentional repository change: mpv must tile. Only Clapper is
-- floated; the newer desktop vendor rule floated both applications.
rule("tile-mpv", { class = "^([Mm]pv)$" }, { float = false })
rule("float-thunar-progress", { class = "([Tt]hunar)", title = "(File Operation Progress)" }, { float = true })
rule("float-thunar-replace", { class = "([Tt]hunar)", title = "(Confirm to replace files)" }, { float = true })
rule("float-calculator", { class = "(org.gnome.Calculator)", title = "(Calculator)" }, { float = true })
rule("float-add-folder", { class = "(codium|codium-url-handler|VSCodium|code-oss|electron)", title = "(Add Folder to Workspace)" }, { float = true })
rule("float-kvantum", { title = "(Kvantum Manager)" }, { float = true })
rule("float-steam-settings", { class = "^([Ss]team)$", title = "^([Ss]team [Ss]ettings)$" }, { float = true })
rule("float-cheat", { title = "^(KooL Quick Cheat Sheet)$" }, { float = true })
rule("float-pip", { title = "^[Pp]icture-in-[Pp]icture$" }, { float = true })
rule("float-rog", { title = "^(ROG Control)$" }, { float = true })
rule("float-hyprgui", { title = "^(hyprgui)$" }, { float = true })

-- Laptop opacity choices. These intentionally override the newer tag-wide
-- vendor defaults because transparency was part of the personal setup.
local opacity_classes = {
  { "rofi", "^([Rr]ofi)$", "0.9 0.6" },
  { "brave", "^(Brave-browser(-beta|-dev)?)$", "0.9 0.7" },
  { "firefox", "^([Ff]irefox|org.mozilla.firefox|[Ff]irefox-esr)$", "0.9 0.7" },
  { "zen", "^(zen-alpha)$", "0.9 0.7" },
  { "thorium-cachy", "^([Tt]horium-browser|[Cc]achy-browser)$", "0.9 0.6" },
  { "edge", "^([Mm]icrosoft-edge(-stable|-beta|-dev|-unstable)?)$", "0.9 0.8" },
  { "chrome", "^(google-chrome(-beta|-dev|-unstable)?)$", "0.9 0.8" },
  { "chrome-pwa", "^(chrome-.+-Default)$", "0.94 0.86" },
  { "file-manager", "^([Tt]hunar|org.gnome.Nautilus)$", "0.9 0.8" },
  { "pcmanfm", "^(pcmanfm-qt)$", "0.8 0.6" },
  { "editor", "^(gedit|org.gnome.TextEditor|mousepad)$", "0.8 0.7" },
  { "deluge", "^(deluge)$", "0.9 0.8" },
  { "terminal", "^(Alacritty|kitty|kitty-dropterm)$", "0.8 0.7" },
  { "vscodium", "^(VSCodium|codium-url-handler|code-oss)$", "0.9 0.7" },
  { "appearance", "^(nwg-look|qt5ct|qt6ct|[Yy]ad)$", "0.9 0.8" },
  { "obs", "^(com.obsproject.Studio)$", "0.9 0.7" },
  { "audacious", "^([Aa]udacious)$", "0.9 0.7" },
  { "vscode", "^(VSCode|code-url-handler)$", "0.9 0.8" },
  { "jetbrains", "^(jetbrains-.+)$", "0.9 0.8" },
  { "discord", "^([Dd]iscord|[Vv]esktop)$", "0.94 0.86" },
  { "telegram", "^(org.telegram.desktop|io.github.tdesktop_x64.TDesktop)$", "0.9 0.8" },
  { "element", "^(im.riot.Riot)$", "0.9 0.8" },
  { "viewer", "^(gnome-disks|evince|wihotspot(-gui)?|org.gnome.baobab)$", "0.94 0.86" },
  { "archive", "^(file-roller|org.gnome.FileRoller)$", "0.9 0.8" },
  { "warp", "^(app.drey.Warp)$", "0.8 0.7" },
  { "seahorse", "^(seahorse)$", "0.9 0.8" },
  { "system-monitor", "^(gnome-system-monitor|org.gnome.SystemMonitor|io.missioncenter.MissionCenter)$", "0.82 0.75" },
  { "portal", "^(xdg-desktop-portal-gtk)$", "0.9 0.8" },
  { "whatsapp", "^([Ww]hatsapp-for-linux)$", "0.9 0.7" },
  { "ferdium", "^([Ff]erdium)$", "0.9 0.7" },
}
for _, item in ipairs(opacity_classes) do
  rule("opacity-" .. item[1], { class = item[2] }, { opacity = item[3] })
end
rule("opacity-kvantum", { title = "(Kvantum Manager)" }, { opacity = "0.9 0.8" })

-- Sizes and picture-in-picture behavior.
rule("size-cheat", { title = "^(KooL Quick Cheat Sheet)$" }, { size = "65% 90%" })
rule("size-system-monitor", { class = "^(gnome-system-monitor|org.gnome.SystemMonitor|io.missioncenter.MissionCenter)$" }, { size = "70% 70%" })
rule("size-portal", { class = "^(xdg-desktop-portal-gtk)$" }, { size = "70% 70%" })
rule("size-kvantum", { title = "(Kvantum Manager)" }, { size = "60% 70%" })
rule("size-qt6ct", { class = "^(qt6ct)$" }, { size = "60% 70%" })
rule("size-viewer", { class = "^(evince|wihotspot(-gui)?)$" }, { size = "70% 70%" })
rule("size-archive", { class = "^(file-roller|org.gnome.FileRoller)$" }, { size = "60% 70%" })
rule("size-whatsapp", { class = "^([Ww]hatsapp-for-linux)$" }, { size = "60% 70%" })
rule("size-ferdium", { class = "^([Ff]erdium)$" }, { size = "60% 70%" })
rule("size-rog", { title = "^(ROG Control)$" }, { size = "60% 70%" })
rule("size-hyprgui", { title = "^(hyprgui)$" }, { size = "60% 70%" })
rule("sddm-background", { title = "^(SDDM Background)$" }, { float = true, center = true, size = "16% 12%" })
rule("pip", { title = "^[Pp]icture-in-[Pp]icture$" }, {
  float = true,
  move = "72% 7%",
  opacity = "0.95 0.75",
  pin = true,
  keep_aspect_ratio = true,
})

-- Named app workspaces used by the personal startup and keybinds.
rule("calendar", { class = "^(org.gnome.Calendar)$" }, { float = false, workspace = "name:calendar silent" })
rule("discord", { class = "^([Dd]iscord|[Dd]iscord-canary|[Ww]ebcord|[Vv]esktop|com.discordapp.Discord|dev.vencord.Vesktop)$" }, { float = false, workspace = "name:discord silent" })
rule("social", { class = "^(social-msgs)$" }, { float = false, workspace = "name:social silent" })

-- Games identified by Steam/Proton/Gamescope are tagged in lua/window_rules.lua.
-- Also tag clients that declare game content themselves, which covers some
-- native Wayland games and launchers outside Steam.
-- The vendor Steam rule is over-escaped and does not match steam_app_<id>, so
-- keep a correctly escaped user rule here until that generated rule is fixed.
rule("tag-steam-game", { class = "^(steam_app_[0-9]+)$" }, { tag = "+games" })
rule("tag-team-fortress-2", { class = "^(tf_linux64)$" }, { tag = "+games" })
rule("tag-osu-lazer", { class = "^(osu!)$" }, { tag = "+games" })
rule("tag-waywall", { class = "^(waywall)$" }, { tag = "+games" })
rule("tag-game-content", { content = "game" }, { tag = "+games" })

-- Placement is intentionally not silent: launching a game takes you to its
-- dedicated workspace. This is a static open-time rule, so refocusing a game
-- does not repeatedly move or re-fullscreen it.
rule("game-workspace-fullscreen", { tag = "games" }, {
  workspace = "name:game",
  fullscreen = true,
})
