#!/bin/bash
# Prints whether Omarchy allows idling, and the timeouts from shell.json.
# Prints null if that fails, which keeps the machine awake.

status=$(omarchy-shell idle status 2>/dev/null)
jq -c --argjson status "${status:-null}" '{
  enabled: ($status.enabled == true),
  displayOff: (.idle.displayOff // 0),
  suspend: (.idle.suspend // 0)
}' "$HOME/.config/omarchy/shell.json" 2>/dev/null || echo null
