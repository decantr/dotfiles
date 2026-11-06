-- ============================================================
-- SECTION 6: FORMATTING
-- conform.nvim setup and keymap
-- ============================================================
-- [[ Formatting ]]
vim.pack.add({ "https://github.com/stevearc/conform.nvim" })

require("conform").setup({
	notify_on_error = true,

	default_format_opts = {
		lsp_format = "fallback",
	},

	format_on_save = function(bufnr)
		local enabled_filetypes = {
			-- You can specify filetypes to autoformat on save here:
			-- lua = true,
			-- python = true,
		}
		if enabled_filetypes[vim.bo[bufnr].filetype] then
			return { timeout_ms = 500 }
		else
			return nil
		end
	end,

	-- reads the project's .prettierrc, so it follows each repo's style
	formatters = {
		bun_fmt = {
			command = "bun",
			args = { "fmt", "--stdin-filepath", "$FILENAME" },
			stdin = true,
		},
	},

	-- You can also specify external formatters in here.
	formatters_by_ft = {
		typescript = { "bun_fmt" },
		javascript = { "bun_fmt" },
		html = { "bun_fmt" },
		htmlangular = { "bun_fmt" },
		scss = { "bun_fmt" },
		css = { "bun_fmt" },
		json = { "bun_fmt" },
		-- rust = { 'rustfmt' },
		-- Conform can also run multiple formatters sequentially
		-- python = { "isort", "black" },
		--
		-- You can use 'stop_after_first' to run the first available formatter from the list
		-- javascript = { "prettierd", "prettier", stop_after_first = true },
	},
})

vim.keymap.set({ "n", "v" }, "<leader>f", function()
	require("conform").format({ async = true })
end, { desc = "[F]ormat buffer" })