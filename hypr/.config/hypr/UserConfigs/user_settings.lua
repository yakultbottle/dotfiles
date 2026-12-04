-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- Personal settings migrated from the laptop profile's UserSettings.conf.
-- Removed Hyprland options are translated to their 0.57 equivalents below.

hl.config({
  dwindle = {
    preserve_split = true,
  },
  master = {
    new_status = "master",
    new_on_top = true,
    mfact = 0.5,
  },
  general = {
    resize_on_border = true,
    layout = "dwindle",
  },
})

hl.config({
  input = {
    kb_layout = "us",
    kb_variant = "",
    kb_model = "",
    -- CapsLock still acts as Control, but retains the Caps_Lock keysym so
    -- compositor binds can distinguish it from physical Control_L/Control_R keys.
    -- The Varmilo is in Windows mode, so Alt and Super already match their
    -- physical keycaps and do not need an XKB swap.
    kb_options = "caps:ctrl_modifier",
    kb_rules = "",
    repeat_rate = 50,
    repeat_delay = 300,
    sensitivity = 0.0,
    accel_profile = "flat",
    natural_scroll = true,
    numlock_by_default = true,
    left_handed = false,
    follow_mouse = 1,
    float_switch_override_focus = false,
    touchpad = {
      disable_while_typing = true,
      natural_scroll = true,
      clickfinger_behavior = false,
      middle_button_emulation = true,
      tap_to_click = true,
      drag_lock = false,
    },
  },
})

hl.config({
  gestures = {
    workspace_swipe_distance = 400,
    workspace_swipe_invert = true,
    workspace_swipe_min_speed_to_force = 30,
    workspace_swipe_cancel_ratio = 0.5,
    workspace_swipe_create_new = true,
    workspace_swipe_forever = true,
  },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    mouse_move_enables_dpms = true,
    enable_swallow = false,
    focus_on_activate = false,
    swallow_regex = "^(kitty)$",
  },
  binds = {
    workspace_back_and_forth = true,
    allow_workspace_cycles = true,
    pass_mouse_when_bound = false,
  },
  xwayland = {
    force_zero_scaling = true,
  },
  render = {
    direct_scanout = 0,
  },
  cursor = {
    enable_hyprcursor = true,
    no_warps = false,
    warp_on_change_workspace = 2,
    warp_on_monitor_change = 2,
  },
})

-- `dwindle:pseudotile` and `general:apply_sens_to_raw` no longer exist in
-- Hyprland 0.57. Pseudotiling remains available per-window (SUPER+P), and
-- pointer sensitivity is now applied through input:sensitivity above. The old
-- `dwindle:special_scale_factor = 0.8` is deprecated; lua/workspaces.lua keeps
-- the same inset special-workspace behavior with the supported workspace rule.
