if vim.g.loaded_typolog then
	return
else
	vim.g.loaded_typolog = true
	require("typolog").setup()
end
