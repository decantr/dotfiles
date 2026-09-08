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
vim.o.signcolumn = "number"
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
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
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
vim.o.completeopt = "menuone,noselect,popup,fuzzy"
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

pcall(vim.cmd.colorscheme, "lunaperche")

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

function _G.statusBranch()
	local branch = vim.b.git_branch
	return branch and ("@" .. branch) or ""
end

vim.o.statusline = table.concat({
	" %<%f %h%m%r",
	"%=",
	"%{v:lua.statusDiagnostics()}",
	"  %{v:lua.statusBranch()}",
	"  %{&filetype}",
	"  %l:%v %P ",
})

-- ============================================================
-- KEYMAPS
-- ============================================================
-- Nvim already maps grn, gra, grr, gri, gO, K, [d, ]d, [q, ]q and more.
-- See `:help default-mappings` and `:help lsp-defaults` before adding here.

local map = vim.keymap.set

map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "clear search highlight" })

map("n", "<C-h>", "<C-w><C-h>", { desc = "focus left window" })
map("n", "<C-j>", "<C-w><C-j>", { desc = "focus lower window" })
map("n", "<C-k>", "<C-w><C-k>", { desc = "focus upper window" })
map("n", "<C-l>", "<C-w><C-l>", { desc = "focus right window" })

map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "leave terminal mode" })

map("n", "<leader>e", "<cmd>Explore<CR>", { desc = "file explorer" })
map("n", "<leader>f", ":find ", { desc = "find file" })
map("n", "<leader>b", ":buffer ", { desc = "switch buffer" })
map("n", "<leader>g", ":silent grep! ", { desc = "grep into quickfix" })
map("n", "<leader>s", ":%s/\\<<C-r><C-w>\\>//g<Left><Left>", { desc = "substitute word under cursor" })
map("n", "<leader>q", vim.diagnostic.setloclist, { desc = "diagnostics to loclist" })
map("n", "<leader>w", "<cmd>write<CR>", { desc = "write buffer" })

map({ "n", "v" }, "<leader>=", function()
	vim.lsp.buf.format({ async = true })
end, { desc = "format buffer" })

map("i", "<C-Space>", function()
	vim.lsp.completion.get()
end, { desc = "trigger completion" })

-- ============================================================
-- AUTOCOMMANDS
-- ============================================================

local function augroup(name)
	return vim.api.nvim_create_augroup("cfg." .. name, { clear = true })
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

vim.api.nvim_create_autocmd("FileType", {
	group = augroup("treesitter"),
	callback = function(ev)
		local size = vim.api.nvim_buf_get_offset(ev.buf, vim.api.nvim_buf_line_count(ev.buf))
		if size > 512 * 1024 then
			return
		end
		pcall(vim.treesitter.start, ev.buf)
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
local function updateBranch(buf)
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" or vim.bo[buf].buftype ~= "" then
		return
	end
	vim.system({ "git", "-C", vim.fs.dirname(name), "branch", "--show-current" }, { text = true }, function(res)
		vim.schedule(function()
			if not vim.api.nvim_buf_is_valid(buf) then
				return
			end
			local branch = vim.trim(res.stdout or "")
			vim.b[buf].git_branch = (res.code == 0 and branch ~= "") and branch or nil
			vim.cmd.redrawstatus()
		end)
	end)
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, {
	group = augroup("branch"),
	callback = function(ev)
		updateBranch(ev.buf)
	end,
})

-- ============================================================
-- DIAGNOSTICS
-- ============================================================

vim.diagnostic.config({
	severity_sort = true,
	update_in_insert = false,
	underline = { severity = { min = vim.diagnostic.severity.WARN } },
	virtual_text = { current_line = false, spacing = 2 },
	float = { border = "rounded", source = "if_many" },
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

---@type table<string, vim.lsp.Config>
local servers = {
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
}

for name, config in pairs(servers) do
	if vim.fn.executable(config.cmd[1]) == 1 then
		vim.lsp.config(name, config)
		vim.lsp.enable(name)
	end
end

vim.api.nvim_create_autocmd("LspAttach", {
	group = augroup("lsp"),
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client then
			return
		end

		if client:supports_method("textDocument/completion") then
			vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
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

		if client:supports_method("textDocument/inlayHint") then
			map("n", "<leader>th", function()
				local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
				vim.lsp.inlay_hint.enable(not enabled, { bufnr = ev.buf })
			end, { buffer = ev.buf, desc = "toggle inlay hints" })
		end
	end,
})

-- ============================================================
-- PLUGINS
-- ============================================================
-- `vim.pack` is built in: add sources here, then `:lua vim.pack.update()`.
-- Nvim ships parsers for c, lua, markdown, query, vim and vimdoc; more need this:
--
-- vim.pack.add({ { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" } })
-- require("nvim-treesitter").install({ "bash", "go", "json", "python", "rust" })

-- vim: ts=4 sw=4 noet
