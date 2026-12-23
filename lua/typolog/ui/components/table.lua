local config = require("typolog.config")
local navigation = require("typolog.ui.navigation")

local M = {}
local ns = vim.api.nvim_create_namespace("typolog_table")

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
	local header_mark

	local function header_line()
		local header = block.header or ""
		if limit < #rows then
			return string.format("%s  (%d-%d/%d)", header, offset + 1, offset + limit, #rows)
		end
		return header
	end

	local function draw(last)
		local lines = { header_line() }
		vim.list_extend(lines, rows, offset + 1, offset + limit)
		vim.api.nvim_buf_set_lines(buf, row, last, false, lines)
		header_mark = vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
			id = header_mark,
			end_col = #lines[1],
			hl_group = "Title",
		})
	end

	local function scroll(amount)
		local next_offset = math.min(math.max(offset + amount, 0), #rows - limit)
		local moved = next_offset - offset
		if moved ~= 0 then
			offset = next_offset
			vim.bo[buf].modifiable = true
			draw(row + 1 + limit)
			vim.bo[buf].modifiable = false
		end
		return moved
	end

	local function cleanup()
		if vim.api.nvim_buf_is_valid(buf) then
			vim.api.nvim_buf_del_extmark(buf, ns, header_mark)
		end
	end

	draw(row)
	if limit == 0 then
		return 1, cleanup
	end
	local focus = { first = row + 2, last = row + 1 + limit, scroll = scroll }
	focus.keys = navigation.list_keys(win, focus)
	return limit + 1, cleanup, focus
end

return M
