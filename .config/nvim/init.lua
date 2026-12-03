-- Single-file Neovim config. Built-ins first, plugins only when nothing built in does the job.
-- Tabs everywhere. See `:help lua-guide`, `:help nvim-defaults`, `:help vim.pack`.

vim.loader.enable()
-- Experimental in 0.12; drops the hit-enter prompt that a parser install triggers for every message.
require("vim._core.ui2").enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- "builtin" loads no plugins, for remote servers: `NVIM_UI=builtin nvim`.
local ui_profile = vim.env.NVIM_UI or "telescope"
local use_plugins = ui_profile ~= "builtin"

local function gh(repo)
	return "https://github.com/" .. repo
end

-- Editor tools live in this folder's mise.toml, off the shell's PATH, so Nvim adds them for itself and its LSPs.
if vim.fn.executable("mise") == 1 then
	local config_dir = vim.fn.stdpath("config")
	local res = vim.system({ "mise", "bin-paths", "-C", config_dir }, { text = true }):wait()
	if res.code == 0 then
		local paths = vim.split(vim.trim(res.stdout), "\n", { trimempty = true })
		vim.env.PATH = table.concat(paths, ":") .. ":" .. vim.env.PATH
	else
		vim.notify("mise bin-paths failed: " .. vim.trim(res.stderr), vim.log.levels.ERROR)
	end

	-- Async so a slow mise never delays startup.
	vim.system({ "mise", "ls", "-C", config_dir, "--missing", "--local" }, { text = true }, function(ls)
		local missing = {}
		for line in vim.gsplit(ls.stdout or "", "\n", { trimempty = true }) do
			table.insert(missing, line:match("^%S+"))
		end
		if #missing > 0 then
			vim.schedule(function()
				local msg = "mise tools missing: %s\nRun `mise install -C %s`"
				vim.notify(msg:format(table.concat(missing, ", "), config_dir), vim.log.levels.WARN)
			end)
		end
	end)
end

local function augroup(name)
	return vim.api.nvim_create_augroup("cfg." .. name, { clear = true })
end

-- ============================================================
-- PLUGINS
-- ============================================================
-- One vim.pack.add so a fresh install asks once. The hook must exist before it to see installs.

-- telescope-fzf-native ships C that has to be compiled after install.
vim.api.nvim_create_autocmd("PackChanged", {
	group = augroup("pack"),
	callback = function(ev)
		local kind = ev.data.kind
		if ev.data.spec.name == "telescope-fzf-native.nvim" and (kind == "install" or kind == "update") then
			if vim.fn.executable("make") == 1 then
				vim.system({ "make" }, { cwd = ev.data.path }):wait()
			end
		end

		-- Grammars are compiled against the plugin, so rebuild them together.
		if ev.data.spec.name == "nvim-treesitter" and kind == "update" then
			pcall(vim.cmd, "TSUpdate")
		end
	end,
})

local plugins = {
	{ src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
}

if use_plugins then
	vim.list_extend(plugins, {
		{ src = gh("saghen/blink.cmp"), version = vim.version.range("1.*") },
		gh("romgrk/barbar.nvim"),
		gh("stevearc/conform.nvim"),
		gh("nvim-mini/mini.align"),
		gh("nvim-mini/mini.pairs"),
		gh("windwp/nvim-ts-autotag"),
		gh("MagicDuck/grug-far.nvim"),
		gh("nvim-mini/mini.hipatterns"),
		gh("vim-test/vim-test"),
	})
end

if ui_profile == "telescope" then
	vim.list_extend(plugins, {
		gh("nvim-lua/plenary.nvim"),
		gh("MunifTanjim/nui.nvim"),
		gh("nvim-telescope/telescope.nvim"),
		gh("nvim-telescope/telescope-ui-select.nvim"),
		gh("nvim-telescope/telescope-fzf-native.nvim"),
		gh("nvim-neo-tree/neo-tree.nvim"),
		gh("lewis6991/gitsigns.nvim"),
	})
end

vim.pack.add(plugins)

-- ============================================================
-- OPTIONS
-- ============================================================

vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.cursorline = true
vim.o.scrolloff = 8
vim.o.smoothscroll = true
vim.o.wrap = false
vim.o.breakindent = true
vim.o.linebreak = true
vim.o.showmode = false
vim.o.laststatus = 3
vim.o.winborder = "single"
vim.o.pumheight = 12
-- Long LSP signatures widen the menu until the info float only fits on the far side, wrapped narrow.
vim.o.pummaxwidth = 60
vim.o.mouse = "a"
vim.o.confirm = true
vim.o.undofile = true
vim.o.updatetime = 250
vim.o.timeoutlen = 400
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.splitkeep = "screen"
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"
vim.o.list = true
vim.opt.listchars = { tab = "  ", trail = "·", nbsp = "␣" } -- tabs are the norm here, so only mark the unusual
vim.opt.fillchars = { eob = " ", fold = " " }
vim.opt.diffopt:append("linematch:60")
vim.opt.shortmess:append("cI")

-- Indentation: hard tabs only. shiftwidth=0 makes >> follow tabstop.
vim.o.expandtab = false
vim.o.tabstop = 4
vim.o.shiftwidth = 0
vim.o.softtabstop = 0
vim.o.shiftround = true

-- Built-in completion for the "builtin" profile; blink.cmp replaces it otherwise. See `:help ins-completion`.
-- noinsert highlights the first LSP item for <CR>; 'autocomplete' forces noselect regardless.
vim.o.completeopt = "menuone,noinsert,popup,fuzzy"
-- Sources for 'autocomplete', which only runs in buffers without an LSP (see the completion autocmd).
vim.o.complete = ".^5,w^5,b^5,u^5"
vim.o.wildmode = "longest:full,full"
vim.o.wildoptions = "pum,fuzzy,tagfile"
vim.opt.wildignore:append({ "*/.git/*", "*/node_modules/*", "*/target/*", "*/dist/*" })

-- `:find` walks this list; ** makes it recursive from the cwd.
vim.opt.path:remove("/usr/include")
vim.opt.path:append("**")

if vim.fn.executable("rg") == 1 then
	vim.o.grepprg = "rg --vimgrep --smart-case"
	vim.o.grepformat = "%f:%l:%c:%m"
end

-- Folds come from treesitter when a parser exists, and are all open on entry.
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldtext = ""
vim.o.foldlevelstart = 99

vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.g.netrw_winsize = 25
-- `r` toggles this at runtime; pin it so every session starts the same way.
vim.g.netrw_sort_direction = "normal"

-- Deferred because reading the system clipboard on startup is slow.
vim.schedule(function()
	vim.o.clipboard = "unnamedplus"
end)

-- cterm only, so every colour comes from the terminal palette and follows its theme.
local function fillTermGaps()
	-- 0 and 15 are the terminal's own background and foreground, so a panel needs one of the mid greys
	local panel = vim.o.background == "light" and 7 or 8
	-- Floats sit beside Pmenu, so they take the mid grey it leaves free.
	local float_panel = panel == 8 and 7 or 8

	-- default leaves these two cterm-less, so with termguicolors off they render as plain body text
	vim.api.nvim_set_hl(0, "Whitespace", { ctermfg = 8 })
	vim.api.nvim_set_hl(0, "CursorLine", { ctermbg = panel })
	-- default picks Visual's cterm pair from &background, so a mismatched palette hides it; reverse cannot
	vim.api.nvim_set_hl(0, "Visual", { cterm = { reverse = true } })

	-- default inverts Pmenu and colours the float groups in gui only, so popups invert or vanish
	for _, group in ipairs({ "Pmenu", "PmenuSbar" }) do
		vim.api.nvim_set_hl(0, group, { ctermfg = 0, ctermbg = panel })
	end
	for _, group in ipairs({ "NormalFloat", "FloatBorder" }) do
		vim.api.nvim_set_hl(0, group, { ctermfg = 0, ctermbg = float_panel })
	end
	vim.api.nvim_set_hl(0, "FloatTitle", { ctermfg = 0, ctermbg = float_panel, cterm = { bold = true } })
	vim.api.nvim_set_hl(0, "PmenuSel", { ctermfg = 0, ctermbg = 15, cterm = { bold = true } })
	vim.api.nvim_set_hl(0, "PmenuThumb", { ctermbg = 15 })

	-- Buffer tabs use the menu's pair: panel for the rest, light for the current one.
	vim.api.nvim_set_hl(0, "TabLineFill", { ctermbg = panel })
	vim.api.nvim_set_hl(0, "TabLine", { ctermfg = 0, ctermbg = panel })
	vim.api.nvim_set_hl(0, "TabLineSel", { ctermfg = 0, ctermbg = 15, cterm = { bold = true } })
end

-- "default" is the only built-in that stays inside ANSI 0-15 and leaves Normal's bg unset
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("theme_fill_gaps", { clear = true }),
	pattern = "default",
	callback = fillTermGaps,
})

