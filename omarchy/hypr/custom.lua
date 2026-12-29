-- Hyprland overrides: loaded last, so these win over Omarchy's defaults
-- Needs the hyprland.lua line from mise.omarchy.toml

-- Monitors ---------------------------------------------------------------------

hl.monitor({ output = "DP-1", mode = "5120x2160@120", position = "auto", scale = 2, vrr = 1 })

-- Input ------------------------------------------------------------------------

hl.config({
	input = {
		accel_profile = "flat",
		natural_scroll = true,
	},
})

-- Bindings and layout ----------------------------------------------------------
require("hypr.keybinds")

-- Window rules -----------------------------------------------------------------
-- o.window("qemu", { workspace = "5" })
