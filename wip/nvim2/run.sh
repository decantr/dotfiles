#!/bin/sh

_info() {
	echo ":: $(date -u "+%F %T") : $1"
}

_error() {
	echo "!! $(date -u "+%F %T") : $1"
	exit 1
}

command -v nvim >/dev/null 2>&1 || _error "nvim not found in PATH"

config_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd) || _error "cannot resolve script directory"
app_name=$(basename -- "$config_dir")
link="${XDG_CONFIG_HOME:-$HOME/.config}/$app_name"

# NVIM_APPNAME only accepts a name below the config dir, so link this one in
# A worktree is a second copy, so the link follows whichever copy ran this script
if [ -L "$link" ]; then
	if [ "$(readlink -- "$link")" != "$config_dir" ]; then
		_info "relinking $link -> $config_dir"
		rm -- "$link" || _error "cannot replace $link"
		ln -s -- "$config_dir" "$link"
	fi
elif [ -e "$link" ]; then
	_error "$link exists and is not a symlink"
else
	_info "linking $link -> $config_dir"
	ln -s -- "$config_dir" "$link"
fi

exec env NVIM_APPNAME="$app_name" nvim "$@"
