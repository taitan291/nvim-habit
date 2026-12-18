local M = {}

function M.render(win, buf, block, row)
	local rows = block.rows or {}
	vim.api.nvim_buf_set_lines(buf, row, row, false, rows)
	local header = (block.header or ""):gsub("%%", "%%%%")
	vim.wo[win].winbar = "%#Title#" .. header
	return #rows, function()
		if vim.api.nvim_win_is_valid(win) then
			vim.wo[win].winbar = ""
		end
	end
end

return M
