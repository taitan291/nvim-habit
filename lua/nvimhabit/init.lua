local M = {}

function M.setup(user_opts)
	local config = require("nvimhabit.config")
	config.options = vim.tbl_deep_extend("force", config.options, user_opts or {})
	require("nvimhabit.log")
	require("nvimhabit.key")
	require("nvimhabit.autocmds")
	require("nvimhabit.command")
end

return M
