#!/bin/sh
#
# Enables the idle plugin. Runs after every `mise -E omarchy dot apply`

command -v omarchy >/dev/null 2>&1 || exit 0
[ -L "$HOME/.config/omarchy/plugins/decanter.idle" ] || exit 0

omarchy-shell shell rescanPlugins >/dev/null || exit 0
plugins=$(omarchy-plugin-list --json 2>/dev/null) || exit 0

# both are needed, decanter.idle only adds to omarchy.idle
for id in omarchy.idle decanter.idle; do
	printf '%s' "$plugins" | jq -e --arg id "$id" 'any(.[]; .id == $id and .enabled)' >/dev/null ||
		omarchy plugin enable "$id" >/dev/null
done
