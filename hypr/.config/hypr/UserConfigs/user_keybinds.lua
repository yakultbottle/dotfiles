-- User keybind overrides.
-- Add, override, or rebind keybinds here.
--
-- =============================================================================
-- KEYBIND RULES & SYNTAX
-- =============================================================================
-- • bind("MODS", "KEY", action, [options])
-- • unbind("MODS", "KEY")
--
-- Supported modifiers:
--   "SUPER", "SHIFT", "CTRL", "ALT", or combinations like "SUPER SHIFT", "SUPER ALT"
--
-- Actions:
--   • exec_cmd("command")       -> launches a terminal command or script
--   • dispatch("dispatcher", [arg]) -> triggers a Hyprland dispatcher (e.g. killactive, togglefloating)
--
-- =============================================================================
-- EXAMPLES
-- =============================================================================
--
-- NOTE ON LUA REBINDS:
--   Yes — same rule as Hyprlang applies in practice: if a key combo is already bound,
--   unbind("MODS", "KEY") first, then bind(...) it to the new action.
--   This keeps behavior explicit and avoids duplicate/conflicting binds.
--
-- 1. ADDING A BRAND NEW KEYBIND (combo not used by default):
--    bind("SUPER", "Z", exec_cmd("ghostty"), { description = "Launch Ghostty" })
--    bind("SUPER SHIFT", "V", exec_cmd("pavucontrol"), { description = "Audio Control" })
--    bind("SUPER", "X", dispatch("killactive"), { description = "Close active window" })
--
-- 2. OVERRIDING AN EXISTING COMBO WITH A DIFFERENT APP/COMMAND:
--    -- To replace what SUPER+Return opens (default: kitty):
--    unbind("SUPER", "Return")
--    bind("SUPER", "Return", exec_cmd("ghostty"), { description = "Launch Ghostty" })
--
-- 3. REBINDING / MOVING AN ACTION TO A NEW KEY COMBINATION:
--    -- Example: Move File Manager from SUPER+E to SUPER+F, and use SUPER+E for Emacs:
--    unbind("SUPER", "E")       -- unbind default file manager from SUPER+E
--    unbind("SUPER", "F")       -- unbind whatever SUPER+F was doing (default: fake fullscreen)
--    bind("SUPER", "F", exec_cmd("$HOME/.config/hypr/scripts/LaunchFileManager.sh '$files' '$term'"), { description = "File manager" })
--    bind("SUPER", "E", exec_cmd("emacsclient -c -a 'emacs'"), { description = "Launch Emacs" })
--
-- 4. REBINDING COMPOSITOR DISPATCHERS (e.g. workspace, fullscreen, floating):
--    unbind("SUPER", "Q")
--    bind("SUPER", "Q", dispatch("killactive"), { description = "Close active window" })
--    unbind("SUPER", "F") -- default fakefullscreen
--    bind("SUPER SHIFT", "F", dispatch("fullscreen", "0"), { description = "Toggle fullscreen" })
--    bind("SUPER ALT", "W", dispatch("workspace", "special:scratchpad"), { description = "Toggle scratchpad" })
--
-- 5. BIND OPTIONS (locked, repeating):
--    -- locked = true     -> runs even when lockscreen is active (e.g. media keys)
--    -- repeating = true  -> repeats when key is held down (e.g. volume / brightness)
--    bind("CTRL ALT", "bracketright", exec_cmd("$HOME/.config/hypr/scripts/Brightness.sh --inc"), { description = "Brightness up", repeating = true })
--    bind("", "XF86AudioMute", exec_cmd("$HOME/.config/hypr/scripts/Volume.sh --toggle"), { description = "Mute audio", locked = true })
--
-- =============================================================================
local user_keybinds_helper = nil
local submap_helper = nil
do
  local source = (debug.getinfo(1, "S") or {}).source or ""
  local source_path = source:match("^@(.+)$")
  local source_dir = source_path and source_path:match("^(.*)/[^/]+$") or nil
  local home = os.getenv("HOME") or ""

  -- Load a helper module from the first candidate path that defines what we
  -- expect. Each helper is loaded exactly once, so a local copy always wins
  -- over the shipped template and no module is executed twice.
  local function load_helper(file_name, validate)
    local candidate_paths = {
      source_dir and (source_dir .. "/../lua/" .. file_name) or nil,
      home ~= "" and (home .. "/.config/hypr/lua/" .. file_name) or nil,
      home ~= "" and (home .. "/.config/hypr/" .. file_name) or nil,
    }

    local tried_paths = {}
    for _, helper_path in ipairs(candidate_paths) do
      if helper_path then
        table.insert(tried_paths, helper_path)
        local f = io.open(helper_path, "r")
        if f then
          f:close()
          local loaded_ok, loaded_helpers = pcall(dofile, helper_path)
          if loaded_ok and type(loaded_helpers) == "table" and validate(loaded_helpers) then
            return loaded_helpers
          end
        end
      end
    end

    return nil, tried_paths
  end

  local tried_paths
  user_keybinds_helper, tried_paths = load_helper("user_keybinds_helper.lua", function(helpers)
    return helpers.bind ~= nil
  end)
  if not user_keybinds_helper then
    error("Failed to load user_keybinds_helper.lua from: " .. table.concat(tried_paths or {}, ", "))
  end

  -- submap_helper is optional: a missing or broken file must not take down all
  -- user keybinds, so it degrades to a warning and the keybinds below still load.
  submap_helper = load_helper("submap_helper.lua", function(helpers)
    return helpers.submap ~= nil
  end)
