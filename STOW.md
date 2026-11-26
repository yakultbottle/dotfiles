# Branch-based setup

Each machine has its own branch and keeps its active Hyprland configuration in
the normal `hypr` Stow package:

- `main` is the laptop setup.
- `desktop` is the desktop setup.

There is no machine/profile flag. Checking out the branch selects the complete
configuration for that machine.

## Fresh setup

Clone the repository, check out the branch for the machine, and run:

```sh
./install.sh
```

The installer resolves the repository from its own location, links every
package from the checked-out branch, and clones the Neovim configuration only
when it is missing. It is safe to run again: existing Stow links and an existing
Neovim configuration are left in place.

## Stow only

To manage links without the Neovim step:

```sh
./stow-profile --check
./stow-profile --apply
./stow-profile --unstow
```

`--check` is the default, so `./stow-profile` is a dry run. All actions use the
configuration in the current branch; no laptop or desktop argument is accepted.

## Desktop Hyprland configuration

On the `desktop` branch, `~/.config/hypr` links to `hypr/.config/hypr`. Changes
made by Hyprland tools, KoolDots scripts, or direct edits therefore land in this
repository immediately. Review them with:

```sh
git status --short
git diff -- hypr
```

The desktop package contains the current Hyprland Lua/KoolDots setup and the
personal settings migrated from the laptop. The laptop's original configuration
remains on `main` rather than being carried as a second Stow profile here.
