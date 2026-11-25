# Stow profiles

This repository keeps the two Hyprland machines independently while sharing
the rest of the dotfiles:

| Machine | Hyprland package | Contents |
| --- | --- | --- |
| Laptop | `hypr` | Original Hyprlang/KoolDots v2.3.15 laptop snapshot |
| Desktop | `hypr-desktop` | Current Hyprland 0.57 Lua/KoolDots v2.3.28.3 setup |

All other packages are shared. `stow-profile` is the entry point; it does not
install software or clone Neovim.

Preview without changing anything:

```sh
./stow-profile --check desktop
./stow-profile --check laptop
```

If the other Hyprland profile is currently active, the check validates the
requested package set against an empty temporary target and reports the planned
profile switch. The real switch happens only with `--apply`.

Apply the appropriate machine profile:

```sh
./stow-profile --apply desktop
# or, on the laptop
./stow-profile --apply laptop
```

The shared package list is defined once near the top of `stow-profile`. The
selected Hyprland package is added to it at runtime, so the two Hypr packages
are never stowed together.

## Keeping the desktop Hyprland setup current

After Stow is applied, `~/.config/hypr` is a symlink into
`hypr-desktop/.config/hypr`. Changes made by Hyprland tools, KoolDots scripts,
or direct edits therefore land in this repository immediately. Review them
normally with:

```sh
git status --short
git diff -- hypr-desktop
```

Commit intentional changes and discard generated state selectively. Do not run
`stow --adopt` across both Hyprland packages: it can copy one machine's state
into the other profile.

The generated files named `.wallpaper_current` and `.wallpaper_modified` remain
ignored. They are runtime wallpaper cache images, not required configuration,
and the desktop scripts recreate them when a wallpaper is selected.

The desktop's reverse scrolling is tracked in
`hypr-desktop/.config/hypr/UserConfigs/user_settings.lua` for both mouse and
touchpad.

## Laptop preferences on the desktop profile

The desktop package keeps the newer Hyprland 0.57 Lua implementation, while
the personal choices from the laptop package are applied last from
`hypr-desktop/.config/hypr/UserConfigs/`. This is deliberate: files under
`configs/` and `lua/` are the desktop/vendor implementation; files under
`UserConfigs/` are the portable personal layer.

The migrated personal layer includes:

- editor, terminal, file manager, calendar, search engine, cursor, toolkit,
  scaling, and Wayland environment defaults;
- keyboard, mouse, touchpad, scrolling, gestures, layouts, workspace cycling,
  XWayland, cursor, and scanout preferences;
- the laptop animation curves, gaps, borders, opacity, blur, shadow, and Wallust
  colors;
- the complete active personal keymap, including the named `calendar` and
  `social` workspaces, plus the effective laptop base keymap (`ALT+Tab` previous
  workspace, `SUPER+L/N/S`, Tab workspace/group actions, H/J/K/L navigation,
  and both screenshot binding layers);
- personal startup apps and Firefox's `Social` profile;
- window placement, floating, opacity, sizing, picture-in-picture, named
  workspace, and Rofi layer rules;
- the laptop-selected Waybar layout and style. Both Hyprland and direct Waybar
  launches resolve to the shared `waybar` package, so there is only one Waybar
  selection to maintain.

Compatibility translations retained on the desktop:

- CapsLock-to-Control and the desktop's Alt/Super hardware correction are
  combined as `ctrl:nocaps,altwin:swap_alt_win`.
- Deprecated `dwindle:special_scale_factor` is represented by the supported
  special-workspace rule in `lua/workspaces.lua`.
- Removed `dwindle:pseudotile` remains available as the per-window `SUPER+P`
  action; removed `apply_sens_to_raw` is represented by `input:sensitivity`.
- The old blocking cursor-zoom, all-float, opacity, dropdown-terminal,
  clipboard, wallpaper, Waybar, and idle commands use their current desktop
  scripts or in-process Lua equivalents.
- The laptop's animation speed `180` is clamped to Hyprland 0.57's supported
  maximum of `100`.
- Repository-specific changes made after the laptop snapshot was first added
  are preserved too: screenshot filenames use sortable `YYYY-MM-DD` timestamps,
  and mpv tiles while Clapper floats.

The old base keybind file contains one internal conflict: `ALT+Print` was both
active-window capture and, later through `Laptops.conf`, a ten-second delayed
capture. The desktop profile resolves it in favor of the personal/later laptop
mapping (`ALT+Print` = ten-second delay); active-window capture remains available
on `ALT+F6`.

Machine-specific exclusions are intentionally narrow. The ASUS touchpad device
name, lid/internal-panel monitor assumptions, and BAT0 notification loop stay
laptop-only. The desktop has no battery, and its monitor layout continues to be
owned by `display-layouts.json` plus `UserConfigs/monitors.lua`. The old
Hyprlock/Hypridle files were vendor defaults rather than personal overrides, so
the desktop retains the newer lock/idle implementation (including the
non-blocking suspend fix).

## Switching profiles on one machine

Running `--apply` for the other profile removes the previous profile's Stow
links before creating the selected ones. It never deletes a real, unmanaged
`~/.config/hypr` directory; Stow will stop with a conflict in that case.
