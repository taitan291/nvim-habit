local highlight = require("nvimhabit.ui.highlight")
local navigation = require("nvimhabit.ui.navigation")

local M = {}

local CHECK_COL = 3

function M.render(win, buf, block, row)
	local items = block.items or {}
	local selected = block.selected or 1

	local name_width = 0
	local description_width = 0
	for _, item in ipairs(items) do
		name_width = math.max(name_width, vim.fn.strdisplaywidth(item.name))
		description_width = math.max(description_width, vim.fn.strdisplaywidth(item.description or ""))
	end
	local show_description = name_width + description_width + 10 <= vim.api.nvim_win_get_width(win)

	local function draw(last)
		local lines = {}
		local marks = {}
		for i, item in ipairs(items) do
			local line = string.format("  [%s] %s", i == selected and "x" or " ", item.name)
			if show_description and item.description then
				line = line .. string.rep(" ", name_width - vim.fn.strdisplaywidth(item.name) + 3)
				marks[i] = { { #line, #line + #item.description, "label" } }
				line = line .. item.description
			end
			table.insert(lines, line)
		end
		vim.api.nvim_buf_set_lines(buf, row, last, false, lines)
		highlight.clear(buf, row, row + #items)
		for i = 1, #items do
			highlight.mark(buf, row + i - 1, marks[i])
		end
	end

	draw(row)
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
		draw(row + #items)
		vim.bo[buf].modifiable = false
	end

	return #items, nil, focus
end

return M
