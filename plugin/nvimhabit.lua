if vim.g.loaded_nvimhabit then
	return
else
	vim.g.loaded_nvimhabit = true
	require("nvimhabit").setup()
end
