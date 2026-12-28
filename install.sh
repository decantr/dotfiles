#!/bin/sh
#
# Links mise.toml as the global mise config. Needs the repo cloned and mise installed.
#
# curl -fsSl "https://raw.githubusercontent.com/decantr/dotfiles/refs/heads/master/install.sh" | sh

set -e

# Check for Dotfiles repo
if [ ! -d ~/.local/src/dotfiles ]; then
	echo "!! No dotfiles"
	exit 1
fi

# Install Mise if not available
# @todo
if ! command -v mise >/dev/null 2>&1; then
	echo "!! No mise"
	exit 1
fi

# mise only finds the config from inside the repo
cd ~/.local/src/dotfiles
mise trust

# Remove existing Mise config, unless it's already ours
if [ -f ~/.config/mise/config.toml ] && ! [ ~/.config/mise/config.toml -ef mise.toml ]; then
	echo ":: Backing up existing \`mise.toml\`"

	mv ~/.config/mise/config.toml ~/.config/mise/config.toml."$(date +%Y%m%d-%H%M%S)"
fi

#
echo ":: Applying "

mise dotfiles apply ~/.config/mise/config.toml
