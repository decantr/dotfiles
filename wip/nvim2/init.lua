-- Single-file Neovim config. Built-ins first, plugins only when nothing built in does the job.
-- Tabs everywhere. See `:help lua-guide`, `:help nvim-defaults`, `:help vim.pack`.

-- ============================================================
-- OPTIONS
-- ============================================================

vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.have_nerd_font = false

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
vim.o.winborder = "rounded"
vim.o.pumheight = 12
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

-- Built-in completion, driven by the LSP client. See `:help ins-completion`.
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

-- Deferred because reading the system clipboard on startup is slow.
vim.schedule(function()
	vim.o.clipboard = "unnamedplus"
end)

-- true: render via cterm so every colour comes from the terminal palette and follows it automatically
-- false: lunaperche's own gui palette, with the fixes below for groups it leaves undefined
local use_terminal_colors = true

-- lunaperche leaves the float groups unset and inverts StatusLine, so patch both on every load.
local function fillGaps()
	local function hlOf(name)
		return vim.api.nvim_get_hl(0, { name = name, link = false })
	end

	local normal, separator = hlOf("Normal"), hlOf("WinSeparator")
	local menu, dim = hlOf("Pmenu"), hlOf("NonText")

	vim.api.nvim_set_hl(0, "NormalFloat", { link = "Normal" })
	-- lunaperche gives WinSeparator a solid grey bg, which a float border must not inherit
	vim.api.nvim_set_hl(0, "FloatBorder", { fg = separator.fg, bg = normal.bg })
	vim.api.nvim_set_hl(0, "FloatTitle", { fg = normal.fg, bg = normal.bg, bold = true })
	vim.api.nvim_set_hl(0, "StatusLine", { fg = normal.fg, bg = menu.bg })
	vim.api.nvim_set_hl(0, "StatusLineNC", { fg = dim.fg, bg = menu.bg })
end

local function fillTermGaps()
	-- 0 and 15 are the terminal's own background and foreground, so a panel needs one of the mid greys
	local panel = vim.o.background == "light" and 7 or 8

	-- default leaves these two cterm-less, so with termguicolors off they render as plain body text
	vim.api.nvim_set_hl(0, "Whitespace", { ctermfg = 8 })
	vim.api.nvim_set_hl(0, "CursorLine", { ctermbg = panel })
	-- default picks Visual's cterm pair from &background, so a mismatched palette hides it; reverse cannot
	vim.api.nvim_set_hl(0, "Visual", { cterm = { reverse = true } })

	-- default inverts Pmenu and colours the float groups in gui only, so popups invert or vanish
	for _, group in ipairs({ "Pmenu", "PmenuSbar", "NormalFloat", "FloatBorder" }) do
		vim.api.nvim_set_hl(0, group, { ctermfg = 0, ctermbg = panel })
	end
	vim.api.nvim_set_hl(0, "FloatTitle", { ctermfg = 0, ctermbg = panel, cterm = { bold = true } })
	vim.api.nvim_set_hl(0, "PmenuSel", { ctermfg = 0, ctermbg = 15, cterm = { bold = true } })
	vim.api.nvim_set_hl(0, "PmenuThumb", { ctermbg = 15 })
end

-- "default" is the only built-in that stays inside ANSI 0-15 and leaves Normal's bg unset
local scheme = use_terminal_colors and "default" or "lunaperche"

vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("theme_fill_gaps", { clear = true }),
	pattern = scheme,
	callback = use_terminal_colors and fillTermGaps or fillGaps,
})

if use_terminal_colors then
	vim.o.termguicolors = false
end

pcall(vim.cmd.colorscheme, scheme)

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

-- Buffer value first, so a file from another repo is reported correctly;
-- the cwd value keeps netrw, help and empty buffers from going blank.
function _G.statusGit()
	local parts = {}
	local branch = vim.b.git_branch or vim.g.git_branch
	if branch then
		table.insert(parts, "@" .. branch)
	end

	local diff = vim.b.git_diff
	if diff then
		for _, item in ipairs({ { "+", diff.added }, { "~", diff.changed }, { "-", diff.removed } }) do
			if item[2] > 0 then
				table.insert(parts, item[1] .. item[2])
			end
		end
	end
	return table.concat(parts, " ")
