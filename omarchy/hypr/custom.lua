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

-- Bindings ---------------------------------------------------------------------
-- o.bind("SUPER + SHIFT + R", "SSH", "foot -e ssh server")
-- o.rebind("SUPER + F", "File manager", { launch = "nautilus" })

-- Window rules -----------------------------------------------------------------
-- o.window("qemu", { workspace = "5" })