vim.o.termguicolors = false
pcall(vim.cmd.colorscheme, "default")

-- ============================================================
-- STATUSLINE
-- ============================================================

function _G.statusDiagnostics()
	local counts = vim.diagnostic.count(0)
	local parts = {}
	for _, name in ipairs({ "ERROR", "WARN", "INFO", "HINT" }) do
		local n = counts[vim.diagnostic.severity[name]]
		if n then
			table.insert(parts, name:sub(1, 1) .. n)
		end
	end
	return table.concat(parts, " ")
end

-- Set by gitsigns. Buffer value first, so a file from another repo is reported correctly;
-- the cwd value keeps netrw, help and empty buffers from going blank.
function _G.statusGit()
	local parts = {}
	local branch = vim.b.gitsigns_head or vim.g.gitsigns_head
	if branch and branch ~= "" then
		table.insert(parts, "@" .. branch)
	end

	local diff = vim.b.gitsigns_status_dict
	if diff then
		for _, item in ipairs({ { "+", diff.added }, { "~", diff.changed }, { "-", diff.removed } }) do
			if (item[2] or 0) > 0 then
				table.insert(parts, item[1] .. item[2])
			end
		end
	end
	return table.concat(parts, " ")
end

-- Set by the format check on save in EDITING.
function _G.statusFormat()
	return vim.b.unformatted and "unformatted  " or ""
end

vim.o.statusline = table.concat({
	" %<%f %h%m%r",
	"%=",
	"%#DiagnosticWarn#%{v:lua.statusFormat()}%*",
	"%{v:lua.statusDiagnostics()}",
	"  %{v:lua.statusGit()}",
	"  %{&filetype}",
	"  %l:%v %P ",
})

-- ============================================================
-- KEYMAPS
-- ============================================================
-- Nvim already maps grn, gra, grr, gri, gO, K, [d, ]d, [q, ]q and more.
-- See `:help default-mappings` and `:help lsp-defaults` before adding here.

local map = vim.keymap.set

map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "search: clear highlight" })

map("n", "<C-h>", "<C-w><C-h>", { desc = "window: focus left (alias for `<C-w>h`)" })
map("n", "<C-j>", "<C-w><C-j>", { desc = "window: focus lower (alias for `<C-w>j`)" })
map("n", "<C-k>", "<C-w><C-k>", { desc = "window: focus upper (alias for `<C-w>k`)" })
map("n", "<C-l>", "<C-w><C-l>", { desc = "window: focus right (alias for `<C-w>l`)" })

-- Picker and explorer keymaps live in the FILE PICKER & EXPLORER section below.

map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "terminal: leave insert mode (alias for `<C-\\><C-n>`)" })

map("n", "<leader>s", ":%s/\\<<C-r><C-w>\\>//g<Left><Left>", { desc = "search: substitute word under cursor" })
map("n", "<leader>q", vim.diagnostic.setloclist, { desc = "diagnostics: send to loclist" })
map("n", "<leader>d", vim.diagnostic.open_float, { desc = "diagnostics: show full message (alias for `<C-w>d`)" })
map("n", "<leader>w", "<cmd>write<CR>", { desc = "file: write buffer" })

map({ "n", "v" }, "<leader>=", function()
	vim.lsp.buf.format({ async = true })
end, { desc = "lsp: format buffer" })

map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "lsp: code action (alias for `gra`)" })
map("n", "<leader>ci", vim.lsp.buf.incoming_calls, { desc = "lsp: incoming calls" })
map("n", "<leader>co", vim.lsp.buf.outgoing_calls, { desc = "lsp: outgoing calls" })

-- blink.cmp maps these itself when plugins load.
if not use_plugins then
	map("i", "<C-Space>", function()
		vim.lsp.completion.get()
	end, { desc = "lsp: trigger completion (alias for `<C-x><C-o>`)" })

	-- Built-in <CR> only accepts after an arrow key, and never fires the "accept" that expands LSP snippets and imports.
	map("i", "<CR>", function()
		if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1 then
			return "<C-y>"
		end
		return "<CR>"
	end, { expr = true, desc = "completion: accept selected item (alias for `<C-y>`)" })
end

-- ============================================================
-- AUTOCOMMANDS
-- ============================================================

-- Checked on InsertEnter because an LSP can attach late; LSP and prompt buffers skip it.
if not use_plugins then
	vim.api.nvim_create_autocmd("InsertEnter", {
		group = augroup("completion"),
		callback = function(ev)
			local has_lsp = #vim.lsp.get_clients({ bufnr = ev.buf, method = "textDocument/completion" }) > 0
			vim.bo[ev.buf].autocomplete = vim.bo[ev.buf].buftype == "" and not has_lsp
		end,
	})
end

vim.api.nvim_create_autocmd("TextYankPost", {
	group = augroup("yank"),
	callback = function()
		vim.hl.on_yank()
	end,
})

-- Filetype plugins set expandtab for many languages, so re-assert tabs after them.
local spaces_by_ft = { yaml = 2 } -- the YAML spec forbids tabs for indentation
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("indent"),
	callback = function(ev)
		local width = spaces_by_ft[vim.bo[ev.buf].filetype]
		vim.bo[ev.buf].expandtab = width ~= nil
		vim.bo[ev.buf].tabstop = width or 4
		vim.bo[ev.buf].shiftwidth = width or 0
		vim.bo[ev.buf].softtabstop = width or 0
	end,
})

vim.api.nvim_create_autocmd("QuickFixCmdPost", {
	group = augroup("quickfix"),
	pattern = { "grep", "grepadd", "vimgrep", "vimgrepadd" },
	command = "cwindow",
})

vim.api.nvim_create_autocmd("BufWritePre", {
	group = augroup("mkdir"),
	callback = function(ev)
		if ev.match:match("^%w+://") then
			return
		end
		vim.fn.mkdir(vim.fs.dirname(ev.match), "p")
	end,
})

-- 'autoread' only acts when Nvim checks, and it does not check on focus or after a terminal by itself.
vim.api.nvim_create_autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
	group = augroup("checktime"),
	callback = function()
		if vim.o.buftype ~= "nofile" then
			vim.cmd.checktime()
		end
	end,
})

-- Commit messages start fresh, so they are left at the top.
vim.api.nvim_create_autocmd("BufReadPost", {
	group = augroup("last-position"),
	callback = function(ev)
		if vim.list_contains({ "gitcommit", "gitrebase" }, vim.bo[ev.buf].filetype) then
			return
		end
		local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
		if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = augroup("close-with-q"),
	pattern = { "help", "qf", "man", "checkhealth", "nvim-pack" },
	callback = function(ev)
		vim.bo[ev.buf].buflisted = false
		map("n", "q", "<cmd>close<CR>", { buffer = ev.buf, silent = true, desc = "window: close" })
	end,
})

vim.api.nvim_create_autocmd("VimResized", {
	group = augroup("resize-splits"),
	callback = function()
		local current = vim.fn.tabpagenr()
		vim.cmd("tabdo wincmd =")
		vim.cmd.tabnext(current)
	end,
})

vim.o.spelllang = "en_gb"
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("prose"),
	pattern = { "gitcommit", "markdown", "text" },
	callback = function()
		vim.opt_local.wrap = true
		vim.opt_local.spell = true
	end,
})

-- ============================================================
-- DIAGNOSTICS
-- ============================================================

-- phpstan and friends send a paragraph per message, which runs off the screen.
local function diagnosticHeading(diagnostic)
	local line = diagnostic.message:match("^[^\n]*")
	local heading = line:match("^(.-[.!?])%s") or line
	return heading == diagnostic.message and heading or heading .. " …"
end

vim.diagnostic.config({
	severity_sort = true,
	update_in_insert = false,
	underline = { severity = { min = vim.diagnostic.severity.WARN } },
	virtual_text = { current_line = false, spacing = 2, format = diagnosticHeading },
	float = { source = "if_many", max_width = 80 },
	jump = {
		on_jump = function(_, bufnr)
			vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
		end,
	},
})

