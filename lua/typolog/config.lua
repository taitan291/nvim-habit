local M = {}
local default_config = {
  top_n = 5,
  commands = {
    stop_maps = {"<CR>","<C-m>","<C-j>","<NL>"},
    exec_maps = {"<Esc>","<C-[>","<C-c>"}
  }
}
M.options = vim.deepcopy(default_config)

return M
