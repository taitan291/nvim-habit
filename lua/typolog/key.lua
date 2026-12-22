local logger = require("typolog.log")
local ns = vim.api.nvim_create_namespace("typolog_key")

vim.on_key(function(key, typed)
	-- keytransは未知のターミナルコードに不正なUTF-8バイトを含めることがあるため、表示可能な文字列にする
	local key_name = vim.fn.strtrans(vim.fn.keytrans(typed ~= "" and typed or key))
	local is_typed = typed ~= ""
	local mode = vim.api.nvim_get_mode().mode
	logger.add({ type = "key", t = logger.now_ms(), mode = mode, key = key_name, typed = is_typed })
end, ns)
