#!/usr/bin/env bash

set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
nvim_dir=${XDG_CONFIG_HOME:-$HOME/.config}/nvim

echo "=== Dotfiles bootstrap ==="

echo "-> Linking this branch's dotfiles..."
"$repo_dir/stow-profile" --apply

echo "-> Checking Neovim configuration..."
if [[ ! -e $nvim_dir && ! -L $nvim_dir ]]; then
    echo "Cloning Neovim repository..."
    git clone git@github.com:yakultbottle/nvim-config.git "$nvim_dir"
else
    echo "Neovim configuration already exists; leaving it unchanged."
fi

echo "=== Setup Complete! ==="
