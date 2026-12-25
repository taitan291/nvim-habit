local M = {}

function M.setup(user_opts)
  if vim.fn.has("nvim-0.12") == 0 then
    vim.notify("このプラグインには Neovim 0.12 以上が必要です", vim.log.levels.ERROR)
    return
  end
	local config = require("nvimhabit.config")
	config.options = vim.tbl_deep_extend("force", config.options, user_opts or {})
	require("nvimhabit.log")
	require("nvimhabit.key")
	require("nvimhabit.autocmds")
	require("nvimhabit.command")
end

return M