end

vim.o.statusline = table.concat({
	" %<%f %h%m%r",
	"%=",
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

-- ============================================================
-- AUTOCOMMANDS
-- ============================================================

local function augroup(name)
	return vim.api.nvim_create_augroup("cfg." .. name, { clear = true })
end

-- Checked on InsertEnter because an LSP can attach late; LSP and prompt buffers (Telescope) skip it.
vim.api.nvim_create_autocmd("InsertEnter", {
	group = augroup("completion"),
	callback = function(ev)
		local has_lsp = #vim.lsp.get_clients({ bufnr = ev.buf, method = "textDocument/completion" }) > 0
		vim.bo[ev.buf].autocomplete = vim.bo[ev.buf].buftype == "" and not has_lsp
	end,
})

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

-- Async so a slow repo never blocks entering a buffer.
local function readBranch(dir, apply)
	vim.system({ "git", "-C", dir, "branch", "--show-current" }, { text = true }, function(res)
		local branch = vim.trim(res.stdout or "")
		vim.schedule(function()
			apply((res.code == 0 and branch ~= "") and branch or nil)
			vim.cmd.redrawstatus()
		end)
	end)
end

local function updateBranch(buf)
	readBranch(vim.uv.cwd(), function(branch)
		vim.g.git_branch = branch
	end)

	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" or vim.bo[buf].buftype ~= "" or vim.uv.fs_stat(name) == nil then
		return
	end
	readBranch(vim.fs.dirname(name), function(branch)
		if vim.api.nvim_buf_is_valid(buf) then
			vim.b[buf].git_branch = branch
		end
	end)
end
local git_ns = vim.api.nvim_create_namespace("cfg.git")

-- Diff against HEAD, not the index, so staging a change does not blank the gutter.
-- Signs are only stale between an edit and the next write, because git reads the
-- file from disk. `:help @@` hunk header:
--   @@ -old_start,old_count +new_start,new_count @@
local function applyGitSigns(buf, signs, counts)
	vim.schedule(function()
		if not vim.api.nvim_buf_is_valid(buf) then
			return
		end
		vim.api.nvim_buf_clear_namespace(buf, git_ns, 0, -1)
		vim.b[buf].git_diff = counts
		vim.cmd.redrawstatus()

		local last = vim.api.nvim_buf_line_count(buf)
		for _, sign in ipairs(signs or {}) do
			if sign[1] <= last then
				vim.api.nvim_buf_set_extmark(buf, git_ns, sign[1] - 1, 0, {
					sign_text = sign[2],
					sign_hl_group = sign[3],
				})
			end
		end
	end)
end

-- git knows nothing about an untracked file, so treat every line as new.
local function markUntracked(buf)
	vim.schedule(function()
		if not vim.api.nvim_buf_is_valid(buf) then
			return
		end
		local signs = {}
		for lnum = 1, vim.api.nvim_buf_line_count(buf) do
			table.insert(signs, { lnum, "+", "Added" })
		end
		applyGitSigns(buf, signs, { added = #signs, changed = 0, removed = 0 })
	end)
end

local function updateGitSigns(buf)
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" or vim.bo[buf].buftype ~= "" or vim.uv.fs_stat(name) == nil then
		return
	end

	local dir = vim.fs.dirname(name)
	local cmd = { "git", "-C", dir, "--no-pager", "diff", "HEAD", "--no-color", "--no-ext-diff", "-U0", "--", name }
	vim.system(cmd, { text = true }, function(res)
		if res.code ~= 0 then
			return applyGitSigns(buf, {}, nil)
		end

		local stdout = res.stdout or ""
		if vim.trim(stdout) == "" then
			-- Either the file matches HEAD or git has never seen it; only one of
			-- those deserves signs, so ask before clearing.
			vim.system({ "git", "-C", dir, "ls-files", "--error-unmatch", "--", name }, { text = true }, function(tracked)
				if tracked.code == 0 then
					applyGitSigns(buf, {}, { added = 0, changed = 0, removed = 0 })
				else
					markUntracked(buf)
				end
			end)
			return
		end

		local signs = {}
		local counts = { added = 0, changed = 0, removed = 0 }
		for _, line in ipairs(vim.split(stdout, "\n", { trimempty = true })) do
			local old_count, new_start, new_count = line:match("^@@ %-%d+,?(%d*) %+(%d+),?(%d*) @@")
			if new_start then
				old_count = tonumber(old_count) or 1
				new_start = tonumber(new_start)
				new_count = tonumber(new_count) or 1

				if new_count == 0 then
					counts.removed = counts.removed + old_count
					table.insert(signs, { math.max(new_start, 1), "_", "Removed" })
				else
					local added = old_count == 0
					if added then
						counts.added = counts.added + new_count
					else
						counts.changed = counts.changed + new_count
					end
					for lnum = new_start, new_start + new_count - 1 do
						table.insert(signs, { lnum, added and "+" or "~", added and "Added" or "Changed" })
					end
				end
			end
		end

		applyGitSigns(buf, signs, counts)
	end)
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, {
	group = augroup("git"),
	callback = function(ev)
		updateBranch(ev.buf)
		updateGitSigns(ev.buf)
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
	float = { border = "rounded", source = "if_many", max_width = 80 },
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

-- phpantom runs PHPStan only on save, and drops a save that arrives before its index is built.
local phpantom_indexed = {}

local function requestPhpstan(client, bufnr)
	if not vim.bo[bufnr].modified then
		client:notify("textDocument/didSave", { textDocument = { uri = vim.uri_from_bufnr(bufnr) } })
	end
end

vim.api.nvim_create_autocmd("LspProgress", {
	group = augroup("phpantom"),
	pattern = "end",
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client or ev.data.params.token ~= "phpantom/full-index" or phpantom_indexed[client.id] then
			return
		end
		phpantom_indexed[client.id] = true
		for bufnr in pairs(client.attached_buffers) do
			requestPhpstan(client, bufnr)
		end
	end,
})

---@type table<string, vim.lsp.Config>
local servers = {
	-- Attached to blade for imports and class hover in Livewire single-file
	-- components; 0.10.0 skips .blade.php by extension, so members stay unresolved.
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
		on_attach = function(client, bufnr)
			if phpantom_indexed[client.id] then
				requestPhpstan(client, bufnr)
			end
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
			local res = vim.system({ "mise", "where", "npm:typescript" }, { text = true }):wait()
			if res.code == 0 then
				params.initializationOptions = vim.tbl_deep_extend("force", params.initializationOptions or {}, {
					tsserver = { fallbackPath = vim.fs.joinpath(vim.trim(res.stdout), "node_modules", "typescript", "lib") },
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
		root_markers = { "mise.toml" } ,
	},
}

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
		if vim.list_contains(provider.triggerCharacters or {}, char)
			or vim.list_contains(provider.retriggerCharacters or {}, char) then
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
				local lines, hl = vim.lsp.util.convert_signature_help_to_markdown_lines(result, vim.bo[buf].filetype, triggers)
				if lines and #lines > 0 then
					local float_buf = vim.lsp.util.open_floating_preview(lines, "markdown", {
						focus = false,
						anchor_bias = "above",
						close_events = { "InsertLeave" },
					})
					if hl then
						vim.hl.range(float_buf, signature_ns, "LspSignatureActiveParameter", { hl[1], hl[2] }, { hl[3], hl[4] })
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

		if client:supports_method("textDocument/completion") then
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
			map("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "lsp: go to definition (alias for `<C-]>`)" })
		end

		if client:supports_method("textDocument/declaration") then
			map("n", "gD", vim.lsp.buf.declaration, { buffer = ev.buf, desc = "lsp: go to declaration" })
		end

		if client:supports_method("textDocument/signatureHelp") then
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
-- Four interchangeable profiles behind one switch, all bound to the same keys.
-- Choose with `NVIM_UI=fzf ./run.sh`, `:UiProfile mini`, or the default below.
-- Only the active profile downloads plugins, so "builtin" stays dependency free.
--
--   builtin    matchfuzzy float picker + netrw sidebar   0 plugins
--   mini       mini.pick + mini.files                    2 plugins, pure lua
--   fzf        fzf-lua + oil.nvim                        2 plugins + fzf binary
--   telescope  telescope + neo-tree                      6 plugins + make

local ui_profile = vim.env.NVIM_UI or "telescope"

local function gh(repo)
	return "https://github.com/" .. repo
end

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

-- One entry per hunk of `git diff HEAD`, formatted as 'path:lnum  mark text' so
-- the query matches a file name, a line number or the changed line itself.
-- Untracked files have no diff, so they never show up here.
local function listHunks(file)
	local root = gitRoot()
	if not root then
		return {}
	end

	local cmd = { "git", "-C", root, "--no-pager", "diff", "HEAD", "--no-color", "--no-ext-diff", "-U0" }
	if file then
		vim.list_extend(cmd, { "--", file })
	end
	local res = vim.system(cmd, { text = true }):wait()

	local out, path, hunk = {}, nil, nil
	for _, line in ipairs(vim.split(res.stdout or "", "\n", { trimempty = true })) do
		if vim.startswith(line, "+++ ") then
			-- A deleted file reads '+++ /dev/null': no path, so no line to jump to.
			local file = line:match('^%+%+%+ "?b/(.-)"?$')
			path, hunk = file and vim.fn.fnamemodify(vim.fs.joinpath(root, file), ":.") or nil, nil
		elseif vim.startswith(line, "@@") then
			hunk = nil
			local old_count, new_start, new_count = line:match("^@@ %-%d+,?(%d*) %+(%d+),?(%d*) @@")
			if path and new_start then
				old_count = tonumber(old_count) or 1
				new_count = tonumber(new_count) or 1
				local mark = "~"
				if new_count == 0 then
					mark = "_"
				elseif old_count == 0 then
					mark = "+"
				end
				hunk = { path = path, lnum = math.max(tonumber(new_start), 1), mark = mark, text = "" }
				table.insert(out, hunk)
			end
		elseif hunk and hunk.text == "" and line:match("^[+-]") then
			hunk.text = vim.trim(line:sub(2))
		end
	end

	local items = {}
	for _, h in ipairs(out) do
		table.insert(items, ("%s:%d  %s %s"):format(h.path, h.lnum, h.mark, h.text))
	end
	return items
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

-- A picker in ~50 lines: read keys with getcharstr(), filter with matchfuzzy().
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
		border = "rounded",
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
			-- A hunk carries its own 'path:lnum' prefix; a plain file does not.
			local name, at = item:match("^(.-):(%d+)")
			local path = name and vim.fn.fnamemodify(name, ":p")
			if not (path and vim.uv.fs_stat(path)) then
				path, at = vim.fn.fnamemodify(item, ":p"), nil
			end
			if vim.uv.fs_stat(path) then
				table.insert(entries, { filename = path, lnum = tonumber(at) or lnum or 1, col = 1 })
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

local function pickHunks(all)
	local file
	if not all then
		file = currentFile()
		if not file then
			vim.notify("no file in this buffer", vim.log.levels.WARN)
			return
		end
	end

	pick(all and "Hunks" or "Hunks: " .. vim.fn.fnamemodify(file, ":t"), listHunks(file), function(item)
		local path, lnum = item:match("^(.-):(%d+)  ")
		if path then
			editFile(path, tonumber(lnum))
		end
	end)
end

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

profiles.mini = function()
	vim.pack.add({ gh("nvim-mini/mini.pick"), gh("nvim-mini/mini.files") })

	local picker = require("mini.pick")
	local files = require("mini.files")
	picker.setup({
		mappings = {
			mark = "<Tab>",
			mark_all = "<C-x>",
			-- <Tab> is mini's own toggle_preview; move it aside or the two collide.
			toggle_preview = "<C-y>",
			-- mini moves the caret one step at a time, so jump by feeding N steps.
			caret_start = {
				char = "<C-a>",
				func = function()
					local steps = picker.get_picker_state().caret - 1
					if steps > 0 then
						vim.api.nvim_input(string.rep("<Left>", steps))
					end
				end,
			},
			caret_end = {
				char = "<C-e>",
				func = function()
					local steps = #picker.get_picker_query() - picker.get_picker_state().caret + 1
					if steps > 0 then
						vim.api.nvim_input(string.rep("<Right>", steps))
					end
				end,
			},
			-- Replaces choose_marked's <M-CR>: macOS terminals eat Alt chords.
			to_quickfix = {
				char = "<C-q>",
				func = function()
					local matches = picker.get_picker_matches() or {}
					local items = matches.marked
					if not items or #items == 0 then
						items = matches.current and { matches.current } or {}
					end
					if #items == 0 then
						return
					end
					picker.default_choose_marked(items)
					return true
				end,
			},
		},
	})
	files.setup({ windows = { preview = true } })
	vim.ui.select = picker.ui_select

	return {
		files = picker.builtin.files,
		buffers = picker.builtin.buffers,
		grep = picker.builtin.grep_live,
		oldfiles = function()
			picker.start({ source = { items = listOldfiles(), name = "Old files" } })
		end,
		git = function(all)
			picker.start({ source = { items = listGitFiles(all), name = gitTitle(all) } })
		end,
		explorer = function()
			if not files.close() then
				files.open(vim.uv.cwd())
			end
		end,
		reveal = function()
			-- Given a file, mini.files opens its directory with the cursor on it.
			files.open(currentFile() or vim.uv.cwd())
		end,
	}
end

profiles.fzf = function()
	vim.pack.add({ gh("ibhagwan/fzf-lua"), gh("stevearc/oil.nvim") })

	local fzf = require("fzf-lua")

	-- setup() replaces these tables rather than merging, so extend the defaults
	-- by hand. fzf binds <Tab>/<S-Tab> itself whenever --multi is on.
	local fzf_defaults = require("fzf-lua.defaults").defaults
	fzf.setup({
		"default",
		-- fzf's own ctrl-a/ctrl-e are beginning/end-of-line; leave them alone.
		keymap = {
			fzf = vim.tbl_extend("force", fzf_defaults.keymap.fzf, { ["ctrl-x"] = "select-all" }),
		},
		actions = {
			files = vim.tbl_extend("force", fzf_defaults.actions.files, {
				["ctrl-q"] = require("fzf-lua.actions").file_sel_to_qf,
			}),
		},
	})
	fzf.register_ui_select()
	require("oil").setup({ view_options = { show_hidden = true } })

	return {
		files = fzf.files,
		buffers = fzf.buffers,
		grep = fzf.live_grep,
		oldfiles = fzf.oldfiles,
		-- fzf's own git_status binds ctrl-x to `git reset`, which would collide
		-- with mark-all, so drive a plain list through the file actions instead.
		git = function(all)
			fzf.fzf_exec(listGitFiles(all), {
				prompt = gitTitle(all) .. "> ",
				actions = fzf.config.globals.actions.files,
				previewer = "builtin",
				-- fzf_exec is single-select unless asked otherwise.
				fzf_opts = { ["--multi"] = true },
			})
		end,
		explorer = function()
			-- oil defaults to the current file's directory; the others start at cwd.
			require("oil").open(vim.uv.cwd())
		end,
		reveal = function()
			require("oil").open_float(currentDir())
		end,
	}
end

profiles.telescope = function()
	vim.pack.add({
		gh("nvim-lua/plenary.nvim"),
		gh("MunifTanjim/nui.nvim"),
		gh("nvim-telescope/telescope.nvim"),
		gh("nvim-telescope/telescope-ui-select.nvim"),
		gh("nvim-telescope/telescope-fzf-native.nvim"),
		gh("nvim-neo-tree/neo-tree.nvim"),
	})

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
		-- <C-x> was the horizontal split; move it to match mini and fzf.
		["<C-s>"] = t_actions.select_horizontal,
		["<C-a>"] = feedKey("<Home>"),
		["<C-e>"] = feedKey("<End>"),
	}
	telescope.setup({
		defaults = { mappings = { i = shared, n = shared } },
		extensions = { ["ui-select"] = { require("telescope.themes").get_dropdown() } },
	})
	pcall(telescope.load_extension, "fzf")
	pcall(telescope.load_extension, "ui-select")
	require("neo-tree").setup({
		filesystem = { window = { mappings = { ["\\"] = "close_window" } } },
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

	ui_profile = name
	map("n", "<leader><leader>", actions.files, { desc = "find: files" })
	map("n", "<leader>f", actions.files, { desc = "find: files (alias for `<leader><leader>`)" })
	map("n", "<leader>b", actions.buffers, { desc = "find: buffers" })
	map("n", "<leader>g", actions.grep, { desc = "find: grep" })
	map("n", "<leader>o", actions.oldfiles, { desc = "find: old files" })
	map("n", "<leader>m", function()
		actions.git(false)
	end, { desc = "git: modified files" })
	map("n", "<leader>M", function()
		actions.git(true)
	end, { desc = "git: modified files, untracked included" })
	map("n", "<leader>h", function()
		pickHunks(false)
	end, { desc = "git: changed hunks in current file" })
	map("n", "<leader>H", function()
		pickHunks(true)
	end, { desc = "git: changed hunks in all files" })
	map("n", "<leader>e", actions.explorer, { desc = "explorer: open at cwd" })
	map("n", "\\", actions.reveal, { desc = "explorer: open at current file" })
end

vim.api.nvim_create_user_command("UiProfile", function(o)
	if o.args == "" then
		vim.notify("UI profile: " .. ui_profile)
		return
	end
	setupUi(o.args)
end, {
	nargs = "?",
	desc = "show or switch the picker/explorer profile",
	complete = function()
		return vim.tbl_keys(profiles)
	end,
})

setupUi(ui_profile)

-- ============================================================
-- NETRW
-- ============================================================
-- `r` toggles this at runtime; pin it so every session starts the same way.
vim.g.netrw_sort_direction = "normal"

local function previewWindow()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.wo[win].previewwindow then
			return win
		end
	end
end

vim.api.nvim_create_autocmd("FileType", {
	group = augroup("netrw"),
	pattern = "netrw",
	callback = function(ev)
		local opts = { buffer = ev.buf, silent = true }

		-- In tree view <CR> only expands a directory in place, so split the two:
		-- <CR> descends (resets the tree top), <Tab> keeps the expand/collapse.
		vim.keymap.set("n", "<CR>", function()
			local line = vim.api.nvim_get_current_line()
			if line:match("%.%./%s*$") then
				return "-"
			end
			return line:match("/%s*$") and "gn" or "<Plug>NetrwLocalBrowseCheck"
		end, vim.tbl_extend("force", opts, { expr = true, remap = true, desc = "netrw: descend or open" }))

		vim.keymap.set("n", "<Tab>", "<Plug>NetrwLocalBrowseCheck", vim.tbl_extend("force", opts, {
			remap = true,
			desc = "netrw: expand or collapse (alias for netrw's `<CR>`)",
		}))

		-- netrw only opens the preview; make the same key close it again.
		vim.keymap.set("n", "p", function()
			local win = previewWindow()
			if win then
				vim.api.nvim_win_close(win, false)
				return
			end
			local word = vim.fn["netrw#Call"]("NetrwGetWord")
			vim.fn["netrw#Call"]("NetrwPreview", vim.fn["netrw#Call"]("NetrwBrowseChgDir", 1, word, 1, 1))
		end, vim.tbl_extend("force", opts, { desc = "netrw: toggle preview" }))

		-- netrw claims <C-l> for refresh, which shadows the global window motion.
		vim.keymap.set("n", "<C-l>", "<C-w><C-l>", vim.tbl_extend("force", opts, { desc = "netrw: focus right window (alias for `<C-w>l`)" }))
		vim.keymap.set("n", "<C-r>", "<Plug>NetrwRefresh", vim.tbl_extend("force", opts, {
			remap = true,
			desc = "netrw: refresh listing (alias for netrw's `<C-l>`)",
		}))
	end,
})

-- ============================================================
-- TESTS
-- ============================================================
-- Runs in a terminal split, so output keeps its colours and the run can be read after.

local last_test, test_term_buf

-- Pest filters on the description, phpunit on the method name.
local function nearestTestName(buf, lnum)
	for i = lnum, 1, -1 do
		local line = vim.api.nvim_buf_get_lines(buf, i - 1, i, false)[1]
		local _, name = line:match("^%s*it%s*%(%s*(['\"])(.-)%1")
		if not name then
			_, name = line:match("^%s*test%s*%(%s*(['\"])(.-)%1")
		end
		name = name or line:match("function%s+(test[%w_]*)%s*%(")
		if name then
			return name
		end
	end
end

local function phpTestCommand(buf, root, scope)
	local runner = vim.uv.fs_stat(vim.fs.joinpath(root, "vendor/bin/pest")) and "vendor/bin/pest" or "vendor/bin/phpunit"
	local file = vim.fs.relpath(root, vim.api.nvim_buf_get_name(buf))
	local cmd = { runner, file }
	-- Refusing here keeps last_test pointing at a real test when the wrong file is focused.
	if not nearestTestName(buf, vim.api.nvim_buf_line_count(buf)) then
		return nil, "no tests in this file"
	end
	if scope == "nearest" then
		local name = nearestTestName(buf, vim.api.nvim_win_get_cursor(0)[1])
		if not name then
			return nil, "no test above the cursor"
		end
		vim.list_extend(cmd, { "--filter", vim.fn.escape(name, "\\^$.*+?()[]{}|/") })
	end
	return cmd
end

local function closeTest()
	if test_term_buf and vim.api.nvim_buf_is_valid(test_term_buf) then
		vim.api.nvim_buf_delete(test_term_buf, { force = true })
	end
end

local function runTest(test)
	closeTest()

	vim.cmd("botright 15new")
	vim.fn.jobstart(test.cmd, { term = true, cwd = test.root })
	test_term_buf = vim.api.nvim_get_current_buf()
	vim.cmd.wincmd("p")
	last_test = test
end

local function testScope(scope)
	return function()
		local buf = vim.api.nvim_get_current_buf()
		if vim.bo[buf].filetype ~= "php" then
			vim.notify("no test runner for " .. vim.bo[buf].filetype, vim.log.levels.WARN)
			return
		end

		local root = vim.fs.root(buf, "composer.json")
		if not root then
			vim.notify("no composer.json above this file", vim.log.levels.WARN)
			return
		end

		local cmd, err = phpTestCommand(buf, root, scope)
		if not cmd then
			vim.notify(err, vim.log.levels.WARN)
			return
		end
		runTest({ cmd = cmd, root = root })
	end
end

map("n", "<leader>tt", testScope("file"), { desc = "test: run file" })
map("n", "<leader>tr", testScope("nearest"), { desc = "test: run nearest above cursor" })
map("n", "<leader>tl", function()
	if not last_test then
		vim.notify("no test has run yet", vim.log.levels.WARN)
		return
	end
	runTest(last_test)
end, { desc = "test: rerun last" })
map("n", "<leader>tq", closeTest, { desc = "test: close output" })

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

map("n", "<leader>?", showKeymaps, { desc = "help: keymap cheatsheet" })

-- ============================================================
-- TREESITTER
-- ============================================================
-- Nvim ships parsers for c, lua, markdown, query, vim and vimdoc. The rest are
-- fetched and compiled by nvim-treesitter; `:lua vim.pack.update()` refreshes
-- the plugin and the PackChanged hook above rebuilds the grammars.
vim.pack.add({ { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" } })

require("nvim-treesitter").install({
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
})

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