end

local exec_cmd = user_keybinds_helper.exec_cmd
local dispatch = user_keybinds_helper.dispatch
local bind = user_keybinds_helper.bind
local unbind = user_keybinds_helper.unbind
local submap = submap_helper and submap_helper.submap or nil
if not submap then
  print("[WARN] submap_helper.lua was not found; the submap.* helpers are unavailable. "
    .. "Copy config/hypr/lua/submap_helper.lua to ~/.config/hypr/lua/ to enable them.")
end

-- =============================================================================
-- DISPLAY LAYOUTS
-- =============================================================================
-- SUPER+ALT+D opens the layout menu for the monitor set in front of you.
-- SUPER+ALT+W applies a layout named Work directly, which is also the fallback
-- for when rofi will not start. Both combos were free: SUPER+ALT+H and
-- SUPER+ALT+P are taken by "horizontal scroll right" and the KB-passthrough
-- submap.
bind(
  "SUPER ALT",
  "D",
  exec_cmd("$HOME/.config/hypr/scripts/DisplayProfileMenu.sh"),
  { description = "Display layouts: menu for this monitor set" }
)
bind(
  "SUPER ALT",
  "W",
  -- A bare layout name is the controller's "apply this layout" verb, passed
  -- after -- so a name that looks like an option stays data. Create a layout
  -- called Work (menu -> Edit parameters) and this key applies it.
  exec_cmd("$HOME/.config/hypr/scripts/DisplayProfile.sh -- Work"),
  { description = "Display layouts: apply the layout named Work" }
)

-- =============================================================================
-- LAPTOP PERSONAL KEYMAP
-- =============================================================================
-- These are the active bindings from the laptop UserKeybinds.conf. Every
-- conflicting vendor bind is removed first so the personal mapping wins
-- deterministically on the desktop profile too.
local function rebind(mods, key, action, description, options)
  unbind(mods, key)
  options = options or {}
  options.description = description
  bind(mods, key, action, options)
end

-- Direct workspace keys should act on the monitor that currently has focus.
-- If the requested workspace is visible on the other monitor, Hyprland swaps
-- the two monitors' active workspaces instead of moving focus across screens.
local function focus_workspace_here(workspace)
  return function()
    hl.dispatch(hl.dsp.focus({
      workspace = workspace,
      on_current_monitor = true,
    }))
  end