-- ============================================================
-- LSP
-- ============================================================
-- Configured with the built-in client, no lspconfig. See `:help vim.lsp.config`.

local phpantom_indexed = {}

-- The token carries a counter suffix, e.g. phpantom/full-index/1.
vim.api.nvim_create_autocmd("LspProgress", {
	group = augroup("phpantom"),
	pattern = "end",
	callback = function(ev)
		if tostring(ev.data.params.token):match("^phpantom/full%-index") then
			phpantom_indexed[ev.data.client_id] = true
		end
	end,
})

---@type table<string, vim.lsp.Config>
local servers = {
	-- On blade for imports and class hover in Livewire single-file components; 1.1 still leaves `$this->` members unresolved there.
	phpantom_lsp = {
		cmd = { "phpantom_lsp", "--stdio" },
		filetypes = { "php", "blade", "yaml", "xml" },
		-- No .git marker: yaml and xml would otherwise start it in any repo holding a stray config file.
		root_markers = { ".phpantom.toml", "composer.json" },
		-- Nvim answers its refresh with a workspace pull, which never updates an open buffer.
		on_init = function(client)
			local provider = client.server_capabilities.diagnosticProvider
			if provider then
				provider.workspaceDiagnostics = false
			end
		end,
		-- 1.1 skips PHPStan for files opened mid-index and ignores a save before their first diagnostics.
		on_attach = function(client, bufnr)
			if phpantom_indexed[client.id] then
				return
			end
			vim.api.nvim_create_autocmd("DiagnosticChanged", {
				buffer = bufnr,
				once = true,
				callback = function()
					if not client:is_stopped() and not vim.bo[bufnr].modified then
						client:notify("textDocument/didSave", { textDocument = { uri = vim.uri_from_bufnr(bufnr) } })
					end
				end,
			})
		end,
	},
	lua_ls = {
		cmd = { "lua-language-server" },
		filetypes = { "lua" },
		root_markers = { ".luarc.json", ".luarc.jsonc", ".stylua.toml", ".git" },
		settings = {
			Lua = {
				runtime = { version = "LuaJIT" },
				workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
			},
		},
	},
	gopls = {
		cmd = { "gopls" },
		filetypes = { "go", "gomod", "gowork", "gotmpl" },
		root_markers = { "go.work", "go.mod", ".git" },
	},
	clangd = {
		cmd = { "clangd" },
		filetypes = { "c", "cpp", "objc", "objcpp" },
		root_markers = { "compile_commands.json", ".clangd", ".git" },
	},
	rust_analyzer = {
		cmd = { "rust-analyzer" },
		filetypes = { "rust" },
		root_markers = { "Cargo.toml", ".git" },
	},
	ts_ls = {
		cmd = { "typescript-language-server", "--stdio" },
		filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
		root_markers = { "tsconfig.json", "package.json", ".git" },
		-- A project's own typescript wins; TS 7 ships no tsserver.js, so mise pins a 6.x fallback.
		before_init = function(params)
			local res = vim.system({ "mise", "where", "-C", vim.fn.stdpath("config"), "npm:typescript" }, { text = true }):wait()
			if res.code == 0 then
				params.initializationOptions = vim.tbl_deep_extend("force", params.initializationOptions or {}, {
					tsserver = {
						fallbackPath = vim.fs.joinpath(vim.trim(res.stdout), "node_modules", "typescript", "lib"),
					},
				})
			end
		end,
	},
	angularls = {
		bin = "ngserver",
		-- Probe the project first so its Angular and TypeScript versions win over the bundled ones.
		cmd = function(dispatchers, config)
			local root = config.root_dir or vim.fn.getcwd()
			return vim.lsp.rpc.start({
				"ngserver",
				"--stdio",
				"--tsProbeLocations",
				root,
				"--ngProbeLocations",
				root,
			}, dispatchers)
		end,
		filetypes = { "typescript", "htmlangular" },
		root_markers = { "angular.json", "nx.json" },
	},
	tailwindcss = {
		cmd = { "tailwindcss-language-server", "--stdio" },
		filetypes = { "html", "htmlangular", "css", "scss", "javascript", "typescript", "blade" },
		-- v4 projects often have no tailwind.config, so look for the dependency instead.
		root_dir = function(bufnr, on_dir)
			local name = vim.api.nvim_buf_get_name(bufnr)
			local package_json = vim.fs.find("package.json", { upward = true, path = vim.fs.dirname(name) })[1]
			if package_json and vim.fn.readblob(package_json):find('"tailwindcss"', 1, true) then
				on_dir(vim.fs.dirname(package_json))
			end
		end,
	},
	pyright = {
		cmd = { "pyright-langserver", "--stdio" },
		filetypes = { "python" },
		root_markers = { "pyproject.toml", "setup.py", "requirements.txt", ".git" },
	},
	bashls = {
		cmd = { "bash-language-server", "start" },
		filetypes = { "sh", "bash" },
		root_markers = { ".git" },
	},
	mise = {
		cmd = { "mise", "lsp" },
		filetypes = { "toml" },
		root_markers = { "mise.toml" },
	},
}

if use_plugins then
	require("blink.cmp").setup({
		keymap = { preset = "enter" },
		completion = {
			-- Matches the built-in 'noinsert': the first item is highlighted, and only <CR> inserts it.
			list = { selection = { auto_insert = false } },
			menu = {
				border = "none",
				draw = { columns = { { "label", "label_description", gap = 1 }, { "kind" } } },
			},
			documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "none" } },
		},
		signature = { enabled = true },
		cmdline = { enabled = false },
	})
end

for name, config in pairs(servers) do
	local bin = config.bin or config.cmd[1]
	config.bin = nil
	if vim.fn.executable(bin) == 1 then
		vim.lsp.config(name, config)
		vim.lsp.enable(name)
	end
end

local signature_ns = vim.api.nvim_create_namespace("cfg.lsp.signature")

local function isSignatureTrigger(buf, char)
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf, method = "textDocument/signatureHelp" })) do
		local provider = client.server_capabilities.signatureHelpProvider or {}
		if
			vim.list_contains(provider.triggerCharacters or {}, char)
			or vim.list_contains(provider.retriggerCharacters or {}, char)
		then
			return true
		end
	end
	return false
end

-- Not vim.lsp.buf.signature_help(): it leaves the old float up when the server answers nothing.
local function showSignature(buf)
	vim.lsp.buf_request_all(buf, "textDocument/signatureHelp", function(client)
		return vim.lsp.util.make_position_params(0, client.offset_encoding)
	end, function(results)
		if vim.api.nvim_get_current_buf() ~= buf or vim.fn.mode() ~= "i" then
			return
		end

		for client_id, response in pairs(results) do
			local client = vim.lsp.get_client_by_id(client_id)
			local result = response.result
			if client and result and result.signatures and #result.signatures > 0 then
				local triggers = vim.tbl_get(client.server_capabilities, "signatureHelpProvider", "triggerCharacters")
				local lines, hl =
					vim.lsp.util.convert_signature_help_to_markdown_lines(result, vim.bo[buf].filetype, triggers)
				if lines and #lines > 0 then
					local float_buf = vim.lsp.util.open_floating_preview(lines, "markdown", {
						focus = false,
						anchor_bias = "above",
						close_events = { "InsertLeave" },
					})
					if hl then
						vim.hl.range(
							float_buf,
							signature_ns,
							"LspSignatureActiveParameter",
							{ hl[1], hl[2] },
							{ hl[3], hl[4] }
						)
					end
					return
				end
			end
		end

		local float = vim.b[buf].lsp_floating_preview
		if float and vim.api.nvim_win_is_valid(float) then
			vim.api.nvim_win_close(float, true)
		end
	end)
end

