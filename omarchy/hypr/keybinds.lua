-- Keybinds and layout. Loaded from custom.lua.
--
-- One modifier, Cmd (Super). Caps is Escape.
--
--   Cmd          macOS app shortcuts, and HJKL to move between windows
--   Cmd + Shift  move windows, open apps
--   Cmd + Ctrl   layout and system
--
-- Anything not set here is an Omarchy default.

-- Keyboard ---------------------------------------------------------------------

-- Keep this the same everywhere: changing it on the fly, for games say, makes
-- Hyprland forget held keys, and shortcuts get dropped.
hl.config({ input = { kb_layout = "gb", kb_variant = "mac", kb_options = "caps:escape" } })

-- Helpers ----------------------------------------------------------------------

-- Same approach as Omarchy's default/hypr/bindings/clipboard.lua
local function send(mods, key)
	return function()
		hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
		hl.timer(function()
			hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
		end, { timeout = 50, type = "oneshot" })
	end
end

local function in_terminal()
	local window = hl.get_active_window()
	return window ~= nil and o.has_tag(window, "terminal")
end

local function run(action)
	if type(action) == "function" then
		action()
	elseif action then
		hl.dispatch(action)
	end
end

-- terminal = nil does nothing there: Ctrl + Z, S and friends mean other things
local function app_key(keys, description, app, terminal)
	o.rebind(keys, description, function()
		if in_terminal() then
			run(terminal)
		else
			run(app)
		end
	end)
end

-- The same keys everywhere, terminals included
local function key(keys, description, mods, name)
	o.rebind(keys, description, send(mods, name), { repeating = true })
end

-- Layout -----------------------------------------------------------------------

hl.config({
	general = { layout = "master" },
	master = { mfact = 0.55, orientation = "left", new_status = "master", new_on_top = true },
})

local function layout()
	local workspace = hl.get_active_workspace()
	return workspace and workspace.tiled_layout
end

-- Cycle this workspace: master, scrolling, floating. Omarchy's switcher doesn't
-- know master, so going back is done here: forget the saved layout and the
-- workspace follows the default again.
local layouts_dir = require("default.hypr.paths").state_home .. "/omarchy/workspace-layouts/"

local function saved_layout(id)
	local file = io.open(layouts_dir .. id .. ".lua", "r")
	if not file then
		return nil
	end
	local mode = file:read("*a"):match('mode = "(%a+)"')
	file:close()
	return mode
end

local function cycle_layout()
	local workspace = hl.get_active_workspace()
	local id = workspace and tonumber(workspace.id)
	if not id or id < 1 then
		return
	end

	local saved = saved_layout(id)
	if not saved then
		hl.exec_cmd("omarchy-hyprland-workspace-layout-toggle scrolling")
	elseif saved == "scrolling" then
		hl.exec_cmd("omarchy-hyprland-workspace-layout-toggle floating")
	else
		os.remove(layouts_dir .. id .. ".lua")
		o.workspace_mode({ workspace = id, mode = "master" })
		hl.exec_cmd("omarchy-shell -q omarchy.workspaces refresh; omarchy-shell -q omarchy.dock refresh")
	end
end

-- Some keys do one thing in the master layout and another in scrolling
local function by_layout(master, scrolling)
	return function()
		run(layout() == "scrolling" and scrolling or master)
	end
end

local msg = hl.dsp.layout

-- Windows ----------------------------------------------------------------------

for name, to in pairs({ H = { "l", "left" }, J = { "d", "down" }, K = { "u", "up" }, L = { "r", "right" } }) do
	o.rebind("SUPER + " .. name, "Focus window " .. to[2], hl.dsp.focus({ direction = to[1] }), { repeating = true })
	o.rebind("SUPER + SHIFT + " .. name, "Move window " .. to[2], hl.dsp.window.swap({ direction = to[1] }))
end

-- In the master layout, J and K follow the stack order like dwm, so they go
-- through the master too. By direction, the master has nothing above or below.
for name, to in pairs({ J = { "next", "down", "d" }, K = { "prev", "up", "u" } }) do
	local focus = by_layout(msg("cycle" .. to[1]), hl.dsp.focus({ direction = to[3] }))
	o.rebind(
		"SUPER + " .. name,
		"Focus window " .. to[2] .. " the stack",
		function()
			local window = hl.get_active_window()
			if window and window.floating then
				-- not in the stack, so the layout can't move on from it
				run(hl.dsp.window.cycle_next({ next = to[1] == "next" }))
			else
				run(focus)
			end
		end,
		{ repeating = true }
	)
	o.rebind(
		"SUPER + SHIFT + " .. name,
		"Move window " .. to[2] .. " the stack",
		by_layout(msg("swap" .. to[1]), hl.dsp.window.swap({ direction = to[3] })),
		{ repeating = true }
	)