end

rebind("CTRL", "SPACE", exec_cmd("pkill rofi || true && rofi -show drun -modi drun,filebrowser,run,window"), "app launcher")
rebind("SUPER", "B", exec_cmd('xdg-open "https://"'), "open default browser")
rebind("SUPER", "A", exec_cmd("pkill rofi || true && ags -t 'overview'"), "AGS desktop overview")
rebind("CTRL ALT", "T", exec_cmd("$term"), "open terminal")
rebind("SUPER", "E", exec_cmd("$files"), "file manager")

rebind("SUPER", "C", focus_workspace_here("name:calendar"), "calendar workspace on focused monitor")
rebind("SUPER", "D", focus_workspace_here("name:discord"), "Discord workspace on focused monitor")
rebind("SUPER", "M", focus_workspace_here("name:social"), "social workspace on focused monitor")
rebind("SUPER SHIFT", "C", dispatch("movetoworkspace", "name:calendar"), "move window to calendar workspace")
rebind("SUPER SHIFT", "D", dispatch("movetoworkspace", "name:discord"), "move window to Discord workspace")
rebind("SUPER SHIFT", "M", dispatch("movetoworkspace", "name:social"), "move window to social workspace")

-- Keep numbered workspace selection monitor-local too. The physical keycodes
-- 10 through 19 are the top-row keys 1 through 0.
for workspace = 1, 10 do
  rebind(
    "SUPER",
    "code:" .. tostring(workspace + 9),
    focus_workspace_here(workspace),
    "workspace " .. tostring(workspace) .. " on focused monitor"
  )
end

rebind("SUPER", "H", exec_cmd("$HOME/.config/hypr/scripts/KeyHints.sh"), "help / cheat sheet")
rebind("SUPER ALT", "R", exec_cmd("$HOME/.config/hypr/scripts/Refresh.sh"), "refresh Waybar and menus")
rebind("SUPER ALT", "E", exec_cmd("$HOME/.config/hypr/scripts/RofiEmoji.sh"), "emoji menu")
rebind("SUPER ALT", "O", exec_cmd("$HOME/.config/hypr/scripts/ChangeBlur.sh"), "toggle blur")
rebind("SUPER ALT", "V", exec_cmd("$HOME/.config/hypr/scripts/ClipManager.sh"), "clipboard manager")
rebind("SUPER CTRL", "R", exec_cmd("$HOME/.config/hypr/scripts/RofiThemeSelector.sh"), "Rofi theme selector")
rebind("SUPER CTRL SHIFT", "R", exec_cmd("pkill rofi || true && $HOME/.config/hypr/scripts/RofiThemeSelector-modified.sh"), "modified Rofi theme selector")

rebind("SUPER SHIFT", "F", dispatch("fullscreen", ""), "fullscreen")
rebind("SUPER CTRL", "F", dispatch("fullscreen", "1"), "fake fullscreen / maximize")
rebind("SUPER", "SPACE", dispatch("togglefloating", ""), "float current window")
rebind("SUPER ALT", "SPACE", exec_cmd("$HOME/.config/hypr/scripts/Float-all-Windows.sh"), "float all windows")
rebind("SUPER SHIFT", "Return", exec_cmd("$HOME/.config/hypr/scripts/Dropterminal.sh kitty"), "dropdown terminal")

rebind("SUPER CTRL ALT", "B", exec_cmd("pkill -SIGUSR1 waybar"), "toggle Waybar")
rebind("SUPER CTRL", "B", exec_cmd("$HOME/.config/hypr/scripts/WaybarStyles.sh"), "Waybar styles menu")
rebind("SUPER ALT", "B", exec_cmd("$HOME/.config/hypr/scripts/WaybarLayout.sh"), "Waybar layout menu")