vim.api.nvim_create_autocmd("LspAttach", {
	group = augroup("lsp"),
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client then
			return
		end

		if not use_plugins and client:supports_method("textDocument/completion") then
			-- autotrigger only fires on triggerCharacters, so a bare name like Pest's `it(` never opened the menu.
			local provider = client.server_capabilities.completionProvider
			local trigger_chars = provider.triggerCharacters or {}
			local seen = {}
			for _, char in ipairs(trigger_chars) do
				seen[char] = true
			end
			for char in ("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"):gmatch(".") do
				if not seen[char] then
					table.insert(trigger_chars, char)
				end
			end
			provider.triggerCharacters = trigger_chars

			vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
		end

		if client:supports_method("textDocument/definition") then
			map(
				"n",
				"gd",
				vim.lsp.buf.definition,
				{ buffer = ev.buf, desc = "lsp: go to definition (alias for `<C-]>`)" }
			)
		end

		if client:supports_method("textDocument/declaration") then
			map("n", "gD", vim.lsp.buf.declaration, { buffer = ev.buf, desc = "lsp: go to declaration" })
		end

		if not use_plugins and client:supports_method("textDocument/signatureHelp") then
			local group = vim.api.nvim_create_augroup("cfg.lsp.signature", { clear = false })
			vim.api.nvim_clear_autocmds({ group = group, buffer = ev.buf })
			vim.api.nvim_create_autocmd("InsertCharPre", {
				group = group,
				buffer = ev.buf,
				callback = function()
					local float = vim.b[ev.buf].lsp_floating_preview
					local is_open = float ~= nil and vim.api.nvim_win_is_valid(float)
					-- Scheduled so the request sees the typed char; re-requested while open to move the active parameter.
					if is_open or isSignatureTrigger(ev.buf, vim.v.char) then
						vim.schedule(function()
							showSignature(ev.buf)
						end)
					end
				end,
			})
		end

		if client:supports_method("textDocument/documentHighlight") then
			local group = vim.api.nvim_create_augroup("cfg.lsp.highlight", { clear = false })
			vim.api.nvim_clear_autocmds({ group = group, buffer = ev.buf })
			vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
				group = group,
				buffer = ev.buf,
				callback = vim.lsp.buf.document_highlight,
			})
			vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
				group = group,
				buffer = ev.buf,
				callback = vim.lsp.buf.clear_references,
			})
		end

		if client:supports_method("textDocument/codeLens") then
			vim.lsp.codelens.enable(true, { bufnr = ev.buf })

			map("n", "<leader>cL", vim.lsp.codelens.run, { buffer = ev.buf, desc = "lsp: run code lens" })
		end

		-- Blade only: the treesitter foldexpr set in OPTIONS covers every grammar that ships a folds query.
		if client:supports_method("textDocument/foldingRange") and vim.bo[ev.buf].filetype == "blade" then
			local group = vim.api.nvim_create_augroup("cfg.lsp.fold", { clear = false })
			vim.api.nvim_clear_autocmds({ group = group, buffer = ev.buf })

			local function useLspFolds()
				-- [0] scopes the window value to this buffer, so other buffers in the window keep treesitter folds.
				vim.wo[vim.api.nvim_get_current_win()][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
			end

			vim.api.nvim_create_autocmd("BufWinEnter", { group = group, buffer = ev.buf, callback = useLspFolds })
			if vim.api.nvim_get_current_buf() == ev.buf then
				useLspFolds()
			end
		end

		if client:supports_method("textDocument/inlayHint") then
			map("n", "<leader>th", function()
				local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
				vim.lsp.inlay_hint.enable(not enabled, { bufnr = ev.buf })
			end, { buffer = ev.buf, desc = "lsp: toggle inlay hints" })
		end
	end,
})

-- ============================================================
-- FILE PICKER & EXPLORER
-- ============================================================
-- Two interchangeable profiles behind one switch (ui_profile, set at the top), all bound to the same keys.
-- Only the active profile downloads plugins, so "builtin" stays dependency free.
--
--   builtin    matchfuzzy float picker + netrw sidebar   0 plugins
--   telescope  telescope + neo-tree + gitsigns, with blink.cmp and vim-test   9 plugins + make

local function gotoLine(lnum)
	if not lnum then
		return
	end
	vim.api.nvim_win_set_cursor(0, { math.min(lnum, vim.api.nvim_buf_line_count(0)), 0 })
	vim.cmd("normal! zz")
end

local function editFile(path, lnum)
	vim.cmd.edit(vim.fn.fnameescape(path))
	gotoLine(lnum)
end

local function listFiles()
	local cmd
	if vim.fn.executable("fd") == 1 then
		cmd = { "fd", "--type", "f", "--hidden", "--exclude", ".git" }
	elseif vim.fn.executable("rg") == 1 then
		cmd = { "rg", "--files", "--hidden", "--glob", "!.git" }
	else
		cmd = { "find", ".", "-type", "f", "-not", "-path", "*/.git/*" }
	end
	local res = vim.system(cmd, { text = true }):wait()
	return vim.split(vim.trim(res.stdout or ""), "\n", { trimempty = true })
end

