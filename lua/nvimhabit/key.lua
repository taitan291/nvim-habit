local logger = require("nvimhabit.log")
local ns = vim.api.nvim_create_namespace("nvimhabit_key")

local function to_name(raw)
	return vim.fn.strtrans(vim.fn.keytrans(raw))
end

vim.on_key(function(key, typed)
	local mode = vim.api.nvim_get_mode().mode
	logger.add({ type = "key", t = logger.now_ms(), mode = mode, key = to_name(key), typed = to_name(typed) })
end, ns)
