local M = {}
local default_options = {
	lang = "en", -- "ja" | "en"
	graph = "auto",
	log = {
		flush_every = 50,
	},
	table = {
		max_rows = 10,
	},
	during_time = {
		bin_seconds = 0,
		bin_steps = { 5, 10, 20, 30, 60, 120, 300, 600 },
		max_bins = 8,
	},
	commands = {
		exec_keys = { "<CR>", "<C-M>", "<C-J>", "<NL>" },
		abort_keys = { "<Esc>", "<C-[>", "<C-C>" },
	},
}
M.options = vim.deepcopy(default_options)

return M