local function listOldfiles()
	local cwd = vim.uv.cwd() .. "/"
	local out = {}
	for _, path in ipairs(vim.v.oldfiles) do
		if vim.startswith(path, cwd) and vim.uv.fs_stat(path) then
			table.insert(out, path:sub(#cwd + 1))
		end
	end
	return out
end

local function gitRoot()
	local res = vim.system({ "git", "rev-parse", "--show-toplevel" }, { text = true }):wait()
	if res.code ~= 0 then
		vim.notify("not in a git repository", vim.log.levels.WARN)
		return nil
	end
	return vim.trim(res.stdout)
end

local function listGitFiles(include_untracked)
	local root = gitRoot()
	if not root then
		return {}
	end

	-- -z keeps git from quoting and octal-escaping non-ASCII names, and -uall
	-- lists the files inside an untracked directory rather than the directory.
	local cmd = { "git", "-C", root, "status", "--porcelain", "-z", "-uall" }
	local res = vim.system(cmd, { text = false }):wait()

	local out = {}
	local fields = vim.split(res.stdout or "", "\0", { trimempty = true })
	local i = 1
	while i <= #fields do
		local status, path = fields[i]:sub(1, 2), fields[i]:sub(4)
		i = i + 1
		if status:match("[RC]") then
			i = i + 1 -- a rename or copy carries its original path in the next field
		end

		if status ~= "??" or include_untracked then
			local full = vim.fs.joinpath(root, path)
			local stat = vim.uv.fs_stat(full)
			if stat and stat.type == "file" then
				table.insert(out, vim.fn.fnamemodify(full, ":."))
			end
		end
	end
	return out
end

-- The explorer should start where the file you are looking at lives, so every
-- profile asks for this first and falls back to the cwd for scratch buffers.
local function currentFile()
	local name = vim.api.nvim_buf_get_name(0)
	if name == "" or vim.bo.buftype ~= "" or not vim.uv.fs_stat(name) then
		return nil
	end
	return name
end

local function currentDir()
	local name = currentFile()
	return name and vim.fs.dirname(name) or vim.uv.cwd()
end

local function gitTitle(include_untracked)
	return include_untracked and "Git modified + untracked" or "Git modified"
end

local function listBuffers()
	local out = {}
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		local name = vim.api.nvim_buf_get_name(buf)
		if vim.bo[buf].buflisted and name ~= "" then
			table.insert(out, vim.fn.fnamemodify(name, ":."))
		end
	end
	return out
end

-- A picker with no plugins: read keys with getcharstr(), filter with matchfuzzy().
local function pick(title, items, on_choice)
	if #items == 0 then
		vim.notify("nothing to pick", vim.log.levels.WARN)
		return
	end

	local height = 15
	local width = math.min(90, math.floor(vim.o.columns * 0.8))
	local conf = {
		relative = "editor",
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2),
		col = math.floor((vim.o.columns - width) / 2),
		style = "minimal",
		title = title,
	}

	local buf = vim.api.nvim_create_buf(false, true)
	local win = vim.api.nvim_open_win(buf, true, conf)
	vim.bo[buf].bufhidden = "wipe"
	vim.wo[win].cursorline = true
	-- CursorLine shares the float's panel bg, so the selected row needs the menu pair instead
	vim.wo[win].winhighlight = "EndOfBuffer:,CursorLine:PmenuSel"

	local query, matches, index = "", items, 1
	local marks, caret = {}, 0

	-- A trailing ':116' (or ':116:8' pasted from a stack trace) is a jump target,
	-- so it filters nothing and the choice opens there instead.
	local function queryParts()
		local text, lnum = query:match("^(.-):(%d+):?%d*$")
		return text or query, tonumber(lnum)
	end

	-- Query editing counts characters, not bytes, so multibyte input survives.
	local function beforeCaret()
		return vim.fn.strcharpart(query, 0, caret)
	end

	local function afterCaret()
		return vim.fn.strcharpart(query, caret)
	end

	local function markedItems()
		local out = {}
		for _, item in ipairs(items) do
			if marks[item] then
				table.insert(out, item)
			end
		end
		return out
	end

	local function render()
		local text = queryParts()
		matches = text == "" and items or vim.fn.matchfuzzy(items, text)
		index = math.max(1, math.min(index, #matches))

		local lines = {}
		for _, item in ipairs(matches) do
			table.insert(lines, (marks[item] and "> " or "  ") .. item)
		end
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, #lines > 0 and lines or { "" })

		local marked = #markedItems()
		local prompt = beforeCaret() .. "|" .. afterCaret()
		conf.title = ("%s  %s%s"):format(title, prompt, marked > 0 and ("  [%d marked]"):format(marked) or "")
		vim.api.nvim_win_set_config(win, conf)
		pcall(vim.api.nvim_win_set_cursor, win, { index, 0 })
		vim.cmd.redraw()
	end

	local choice, quickfix

	-- A bracketed paste never reaches getcharstr(): Nvim routes it to vim.paste(),
	-- which would write the text into the list buffer. Send it to the query instead.
	local saved_paste = vim.paste
	vim.paste = function(lines)
		local text = table.concat(lines)
		query = beforeCaret() .. text .. afterCaret()
		caret, index = caret + vim.fn.strchars(text), 1
		render()
		return true
	end

	render()
	local ok_loop, err = pcall(function()
		while true do
			local ok, key = pcall(vim.fn.getcharstr)
			if not ok or key == vim.keycode("<Esc>") or key == vim.keycode("<C-c>") then
				break
			elseif key == vim.keycode("<CR>") or key == vim.keycode("<NL>") then -- terminals send either
				choice = matches[index]
				break
			elseif key == vim.keycode("<C-n>") or key == vim.keycode("<Down>") then
				index = index + 1
			elseif key == vim.keycode("<C-p>") or key == vim.keycode("<Up>") then
				index = index - 1
			elseif key == vim.keycode("<Tab>") then
				local item = matches[index]
				if item then
					marks[item] = not marks[item] or nil
					index = index + 1
				end
			elseif key == vim.keycode("<C-x>") then
				local all_marked = #matches > 0
				for _, item in ipairs(matches) do
					all_marked = all_marked and marks[item] ~= nil
				end
				for _, item in ipairs(matches) do
					marks[item] = not all_marked or nil
				end
			elseif key == vim.keycode("<C-q>") then
				quickfix = markedItems()
				if #quickfix == 0 and matches[index] then
					quickfix = { matches[index] }
				end
				break
			elseif key == vim.keycode("<Left>") or key == vim.keycode("<C-b>") then
				caret = math.max(0, caret - 1)
			elseif key == vim.keycode("<Right>") or key == vim.keycode("<C-f>") then
				caret = math.min(vim.fn.strchars(query), caret + 1)
			elseif key == vim.keycode("<C-a>") or key == vim.keycode("<Home>") then
				caret = 0
			elseif key == vim.keycode("<C-e>") or key == vim.keycode("<End>") then
				caret = vim.fn.strchars(query)
			elseif key == vim.keycode("<C-u>") then
				query, caret, index = afterCaret(), 0, 1
			elseif key == vim.keycode("<Del>") then
				query, index = beforeCaret() .. vim.fn.strcharpart(query, caret + 1), 1
			elseif key == vim.keycode("<BS>") or key == vim.keycode("<C-h>") then
				if caret > 0 then
					query = vim.fn.strcharpart(query, 0, caret - 1) .. afterCaret()
					caret, index = caret - 1, 1
				end
			elseif #key == 1 and key:byte() >= 32 then
				query = beforeCaret() .. key .. afterCaret()
				caret, index = caret + 1, 1
			end
			render()
		end
	end)
	vim.paste = saved_paste
	pcall(vim.api.nvim_win_close, win, true)
	if not ok_loop then
		error(err)
	end

	local _, lnum = queryParts()

	if quickfix then
		-- Only path-like items belong in a quickfix list; help tags and keymaps do not.
		local entries = {}
		for _, item in ipairs(quickfix) do
			local path = vim.fn.fnamemodify(item, ":p")
			if vim.uv.fs_stat(path) then
				table.insert(entries, { filename = path, lnum = lnum or 1, col = 1 })
			end
		end
		if #entries == 0 then
			vim.notify("nothing to send to the quickfix list", vim.log.levels.WARN)
			return
		end
		vim.fn.setqflist({}, " ", { title = title, items = entries })
		vim.cmd.copen()
		return
	end

	if choice then
		on_choice(choice, lnum)
	end
end

vim.api.nvim_create_user_command("PackUpdate", function(o)
	local names = #o.fargs > 0 and o.fargs or nil
	vim.pack.update(names, { force = o.bang })
end, {
	nargs = "*",
	bang = true,
	desc = "update plugins; ! skips the review buffer",
	complete = function()
		return vim.tbl_map(function(plugin)
			return plugin.spec.name
		end, vim.pack.get())
	end,
})

local profiles = {}

profiles.builtin = function()
	return {
		files = function()
			pick("Files", listFiles(), editFile)
		end,
		buffers = function()
			pick("Buffers", listBuffers(), function(name, lnum)
				vim.cmd.buffer(vim.fn.fnameescape(name))
				gotoLine(lnum)
			end)
		end,
		oldfiles = function()
			pick("Old files", listOldfiles(), editFile)
		end,
		git = function(all)
			pick(gitTitle(all), listGitFiles(all), editFile)
		end,
		grep = ":silent grep! ",
		explorer = "<cmd>Lexplore<CR>",
		reveal = function()
			vim.cmd("Lexplore " .. vim.fn.fnameescape(currentDir()))
		end,
	}
end

profiles.telescope = function()
	local telescope = require("telescope")
	local t_actions = require("telescope.actions")
	local action_state = require("telescope.actions.state")

	-- Marked entries, or the one under the cursor when nothing is marked.
	local function sendToQuickfix(bufnr)
		if vim.tbl_isempty(action_state.get_current_picker(bufnr):get_multi_selection()) then
			t_actions.toggle_selection(bufnr)
		end
		t_actions.send_selected_to_qflist(bufnr)
		t_actions.open_qflist(bufnr)
	end

	-- Telescope's prompt is a real buffer, so Home/End do the caret work.
	local function feedKey(key)
		return function()
			vim.api.nvim_feedkeys(vim.keycode(key), "n", false)
		end
	end

	local shared = {
		["<C-q>"] = sendToQuickfix,
		["<C-x>"] = t_actions.select_all,
		-- <C-x> was the horizontal split; it marks all here, as in the builtin picker.
		["<C-s>"] = t_actions.select_horizontal,
		["<C-a>"] = feedKey("<Home>"),
		["<C-e>"] = feedKey("<End>"),
	}
	local insert = vim.tbl_extend("force", shared, {
		["<C-c>"] = function(bufnr)
			action_state.get_current_picker(bufnr):reset_prompt()
		end,
	})
	local square = { "─", "│", "─", "│", "┌", "┐", "┘", "└" }
	telescope.setup({
		defaults = { mappings = { i = insert, n = shared }, borderchars = square },
		extensions = {
			["ui-select"] = {
				-- The dropdown joins prompt and results with tees, so it needs its own set.
				require("telescope.themes").get_dropdown({
					borderchars = {
						prompt = { "─", "│", " ", "│", "┌", "┐", "│", "│" },
						results = { "─", "│", "─", "│", "├", "┤", "┘", "└" },
						preview = square,
					},
				}),
			},
		},
	})
	pcall(telescope.load_extension, "fzf")
	pcall(telescope.load_extension, "ui-select")
	require("neo-tree").setup({
		filesystem = {
			follow_current_file = { enabled = true },
			window = { mappings = { ["\\"] = "close_window" } },
		},
	})

	-- Telescope wipes the prompt buffer on close, so read the query on BufLeave.
	local function rememberQuery(picker_fn)
		local last_query = ""
		return function()
			picker_fn({
				default_text = last_query,
				attach_mappings = function(prompt_bufnr)
					vim.api.nvim_create_autocmd("BufLeave", {
						buffer = prompt_bufnr,
						once = true,
						callback = function()
							local line = vim.api.nvim_buf_get_lines(prompt_bufnr, 0, 1, false)[1] or ""
							last_query = line:sub(#vim.fn.prompt_getprompt(prompt_bufnr) + 1)
						end,
					})
					return true
				end,
			})
		end
	end

	local gitsigns = require("gitsigns")
	local hunk_signs = {
		add = { text = "+" },
		change = { text = "~" },
		delete = { text = "_" },
		topdelete = { text = "‾" },
		changedelete = { text = "~" },
		untracked = { text = "+" },
	}
	gitsigns.setup({
		signs = hunk_signs,
		signs_staged = hunk_signs,
		attach_to_untracked = true,
		on_attach = function(bufnr)
			local function bufMap(mode, lhs, rhs, desc)
				map(mode, lhs, rhs, { buffer = bufnr, desc = desc })
			end

			-- Diff mode keeps its own ]c and [c.
			bufMap("n", "]c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "]c", bang = true })
				else
					gitsigns.nav_hunk("next")
				end
			end, "git: next hunk")
			bufMap("n", "[c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "[c", bang = true })
				else
					gitsigns.nav_hunk("prev")
				end
			end, "git: previous hunk")
			bufMap("n", "<leader>p", gitsigns.preview_hunk_inline, "git: preview hunk")
			bufMap("n", "<leader>a", gitsigns.stage_hunk, "git: stage or unstage hunk")
			bufMap("x", "<leader>a", function()
				gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "git: stage or unstage selected lines")
			bufMap("n", "<leader>u", gitsigns.reset_hunk, "git: reset hunk")
			bufMap("x", "<leader>u", function()
				gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "git: reset selected lines")
			bufMap("n", "<leader>B", function()
				gitsigns.blame_line({ full = true })
			end, "git: blame line")
		end,
	})

	local builtin = require("telescope.builtin")
	local telescope_conf = require("telescope.config").values
	return {
		files = rememberQuery(builtin.find_files),
		buffers = builtin.buffers,
		grep = rememberQuery(builtin.live_grep),
		oldfiles = builtin.oldfiles,
		-- telescope's git_status binds <Tab> to stage/unstage, which would collide
		-- with marking, so build a plain picker over the same list.
		git = function(all)
			require("telescope.pickers")
				.new({}, {
					prompt_title = gitTitle(all),
					finder = require("telescope.finders").new_table({
						results = listGitFiles(all),
						entry_maker = require("telescope.make_entry").gen_from_file({}),
					}),
					sorter = telescope_conf.generic_sorter({}),
					previewer = telescope_conf.file_previewer({}),
				})
				:find()
		end,
		hunks = function(all)
			gitsigns.setqflist(all and "all" or 0, { open = false }, function()
				vim.schedule(function()
					builtin.quickfix({ prompt_title = all and "Hunks" or "Hunks: " .. vim.fn.expand("%:t") })
				end)
			end)
		end,
		explorer = "<cmd>Neotree toggle<CR>",
		reveal = function()
			vim.cmd(currentFile() and "Neotree reveal" or "Neotree show")
		end,
	}
end

local function setupUi(name)
	local build = profiles[name]
	if not build then
		vim.notify("unknown UI profile: " .. name, vim.log.levels.ERROR)
		return
	end

	local ok, actions = pcall(build)
	if not ok then
		vim.notify(("UI profile %s failed: %s"):format(name, actions), vim.log.levels.ERROR)
		return
	end

	map("n", "<leader><leader>", actions.files, { desc = "find: files" })
	map("n", "<leader>b", actions.buffers, { desc = "find: buffers" })
	map("n", "<leader>g", actions.grep, { desc = "find: grep" })
	map("n", "<leader>o", actions.oldfiles, { desc = "find: old files" })
	map("n", "<leader>m", function()
		actions.git(false)
	end, { desc = "git: modified files" })
	map("n", "<leader>M", function()
		actions.git(true)
	end, { desc = "git: modified files, untracked included" })
	if actions.hunks then
		map("n", "<leader>h", function()
			actions.hunks(false)
		end, { desc = "git: changed hunks in current file" })
		map("n", "<leader>H", function()
			actions.hunks(true)
		end, { desc = "git: changed hunks in all files" })
	end
	map("n", "<leader>e", actions.explorer, { desc = "explorer: open at cwd" })
	map("n", "\\", actions.reveal, { desc = "explorer: open at current file" })
end

setupUi(ui_profile)

-- ============================================================
-- BUFFER TABS
-- ============================================================
-- barbar with plugins; a 'tabline' of listed buffers without them. Both number tabs for <C-1>..<C-9>.

local function listedBuffers()
	return vim.tbl_filter(function(buf)
		return vim.bo[buf].buflisted and vim.api.nvim_buf_get_name(buf) ~= ""
	end, vim.api.nvim_list_bufs())
end

local goToBuffer, previousBuffer, nextBuffer

if use_plugins then
	vim.g.barbar_auto_setup = false
	require("barbar").setup({
		animation = false,
		-- Plain characters: the defaults are nerd-font glyphs.
		icons = {
			buffer_index = true,
			button = "x",
			filetype = { enabled = false },
			diagnostics = {
				[vim.diagnostic.severity.ERROR] = { enabled = true, icon = "E" },
				[vim.diagnostic.severity.HINT] = { enabled = false },
			},
			modified = { button = "+" },
			pinned = { button = "^", filename = true },
		},
		sidebar_filetypes = { ["neo-tree"] = true },
	})

	goToBuffer = function(index)
		vim.cmd("BufferGoto " .. index)
	end
	previousBuffer = "<cmd>BufferPrevious<CR>"
	nextBuffer = "<cmd>BufferNext<CR>"
	map("n", "<leader>x", "<cmd>BufferClose<CR>", { desc = "buffer: close" })
	map("n", "<leader>P", "<cmd>BufferPin<CR>", { desc = "buffer: pin or unpin" })
	map("n", "<leader>j", "<cmd>BufferPick<CR>", { desc = "buffer: jump by letter" })
else
	function _G.bufferTabClick(buf, _, button)
		if button == "m" then
			vim.cmd.bdelete(buf)
		else
			vim.api.nvim_set_current_buf(buf)
		end
	end

	function _G.bufferTabline()
		local buffers = listedBuffers()
		local name_count = {}
		for _, buf in ipairs(buffers) do
			local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
			name_count[name] = (name_count[name] or 0) + 1
		end

		local current = vim.api.nvim_get_current_buf()
		local tabs, current_index = {}, 1
		for index, buf in ipairs(buffers) do
			local path = vim.api.nvim_buf_get_name(buf)
			local name = vim.fn.fnamemodify(path, ":t")
			-- Two index.ts tabs are told apart by their folder.
			if name_count[name] > 1 then
				name = vim.fn.fnamemodify(path, ":h:t") .. "/" .. name
			end
			local text = (" %d %s%s "):format(index, name, vim.bo[buf].modified and " +" or "")
			local group = buf == current and "%#TabLineSel#" or "%#TabLine#"
			if buf == current then
				current_index = index
			end
			table.insert(tabs, {
				width = vim.fn.strdisplaywidth(text),
				format = ("%s%%%d@v:lua.bufferTabClick@%s%%X"):format(group, buf, (text:gsub("%%", "%%%%"))),
			})
		end
		if #tabs == 0 then
			return "%#TabLineFill#"
		end

		-- Grow outward from the current tab, so it stays on screen however many are open; 2 columns hold the < and > markers.
		local first, last = current_index, current_index
		local used, room = tabs[current_index].width, vim.o.columns - 2
		local grew = true
		while grew do
			grew = false
			if last < #tabs and used + tabs[last + 1].width <= room then
				last, used, grew = last + 1, used + tabs[last + 1].width, true
			end
			if first > 1 and used + tabs[first - 1].width <= room then
				first, used, grew = first - 1, used + tabs[first - 1].width, true
			end
		end

		local parts = { first > 1 and "%#TabLineFill#<" or "" }
		for index = first, last do
			table.insert(parts, tabs[index].format)
		end
		table.insert(parts, last < #tabs and "%#TabLineFill#%=>" or "%#TabLineFill#")
		return table.concat(parts)
	end

	vim.o.showtabline = 2
	vim.o.tabline = "%!v:lua.bufferTabline()"

	goToBuffer = function(index)
		local buf = listedBuffers()[index]
		if buf then
			vim.api.nvim_set_current_buf(buf)
		end
	end
	previousBuffer = "<cmd>bprevious<CR>"
	nextBuffer = "<cmd>bnext<CR>"
	map("n", "<leader>x", "<cmd>bdelete<CR>", { desc = "buffer: close" })
end

map("n", "<S-h>", previousBuffer, { desc = "buffer: previous (alias for `[b`)" })
map("n", "<S-l>", nextBuffer, { desc = "buffer: next (alias for `]b`)" })
-- Ctrl-digit only reaches Nvim from terminals with the kitty/CSI-u keyboard protocol.
for index = 1, 9 do
	map("n", ("<C-%d>"):format(index), function()
		goToBuffer(index)
	end, { desc = "buffer: go to tab " .. index })
end

-- ============================================================
-- EDITING
-- ============================================================
-- Formatting runs only on <leader>=; a save checks it instead and the statusline shows "unformatted".

if use_plugins then
	local conform = require("conform")
	local bun = { "bun_fmt" }
	conform.setup({
		formatters_by_ft = {
			typescript = bun,
			javascript = bun,
			html = bun,
			htmlangular = bun,
			scss = bun,
			css = bun,
			json = bun,
			lua = { "stylua" },
			sh = { "shfmt" },
		},
		-- PHP and Blade go to phpantom, which runs the project's Pint or php-cs-fixer, else mago.toml's rules.
		default_format_opts = { lsp_format = "fallback" },
		formatters = {
			bun_fmt = { command = "bun", args = { "fmt", "--stdin-filepath", "$FILENAME" }, stdin = true },
			stylua = { prepend_args = { "--no-editorconfig", "--indent-type", "Tabs" } },
		},
	})

	map({ "n", "x" }, "<leader>=", function()
		local buf = vim.api.nvim_get_current_buf()
		conform.format({ async = true }, function(err)
			if not err and vim.api.nvim_buf_is_valid(buf) then
				vim.b[buf].unformatted = false
				vim.cmd.redrawstatus()
			end
		end)
	end, { desc = "format: buffer or selection" })

	-- dry_run formats a copy and only reports whether anything would change.
	vim.api.nvim_create_autocmd("BufWritePost", {
		group = augroup("format-check"),
		callback = function(ev)
			local formatters, uses_lsp = conform.list_formatters_to_run(ev.buf)
			if #formatters == 0 and not uses_lsp then
				return
			end
			conform.format(
				{ bufnr = ev.buf, async = true, dry_run = true },
				function(err, did_edit)
					if vim.api.nvim_buf_is_valid(ev.buf) then
						vim.b[ev.buf].unformatted = not err and did_edit == true
						vim.cmd.redrawstatus()
					end
				end
			)
		end,
	})

	require("mini.align").setup()
	require("mini.pairs").setup()
	require("nvim-ts-autotag").setup()

	local grug_far = require("grug-far")
	grug_far.setup()
	map("n", "<leader>r", function()
		grug_far.open({ prefills = { search = vim.fn.expand("<cword>") } })
	end, { desc = "search: replace across files" })
	map("x", "<leader>r", function()
		grug_far.with_visual_selection()
	end, { desc = "search: replace selection across files" })

	-- The 256-colour cube and grey ramp are fixed by the terminal, unlike 0-15, so a hex value maps reliably.
	local function nearestCterm(r, g, b)
		local levels = { 0, 95, 135, 175, 215, 255 }
		local function level(value)
			local best = 1
			for i, l in ipairs(levels) do
				if math.abs(l - value) < math.abs(levels[best] - value) then
					best = i
				end
			end
			return best - 1
		end
		local function distance(rr, gg, bb)
			return (r - rr) ^ 2 + (g - gg) ^ 2 + (b - bb) ^ 2
		end

		local ri, gi, bi = level(r), level(g), level(b)
		local cube, cube_distance = 16 + 36 * ri + 6 * gi + bi, distance(levels[ri + 1], levels[gi + 1], levels[bi + 1])
		local grey_step = math.max(0, math.min(23, math.floor(((r + g + b) / 3 - 8) / 10 + 0.5)))
		local grey_value = 8 + 10 * grey_step
		if distance(grey_value, grey_value, grey_value) < cube_distance then
			return 232 + grey_step
		end
		return cube
	end

	-- mini.hipatterns only sets gui colours for hex values, which 'notermguicolors' never shows.
	local hex_groups = {}
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = augroup("hex-colours"),
		callback = function()
			hex_groups = {}
		end,
	})
	local function hexGroup(_, match)
		local hex = match:sub(2):lower()
		if #hex == 3 then
			hex = hex:gsub(".", "%0%0")
		end
		local group = "CfgHex" .. hex
		if not hex_groups[group] then
			local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
			local light = 0.299 * r + 0.587 * g + 0.114 * b > 140
			vim.api.nvim_set_hl(0, group, { ctermbg = nearestCterm(r, g, b), ctermfg = light and 16 or 231 })
			hex_groups[group] = true
		end
		return group
	end

	local function keyword(words, group)
		local patterns = vim.tbl_map(function(word)
			return "%f[%w]()" .. word .. "()%f[%W]"
		end, words)
		return { pattern = patterns, group = group }
	end
	require("mini.hipatterns").setup({
		highlighters = {
			fixme = keyword({ "FIXME", "FIX", "BUG" }, "MiniHipatternsFixme"),
			hack = keyword({ "HACK", "WARN", "WARNING", "PERF" }, "MiniHipatternsHack"),
			todo = keyword({ "TODO" }, "MiniHipatternsTodo"),
			note = keyword({ "NOTE", "INFO" }, "MiniHipatternsNote"),
			hex = { pattern = { "#%x%x%x%x%x%x%f[%X]", "#%x%x%x%f[%X]" }, group = hexGroup },
		},
	})

	local todo_regex = [[\v<(TODO|FIXME|FIX|BUG|HACK|WARN|WARNING|PERF|NOTE|INFO)>]]
	-- Replaces Nvim's default ]t/[t, which step through the tag stack.
	map("n", "]t", function()
		vim.fn.search(todo_regex, "W")
	end, { desc = "todo: next comment" })
	map("n", "[t", function()
		vim.fn.search(todo_regex, "bW")
	end, { desc = "todo: previous comment" })
	map("n", "<leader>T", function()
		require("telescope.builtin").grep_string({
			search = [[\b(TODO|FIXME|FIX|BUG|HACK|WARN|WARNING|PERF|NOTE|INFO)\b]],
			use_regex = true,
		})
	end, { desc = "todo: find in project" })
end

-- ============================================================
-- SESSIONS
-- ============================================================
-- One session per folder, saved on quit; <leader>L loads it back.

vim.o.sessionoptions = "buffers,curdir,folds,tabpages,winsize"

local function sessionFile()
	local dir = vim.fs.joinpath(vim.fn.stdpath("state"), "sessions")
	vim.fn.mkdir(dir, "p")
	return vim.fs.joinpath(dir, (vim.uv.cwd():gsub("[/\\:]", "%%")) .. ".vim")
end

vim.api.nvim_create_autocmd("VimLeavePre", {
	group = augroup("session"),
	callback = function()
		if #listedBuffers() == 0 then
			return
		end
		-- Sidebars, terminals and lists come back as empty windows, so leave them out.
		for _, win in ipairs(vim.api.nvim_list_wins()) do
			local buf = vim.api.nvim_win_get_buf(win)
			if vim.bo[buf].buftype ~= "" or vim.bo[buf].filetype == "neo-tree" then
				pcall(vim.api.nvim_win_close, win, true)
			end
		end
		vim.cmd.mksession({ vim.fn.fnameescape(sessionFile()), bang = true })
	end,
})

map("n", "<leader>L", function()
	local file = sessionFile()
	if not vim.uv.fs_stat(file) then
		vim.notify("no session for " .. vim.uv.cwd(), vim.log.levels.WARN)
		return
	end
	vim.cmd.source(vim.fn.fnameescape(file))
end, { desc = "session: load the last one for this folder" })

-- ============================================================
-- TESTS
-- ============================================================
-- vim-test builds the command; a terminal split runs it, so output keeps its colours and its failures can be read.

local test_term_buf

local function closeTest()
	if test_term_buf and vim.api.nvim_buf_is_valid(test_term_buf) then
		vim.api.nvim_buf_delete(test_term_buf, { force = true })
	end
end

-- Pest prints "at path:line" and numbered "2   path:line" frames, PHPUnit a bare "path:line", Vitest "❯ path:line:col".
local function parseFailures(lines, root)
	local failures, seen, message = {}, {}, nil
	for i, line in ipairs(lines) do
		if line:match("^%s*FAILE?D?%s") or line:match("^%d+%) ") then
			message = nil
			for j = i + 1, math.min(i + 3, #lines) do
				if vim.trim(lines[j]) ~= "" then
					message = vim.trim(lines[j])
					break
				end
			end
		end

		local path, lnum = line:match("^%s*at (%S+%.php):(%d+)%s*$")
		if not path then
			path, lnum = line:match("^%s*%d+%s+(%S+%.php):(%d+)%s*$")
		end
		if not path then
			path, lnum = line:match("^(%S+%.php):(%d+)%s*$")
		end
		if not path then
			path, lnum = line:match("^%s*❯ (%S+%.[jt]sx?):(%d+):%d+%s*$")
		end
		local dependency = path
			and (
				path:match("/vendor/")
				or path:match("/node_modules/")
				or path:match("^vendor/")
				or path:match("^node_modules/")
			)
		if path and not dependency then
			local full = vim.startswith(path, "/") and path or vim.fs.joinpath(root, path)
			local key = full .. ":" .. lnum
			if not seen[key] and vim.uv.fs_stat(full) then
				seen[key] = true
				table.insert(failures, { filename = full, lnum = tonumber(lnum), text = message or "failed" })
			end
		end
	end
	return failures
end

local test_failures = {}

local function setFailureList()
	vim.fn.setqflist({}, " ", { title = "Test failures", items = test_failures })
end

local function runTest(cmd)
	closeTest()
	test_failures = {}

	local root = vim.uv.cwd()
	vim.cmd("botright 15new")
	-- Raw stdout, not the terminal buffer: the buffer splits long paths across lines.
	local output = { "" }
	vim.fn.jobstart(cmd, {
		term = true,
		cwd = root,
		on_stdout = function(_, data)
			output[#output] = output[#output] .. data[1]
			for i = 2, #data do
				table.insert(output, data[i])
			end
		end,
		on_exit = function(_, code)
			vim.schedule(function()
				if code == 0 then
					return
				end
				local lines = vim.tbl_map(function(line)
					line = line:gsub("\27%].-\27\\", ""):gsub("\27%].-\7", "")
					return (line:gsub("\27%[[%d;?]*%a", ""):gsub("\r", ""))
				end, output)
				test_failures = parseFailures(lines, root)
				if #test_failures > 0 then
					setFailureList()
					vim.notify(("%d failure(s), <leader>tf jumps to the first"):format(#test_failures))
				end
			end)
		end,
	})
	test_term_buf = vim.api.nvim_get_current_buf()
	vim.cmd.wincmd("p")
end

-- Tests need the project's own packages, which a remote server without plugins does not have either.
if use_plugins then
	vim.g["test#custom_strategies"] = { split = runTest }
	vim.g["test#strategy"] = "split"
	-- ng is a project dependency, and its default watch mode never exits.
	vim.g["test#javascript#ngtest#executable"] = "node_modules/.bin/ng test"
	vim.g["test#javascript#ngtest#options"] = "--watch=false"

	map("n", "<leader>tt", "<cmd>TestFile<CR>", { desc = "test: run file" })
	map("n", "<leader>tr", "<cmd>TestNearest<CR>", { desc = "test: run nearest" })
	map("n", "<leader>tl", "<cmd>TestLast<CR>", { desc = "test: rerun last" })
	map("n", "<leader>tq", closeTest, { desc = "test: close output" })
	-- Rebuilt from the last run, so a grep in between does not lose the failures.
	map("n", "<leader>tf", function()
		if #test_failures == 0 then
			vim.notify("no test failures", vim.log.levels.WARN)
			return
		end
		setFailureList()
		vim.cmd.cfirst()
	end, { desc = "test: jump to first failure" })
end

-- ============================================================
-- KEYMAP CHEATSHEET
-- ============================================================
-- Every keymap records the id of the script that created it. A throwaway map
-- reveals this file's id, which is what separates our keys from the Nvim
-- defaults and from anything a plugin sets.
local config_sid = (function()
	local probe = "<Plug>(cfgKeymapProbe)"
	vim.keymap.set("n", probe, "<Nop>")
	local sid
	for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
		if m.lhs == probe then
			sid = m.sid
		end
	end
	pcall(vim.keymap.del, "n", probe)
	return sid
end)()

local function keymapEntries()
	local entries, seen = {}, {}
	for _, mode in ipairs({ "n", "i", "v", "t" }) do
		-- Buffer-local first: those shadow a global mapping on the same key.
		local maps = vim.api.nvim_buf_get_keymap(0, mode)
		vim.list_extend(maps, vim.api.nvim_get_keymap(mode))
		for _, m in ipairs(maps) do
			local key = mode .. m.lhs
			if m.sid == config_sid and m.desc and not seen[key] and not m.lhs:match("^<Plug>") then
				seen[key] = true
				local leader, prefix, lhs = vim.g.mapleader, "", m.lhs
				while leader and leader ~= "" and vim.startswith(lhs, leader) do
					prefix, lhs = prefix .. "<leader>", lhs:sub(#leader + 1)
				end
				lhs = prefix .. lhs
				table.insert(entries, { mode = mode, lhs = lhs, raw = m.lhs, desc = m.desc })
			end
		end
	end

	-- Sort by description so the "group: action" prefixes cluster related keys.
	table.sort(entries, function(a, b)
		if a.mode ~= b.mode then
			return a.mode < b.mode
		end
		if a.desc ~= b.desc then
			return a.desc < b.desc
		end
		return a.lhs < b.lhs
	end)
	return entries
end

local function showKeymaps()
	local entries = keymapEntries()
	local items, lookup = {}, {}
	for _, entry in ipairs(entries) do
		local item = ("%s  %-24s %s"):format(entry.mode, entry.lhs, entry.desc)
		table.insert(items, item)
		lookup[item] = entry
	end

	pick("Keymaps", items, function(item)
		local entry = lookup[item]
		if entry and entry.mode == "n" then
			vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(entry.raw, true, false, true), "m", false)
		end
	end)
end

map("n", "<leader>?", function()
	local ok, builtin = pcall(require, "telescope.builtin")
	if ok then
		builtin.keymaps({ show_plug = false })
	else
		showKeymaps()
	end
end, { desc = "help: keymap cheatsheet" })

-- ============================================================
-- TREESITTER
-- ============================================================
-- Nvim ships parsers for c, lua, markdown, query, vim and vimdoc. The rest are
-- fetched and compiled by nvim-treesitter; `:PackUpdate` refreshes the plugin
-- and the PackChanged hook in PLUGINS rebuilds the grammars.
local treesitter_parsers = {
	"bash",
	"css",
	"diff",
	"dockerfile",
	"html",
	"javascript",
	"jsdoc",
	"json",
	"regex",
	"scss",
	"sql",
	"toml",
	"xml",
	"yaml",

	-- Laravel: blade injects html and php, and php leans on php_only
	"blade",
	"php",
	"php_only",
	"phpdoc",

	-- Angular: templates plus the TypeScript side
	"angular",
	"tsx",
	"typescript",
}

-- Without the CLI every parser fails to build, one error each.
if vim.fn.executable("tree-sitter") == 1 then
	require("nvim-treesitter").install(treesitter_parsers)
else
	vim.notify("tree-sitter CLI not found: parsers not installed", vim.log.levels.WARN)
end

-- Nvim gives an Angular template the "htmlangular" filetype, recognised from
-- markers like *ngIf or @if rather than the file name, and it has no parser of
-- that name; the angular grammar is the one that parses it.
vim.treesitter.language.register("angular", "htmlangular")

-- Content markers miss a template that only interpolates, so trust the project instead.
vim.filetype.add({
	pattern = {
		[".*%.html"] = function(path)
			if vim.fs.root(path, "angular.json") then
				return "htmlangular"
			end
		end,
	},
})

vim.api.nvim_create_autocmd("FileType", {
	group = augroup("treesitter"),
	callback = function(ev)
		local size = vim.api.nvim_buf_get_offset(ev.buf, vim.api.nvim_buf_line_count(ev.buf))
		if size > 512 * 1024 then
			return
		end
		if not pcall(vim.treesitter.start, ev.buf) then
			return
		end

		-- indentexpr returns a column count, which 'noexpandtab' writes as tabs,
		-- and the module reads vim.fn.shiftwidth() so shiftwidth=0 resolves to
		-- tabstop. Only take over where the grammar ships an indents query.
		local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype)
		if lang and vim.treesitter.query.get(lang, "indents") then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})

-- vim: ts=4 sw=4 noet
