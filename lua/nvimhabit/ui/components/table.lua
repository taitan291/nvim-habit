local config = require("nvimhabit.config")
local highlight = require("nvimhabit.ui.highlight")
local navigation = require("nvimhabit.ui.navigation")

local M = {}

local function row_limit(block, total)
	local max_rows = block.max_rows or config.options.table.max_rows
	if max_rows < 1 then
		return total
	end
	return math.min(max_rows, total)
end

function M.render(win, buf, block, row)
	local rows = block.rows or {}
	local limit = row_limit(block, #rows)
	local offset = 0
	local height = 1 + limit + (limit < #rows and 1 or 0)

	local function position_line()
		local position = string.format("%d-%d / %d", offset + 1, offset + limit, #rows)
		return string.rep(" ", math.max((block.width or 0) - #position, 1)) .. position
	end

	local function draw(last)
		local lines = { block.header or "" }
		vim.list_extend(lines, rows, offset + 1, offset + limit)
		if limit < #rows then
			table.insert(lines, position_line())
		end
		vim.api.nvim_buf_set_lines(buf, row, last, false, lines)
		highlight.clear(buf, row, row + height)
		highlight.mark(buf, row, { { 0, #lines[1], "title" } })
		for i = 1, limit do
			highlight.mark(buf, row + i, block.marks and block.marks[offset + i])
		end
		if limit < #rows then
			highlight.mark(buf, row + height - 1, { { 0, #lines[height], "label" } })
		end
	end

	local function scroll(amount)
		local next_offset = math.min(math.max(offset + amount, 0), #rows - limit)
		local moved = next_offset - offset
		if moved ~= 0 then
			offset = next_offset
			vim.bo[buf].modifiable = true
			draw(row + height)
			vim.bo[buf].modifiable = false
		end
		return moved
	end

	draw(row)
	if limit == 0 then
		return height
	end
	local focus = {
		first = row + 2,
		last = row + 1 + limit,
		search_texts = block.search_texts or rows,
		scroll = scroll,
		offset = function()
			return offset
		end,
	}
	focus.keys = navigation.list_keys(win, focus)
	return height, nil, focus
end

return M
