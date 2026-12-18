local M = {}

function M.render(win, buf, block, row)
	local lines = block.lines or {}
	vim.api.nvim_buf_set_lines(buf, row, row, false, lines)
	return #lines
end

return M
