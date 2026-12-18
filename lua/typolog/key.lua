local logger = require("typolog.log")
local ns = vim.api.nvim_create_namespace("typolog_key")

vim.on_key(function(key, typed)
	local key_name = vim.fn.keytrans(typed ~= "" and typed or key)
	local mode = vim.api.nvim_get_mode().mode
	logger.add({ type = "key", t = logger.now_ms(), mode = mode, key = key_name })
end, ns)
