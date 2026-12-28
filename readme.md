# dotfiles

Config for various Linux and macOS machines, laid out relative to `~` and deployed with
[mise](https://mise.jdx.dev/dotfiles.html). Usage notes are at the top of each file.

## setup

Clone to `~/.local/src/dotfiles`, install mise, then run from the repo.

## single file install

```sh
curl -fsSL "https://raw.githubusercontent.com/decantr/dotfiles/refs/heads/master/scripts/get.sh" | sh
```

### macOS

Links the dotfiles and sets the dock, finder and keyboard preferences.

```sh
mise bootstrap --dry-run   # see what changes
mise bootstrap
```

### omarchy

Adds Hyprland overrides and an idle plugin on top of Omarchy's own config.

```sh
mise trust mise.omarchy.toml
mise -E omarchy dot apply ~/.config \
	~/.config/omarchy/plugins/decanter.idle \
	~/.config/omarchy/shell.json/idle
```

The first time, also run the lines at the top of `mise.omarchy.toml`.

## Overview

| path                | what                                               |
| ------------------- | -------------------------------------------------- |
| `mise.toml`         | what gets deployed, shared by every machine        |
| `mise.omarchy.toml` | extras for Omarchy machines, deploying `omarchy/`  |
| `scripts/`          | standalone scripts                                 |
| `scripts/get.sh`    | install single files without cloning               |

