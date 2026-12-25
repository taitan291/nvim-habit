local highlight = require("nvimhabit.ui.highlight")

local M = {}

function M.render(_, buf, block, row)
	local lines = block.lines or {}
	vim.api.nvim_buf_set_lines(buf, row, row, false, lines)
	for i, marks in ipairs(block.marks or {}) do
		highlight.mark(buf, row + i - 1, marks)
	end
	return #lines
end

return M