end

o.rebind("SUPER + SHIFT + SPACE", "Toggle window floating", hl.dsp.window.float({ action = "toggle" }))
o.rebind("SUPER + CTRL + F", "Full screen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

o.rebind("SUPER + CTRL + H", "Shrink master", by_layout(msg("mfact -0.05"), msg("colresize -0.05")), { repeating = true })
o.rebind("SUPER + CTRL + L", "Grow master", by_layout(msg("mfact +0.05"), msg("colresize +0.05")), { repeating = true })
-- Scrolling: join the column on that side, or move out of a shared one
o.rebind("SUPER + CTRL + J", "Fewer masters / join or leave column right", by_layout(msg("removemaster"), msg("consume_or_expel next")))
o.rebind("SUPER + CTRL + K", "More masters / join or leave column left", by_layout(msg("addmaster"), msg("consume_or_expel prev")))
o.rebind("SUPER + CTRL + RETURN", "Promote to master", msg("swapwithmaster auto"))
o.bind("SUPER + CTRL + Y", "Cycle layout", cycle_layout)

for workspace = 1, 9 do
	o.rebind(
		"SUPER + SHIFT + code:" .. (workspace + 9),
		"Send window to workspace " .. workspace,
		o.workspaces.move_window(workspace, false)
	)
end
hl.unbind("SUPER + SHIFT + code:19")
o.rebind("SUPER + TAB", "Last workspace", hl.dsp.focus({ workspace = "previous_per_monitor" }))
o.rebind("SUPER + CTRL + LEFT", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))
o.rebind("SUPER + CTRL + RIGHT", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))

-- Apps and system --------------------------------------------------------------

o.bind("SUPER + B", "Browser", { launch = "zen-browser" })
o.rebind("SUPER + SHIFT + B", "Browser (private)", { launch = "zen-browser --private-window" })
o.bind("SUPER + SHIFT + D", "Discord", { webapp = "https://discord.com/channels/@me", focus = true })
o.bind("SUPER + SHIFT + ESCAPE", "btop", { tui = "btop" })
o.bind("SUPER + apostrophe", "Floating agent", hl.dsp.workspace.toggle_special("qconsole"))
o.rebind("SUPER + SHIFT + comma", "Act on last notification", { ipc = "notifications.act" })
o.bind("SUPER + CTRL + code:61", "Keybindings list", { menu = "learn.keybindings" }) -- slash
o.bind("SUPER + CTRL + Q", "Lock system", "omarchy-system-lock")
hl.unbind("SUPER + CTRL + SPACE")
o.bind_toggle("SUPER + CTRL + SPACE", "Toggle top bar", "bar")

o.bind("SUPER + CTRL + SHIFT + code:12", "Screenshot", "omarchy-capture-screenshot fullscreen")
o.bind("SUPER + CTRL + SHIFT + code:13", "Screenshot of a region", "omarchy-capture-screenshot region")
o.bind("SUPER + CTRL + SHIFT + code:14", "Capture menu", { menu = "capture" })

-- macOS app shortcuts ----------------------------------------------------------

app_key("SUPER + W", "Close tab", send("CTRL", "W"), hl.dsp.window.close())
app_key("SUPER + T", "New tab", send("CTRL", "T"), o.launch_terminal())
app_key("SUPER + N", "New window", send("CTRL", "N"), o.launch_terminal())
app_key("SUPER + F", "Find", send("CTRL", "F"), send("CTRL SHIFT", "R"))
app_key("SUPER + S", "Save", send("CTRL", "S"))
app_key("SUPER + Z", "Undo", send("CTRL", "Z"))
app_key("SUPER + R", "Reload", send("CTRL", "R"))
app_key("SUPER + O", "Open", send("CTRL", "O"))
app_key("SUPER + G", "Find next", send("CTRL", "G"))
app_key("SUPER + SLASH", "Toggle comment (Ctrl+/)", send("CTRL", "slash"))
app_key("SUPER + comma", "App settings", send("CTRL", "comma"))
app_key("SUPER + bracketleft", "Back", send("ALT", "Left"))
app_key("SUPER + bracketright", "Forward", send("ALT", "Right"))
app_key("SUPER + SHIFT + G", "Find previous", send("CTRL SHIFT", "G"))
app_key("SUPER + SHIFT + S", "Save as", send("CTRL SHIFT", "S"))
app_key("SUPER + SHIFT + Z", "Redo", send("CTRL SHIFT", "Z"))
app_key("SUPER + SHIFT + T", "Reopen tab", send("CTRL SHIFT", "T"))
app_key("SUPER + SHIFT + P", "Command palette", send("CTRL SHIFT", "P"))
app_key("SUPER + SHIFT + code:34", "Previous tab", send("CTRL SHIFT", "Tab")) -- [
app_key("SUPER + SHIFT + code:35", "Next tab", send("CTRL", "Tab")) -- ]

