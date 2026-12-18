local M = {}

function M.setup(user_opts)
	local config = require("typolog.config")
	config.options = vim.tbl_deep_extend("force", config.options, user_opts or {})
	require("typolog.log")
	require("typolog.key")
	require("typolog.autocmds")
	require("typolog.command")
end

return M
