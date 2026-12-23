local navigation = require("typolog.ui.navigation")

local M = {}

local CHECK_COL = 3

function M.render(win, buf, block, row)
	local items = block.items or {}
	local selected = block.selected or 1

	local function item_lines()
		local lines = {}
		for i, item in ipairs(items) do
			table.insert(lines, string.format("  [%s] %s", i == selected and "x" or " ", item))
		end
		return lines
	end

	vim.api.nvim_buf_set_lines(buf, row, row, false, item_lines())
	if #items == 0 then
		return 0
	end

	local focus = { first = row + 1, last = row + #items, line = row + selected, col = CHECK_COL }
	focus.keys = navigation.list_keys(win, focus)
	focus.keys["<CR>"] = function()
		block.on_select(vim.api.nvim_win_get_cursor(win)[1] - row)
	end

	function focus.on_move(index)
		if index == selected then
			return
		end
		selected = index
		vim.bo[buf].modifiable = true
		vim.api.nvim_buf_set_lines(buf, row, row + #items, false, item_lines())
		vim.bo[buf].modifiable = false
	end

	return #items, nil, focus
end

return M
