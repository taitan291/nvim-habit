local M = {}
local default_config = {
  top_n = 5,
}
M.options = vim.deepcopy(default_config)

return M