rebind("SUPER", "W", exec_cmd("$HOME/.config/hypr/scripts/WallpaperSelect.sh"), "select wallpaper")
rebind("SUPER SHIFT", "W", exec_cmd("$HOME/.config/hypr/scripts/WallpaperEffects.sh"), "wallpaper effects")
rebind("CTRL ALT", "W", exec_cmd("$HOME/.config/hypr/scripts/WallpaperRandom.sh"), "random wallpaper")
rebind("SUPER CTRL", "O", exec_cmd("$HOME/.config/hypr/scripts/ToggleOpacity.sh"), "toggle active window opacity")
rebind("SUPER SHIFT", "K", exec_cmd("$HOME/.config/hypr/scripts/KeyBinds.sh"), "search keybinds")
rebind("SUPER SHIFT", "A", exec_cmd("$HOME/.config/hypr/scripts/Animations.sh"), "animations menu")
rebind("SUPER SHIFT", "O", exec_cmd("$HOME/.config/hypr/scripts/ZshChangeTheme.sh"), "change shell theme")
rebind("SUPER ALT", "C", exec_cmd("$HOME/.config/hypr/UserScripts/RofiCalc.sh"), "calculator")

-- =============================================================================
-- LAPTOP BASE KEYMAP OVERRIDES
-- =============================================================================
-- These active choices lived in configs/Keybinds.conf and Laptops.conf rather
-- than UserKeybinds.conf. They are still part of the laptop's effective setup,
-- so restore every chord where the newer desktop defaults changed behavior.
rebind("SUPER", "L", exec_cmd("$HOME/.config/hypr/scripts/LockScreen.sh"), "lock screen")
rebind("SUPER", "N", exec_cmd("swaync-client -t -sw"), "notification panel")
rebind("SUPER", "S", exec_cmd("systemctl suspend"), "suspend", { locked = true })

-- Laptop Alt+Tab means "return to the previously focused workspace". The
-- desktop vendor config had two window-cycle actions on this same chord.
rebind("ALT", "Tab", dispatch("workspace", "previous"), "previous workspace")
rebind("SUPER", "Tab", dispatch("workspace", "m+1"), "next workspace")
rebind("SUPER SHIFT", "Tab", dispatch("workspace", "m-1"), "previous workspace")
-- Use physical Ctrl keysyms rather than the generic Control modifier. CapsLock
-- supplies that modifier too, but retains its own keysym via caps:ctrl_modifier,
-- so CapsLock+Left/Right remains application-level Ctrl+Left/Right.
hl.bind("Control_L + Left", dispatch("workspace", "m-1"), { description = "previous workspace" })
hl.bind("Control_L + Right", dispatch("workspace", "m+1"), { description = "next workspace" })
hl.bind("Control_R + Left", dispatch("workspace", "m-1"), { description = "previous workspace" })
hl.bind("Control_R + Right", dispatch("workspace", "m+1"), { description = "next workspace" })
unbind("SUPER CTRL", "Tab")
bind("SUPER CTRL", "Tab", hl.dsp.group.next(), { description = "change active window in group" })

-- H/J/K/L navigation, window movement and resizing.
rebind("CTRL ALT", "H", dispatch("movewindow", "l"), "move window left")
rebind("CTRL ALT", "L", dispatch("movewindow", "r"), "move window right")
rebind("CTRL ALT", "K", dispatch("movewindow", "u"), "move window up")
rebind("CTRL ALT", "J", dispatch("movewindow", "d"), "move window down")
rebind("SHIFT ALT", "H", dispatch("resizeactive", "-50 0"), "resize left (-50)", { repeating = true })
rebind("SHIFT ALT", "L", dispatch("resizeactive", "50 0"), "resize right (+50)", { repeating = true })
rebind("SHIFT ALT", "K", dispatch("resizeactive", "0 -50"), "resize up (-50)", { repeating = true })
rebind("SHIFT ALT", "J", dispatch("resizeactive", "0 50"), "resize down (+50)", { repeating = true })
rebind("ALT", "H", dispatch("movefocus", "l"), "focus left")
rebind("ALT", "L", dispatch("movefocus", "r"), "focus right")
rebind("ALT", "K", dispatch("movefocus", "u"), "focus up")
rebind("ALT", "J", dispatch("movefocus", "d"), "focus down")

