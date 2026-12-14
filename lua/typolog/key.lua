local reg_log = require("typolog.log")
local kns = vim.api.nvim_create_namespace("key_logger") 

vim.on_key(function(key, typed)
  local readable = vim.fn.keytrans(typed ~= "" and typed or key)
  local mode = vim.api.nvim_get_mode()
  local log = { type = "key", t = reg_log.time(), mode = mode.mode, key = readable }
  reg_log.add(log)
end, kns)