key("SUPER + code:20", "Zoom out", "CTRL", "minus")
key("SUPER + code:21", "Zoom in", "CTRL", "equal")
key("SUPER + code:19", "Reset zoom", "CTRL", "0")

key("SUPER + LEFT", "Start of line", "", "Home")
key("SUPER + RIGHT", "End of line", "", "End")
key("SUPER + UP", "Top of document", "CTRL", "Home")
key("SUPER + DOWN", "Bottom of document", "CTRL", "End")
key("SUPER + SHIFT + LEFT", "Select to start of line", "SHIFT", "Home")
key("SUPER + SHIFT + RIGHT", "Select to end of line", "SHIFT", "End")
key("SUPER + SHIFT + UP", "Select to top", "CTRL SHIFT", "Home")
key("SUPER + SHIFT + DOWN", "Select to bottom", "CTRL SHIFT", "End")

key("SUPER + SHIFT + V", "Paste without formatting", "CTRL SHIFT", "V")

-- Left Option only, the right one is for dictation
key("ALT + LEFT", "Back a word", "CTRL", "Left")
key("ALT + RIGHT", "Forward a word", "CTRL", "Right")
key("ALT + SHIFT + LEFT", "Select back a word", "CTRL SHIFT", "Left")
key("ALT + SHIFT + RIGHT", "Select forward a word", "CTRL SHIFT", "Right")
o.rebind("ALT + BACKSPACE", "Delete word", function()
	send(in_terminal() and "ALT" or "CTRL", "BackSpace")()
end, { repeating = true })

-- Cmd + click is Ctrl + click. Dragging still moves the window, once the
-- pointer has gone further than the threshold.
hl.config({ binds = { drag_threshold = 10 } })
o.bind("SUPER + mouse:272", "Ctrl + click", send("CTRL", "mouse:272"), { click = true })

app_key("SUPER + BACKSPACE", "Delete to start of line", function()
	send("SHIFT", "Home")()
	hl.timer(send("", "BackSpace"), { timeout = 80, type = "oneshot" })
end, send("CTRL", "U"))

-- # is on Option + 3 on a Mac. gb(mac) only has it on the right Option key.
o.bind("ALT + code:12", "Type #", send("MOD5", "code:12"))

-- Omarchy defaults to drop -----------------------------------------------------

for _, keys in ipairs({
	-- its layout switcher can't get back to master
	"SUPER + ALT + L", "XF86Display",

	"SUPER + I", "SUPER + SHIFT + I", "SUPER + SHIFT + TAB",
	"SUPER + HOME", "SUPER + ALT + HOME", "SUPER + ALT + S", "SUPER + ALT + code:61", "SUPER + ALT + SLASH",
	"SUPER + CTRL + T", "SUPER + CTRL + ALT + T", "SUPER + CTRL + ALT + W", "CTRL + ALT + DELETE",

	-- Superwhisper's own toggle. Alt + Space does the same, but its settings
	-- won't let the last shortcut go, so it is dropped here
	"CTRL + ALT + space",

	-- web apps
	"SUPER + SHIFT + C", "SUPER + SHIFT + X", "SUPER + SHIFT + Y",
	"SUPER + SHIFT + ALT + A", "SUPER + SHIFT + ALT + E", "SUPER + SHIFT + ALT + G", "SUPER + SHIFT + ALT + M",
	"SUPER + SHIFT + ALT + X", "SUPER + SHIFT + CTRL + G",

	-- grouping
	"SUPER + ALT + G", "SUPER + ALT + LEFT", "SUPER + ALT + RIGHT", "SUPER + ALT + UP", "SUPER + ALT + DOWN",
	"SUPER + ALT + TAB", "SUPER + ALT + SHIFT + TAB", "SUPER + ALT + mouse_down", "SUPER + ALT + mouse_up",
}) do
	hl.unbind(keys)
end

for group = 1, 5 do
	hl.unbind("SUPER + ALT + code:" .. (group + 9))
end
for workspace = 1, 10 do
	hl.unbind("SUPER + SHIFT + ALT + code:" .. (workspace + 9))
end

-- manual resizing, on - and =
for _, mods in ipairs({ "SHIFT", "ALT", "SHIFT + ALT", "CTRL", "CTRL + SHIFT" }) do
	hl.unbind("SUPER + " .. mods .. " + code:20")
	hl.unbind("SUPER + " .. mods .. " + code:21")
end