-- Retire the vendor arrow-key variants now that H/J/K/L owns these actions.
for _, mods in ipairs({ "SUPER CTRL", "SUPER SHIFT", "SUPER ALT" }) do
  for _, key in ipairs({ "left", "right", "up", "down" }) do
    unbind(mods, key)
  end
end

-- Swap the active workspaces shown on a dual-monitor setup without relying on
-- output names, which can change between laptop and docked layouts.
local function swap_monitor_workspaces()
  local monitors = hl.get_monitors()
  if #monitors ~= 2 then
    if hl.notification and hl.notification.create then
      hl.notification.create({ text = "Workspace swap needs exactly two monitors", timeout = 2000 })
    end
    return
  end

  hl.dispatch(hl.dsp.workspace.swap_monitors({
    monitor1 = monitors[1].name,
    monitor2 = monitors[2].name,
  }))
end

rebind("CTRL ALT", "SPACE", swap_monitor_workspaces, "swap monitor workspaces")

-- Moving a workspace transfers all of its windows to the adjacent monitor.
unbind("SUPER CTRL", "F9")
unbind("SUPER CTRL", "F10")
rebind("CTRL ALT", "F9", dispatch("movecurrentworkspacetomonitor", "l"), "move workspace to left monitor")
rebind("CTRL ALT", "F10", dispatch("movecurrentworkspacetomonitor", "r"), "move workspace to right monitor")

