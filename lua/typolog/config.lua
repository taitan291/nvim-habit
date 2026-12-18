local M = {}
local default_options = {
	graph = "auto",
	bin_seconds = 60,
	commands = {
		exec_keys = { "<CR>", "<C-M>", "<C-J>", "<NL>" },
		abort_keys = { "<Esc>", "<C-[>", "<C-C>" },
	},
}
M.options = vim.deepcopy(default_options)

return M
