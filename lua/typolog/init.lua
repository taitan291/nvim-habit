local M = {}

function M.setup(user_opts)
	local config = require("typolog.config")
  config.options = vim.tbl_deep_extend("force", config.options, user_opts or {})
	require("typolog.command")
	require("typolog.errors")
	require("typolog.key")
	require("typolog.log")
	require("typolog.autocmds")
end

return M