-- Laptop screenshot layout. Laptops.conf's ALT+Print (10-second delay) is the
-- personal mapping and therefore wins over the base file's conflicting
-- ALT+Print active-window mapping. Active-window capture remains on ALT+F6.
rebind("", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --now"), "screenshot now")
rebind("SHIFT", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --area"), "screenshot area")
rebind("CTRL", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --in5"), "screenshot in 5s")
rebind("ALT", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --in10"), "screenshot in 10s")
rebind("SUPER", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --area"), "screenshot area")
rebind("SUPER SHIFT", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --now"), "screenshot now")
rebind("SUPER CTRL", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --in5"), "screenshot in 5s")
rebind("SUPER CTRL SHIFT", "Print", exec_cmd("$HOME/.config/hypr/scripts/ScreenShot.sh --in10"), "screenshot in 10s")

-- =============================================================================
-- AUTOMATIC GAME INPUT MODE
-- =============================================================================
-- Windows tagged "games" by lua/window_rules.lua automatically enter a nearly
-- empty submap while focused. This keeps desktop shortcuts out of games without
-- leaving them disabled after Alt+Tab, a crash, or closing the game.
local game_input_submap = "Game KB"
local manual_game_input_window = nil
local manual_game_input_enabled = nil

local function window_has_tag(window, wanted)
  if not window then
    return false
  end

  local tags = window.tags
  local function matches(tag)
    -- Hyprland appends "*" when exposing a dynamic window-rule tag (for
    -- example, "games*"). The rule selector itself remains simply "games".
    return type(tag) == "string" and tag:gsub("%*$", "") == wanted
  end

  if type(tags) == "table" then
    for key, value in pairs(tags) do
      if matches(value) or (matches(key) and value ~= false) then
        return true
      end
    end
    return false
  end

  if type(tags) == "string" then
    for tag in tags:gmatch("[^,%s]+") do
      if matches(tag) then
        return true
      end
    end
  end

  return false
end

local function return_to_game()
  local workspace = hl.get_workspace and hl.get_workspace("game") or nil
  local windows = workspace and hl.get_windows and hl.get_windows({ workspace = workspace }) or {}

  for _, window in ipairs(windows) do
    if window.mapped and window_has_tag(window, "games") then
      hl.dispatch(hl.dsp.focus({ workspace = workspace }))
      return
    end
  end

  if hl.notification and hl.notification.create then
    hl.notification.create({ text = "No game running", timeout = 2000 })
  else
    print("[INFO] No game running")
  end
end

-- Replace the vendor window-group toggle. This binding only focuses an
-- existing game workspace after confirming that it still contains a tagged
-- game, so it cannot create an empty workspace after a game exits.
rebind("SUPER", "G", return_to_game, "return to game")

local function notify_game_input_mode(enabled, source)
  local state = enabled and "ON" or "OFF"
  local detail = enabled and "Desktop shortcuts disabled" or "Desktop shortcuts restored"
  if source == "manual" then
    detail = detail .. " (manual)"
  end

  if hl.notification and hl.notification.create then
    hl.notification.create({
      text = string.format("Game input mode %s\n%s", state, detail),
      timeout = 2000,
    })
  else
    print(string.format("[INFO] Game input mode %s: %s", state, detail))
  end
end

local function set_game_input_mode(enabled, source)
  local current_submap = hl.get_current_submap()
  local in_game_submap = current_submap == game_input_submap

  if enabled == in_game_submap then
    return
  end

  hl.dispatch(hl.dsp.submap(enabled and game_input_submap or "reset"))
  notify_game_input_mode(enabled, source)
end

local function active_window_address()
  local active_window = hl.get_active_window()
  return active_window and active_window.address or "<no-window>"
end

local function toggle_game_input_mode_manually()
  local enabled = hl.get_current_submap() ~= game_input_submap
  manual_game_input_window = active_window_address()
  manual_game_input_enabled = enabled
  set_game_input_mode(enabled, "manual")
end

rebind("SUPER SHIFT", "G", toggle_game_input_mode_manually, "toggle game input mode manually")

local function reconcile_game_input_mode()
  local active_window = hl.get_active_window()
  local active_address = active_window and active_window.address or "<no-window>"
  if manual_game_input_window ~= nil and manual_game_input_window ~= active_address then
    manual_game_input_window = nil
    manual_game_input_enabled = nil
  end

  local is_game = window_has_tag(active_window, "games")
  local should_enable = is_game
  if manual_game_input_window == active_address and manual_game_input_enabled ~= nil then
    should_enable = manual_game_input_enabled
  end

  local current_submap = hl.get_current_submap()
  local in_game_submap = current_submap == game_input_submap
  local in_default_submap = current_submap == nil or current_submap == "" or current_submap == "reset"

  if should_enable then
    if not in_game_submap and in_default_submap then
      set_game_input_mode(true, "automatic")
    end
    return
  end

  -- Never reset another manually selected submap. "Game KB" is exclusively
  -- managed here, so it is safe to clean up even after a config reload.
  if in_game_submap then
    set_game_input_mode(false, "automatic")
  end
end

hl.define_submap(game_input_submap, function()
  -- Keep the laptop's normal Alt+Tab behavior: return to the previously focused
  -- workspace. dont_inhibit keeps it available if a game grabs shortcuts.
  bind(
    "ALT",
    "Tab",
    dispatch("workspace", "previous"),
    { description = "leave game for previous workspace", dont_inhibit = true }
  )

  bind(
    "SUPER SHIFT",
    "G",
    toggle_game_input_mode_manually,
    { description = "toggle game input mode manually", dont_inhibit = true }
  )

  -- Deliberate escape hatch if game detection or focus tracking ever misbehaves.
  bind(
    "SUPER ALT",
    "P",
    toggle_game_input_mode_manually,
    { description = "exit automatic game input mode", dont_inhibit = true }
  )
end)

if hl and hl.on then
  hl.on("window.active", reconcile_game_input_mode)
  hl.on("window.open", reconcile_game_input_mode)
  hl.on("window.update_rules", reconcile_game_input_mode)
  hl.on("config.reloaded", reconcile_game_input_mode)
end

-- Reconcile immediately as well, since reloading the config while a game is
-- already focused may not produce a new window.active event.
reconcile_game_input_mode()
