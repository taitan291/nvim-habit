local search = require("nvimhabit.ui.search")

local M = {}

function M.list_keys(win, list)
	local col = list.col or 0

	local function move(amount)
		local target = vim.api.nvim_win_get_cursor(win)[1] + amount
		if list.scroll and target > list.last then
			target = target - list.scroll(target - list.last)
		elseif list.scroll and target < list.first then
			target = target - list.scroll(target - list.first)
		end
		target = math.min(math.max(target, list.first), list.last)
		vim.api.nvim_win_set_cursor(win, { target, col })
		if target == list.first and vim.fn.line("w0", win) >= list.first then
			vim.api.nvim_win_call(win, function()
				vim.fn.winrestview({ topline = math.max(list.first - 1, 1) })
			end)
		end
	end

	local function by_count(direction)
		return function()
			move(direction * vim.v.count1)
		end
	end

	local function by(amount)
		return function()
			move(amount)
		end
	end

	local function current_index()
		local offset = list.offset and list.offset() or 0
		return offset + vim.api.nvim_win_get_cursor(win)[1] - list.first + 1
	end

	local function go_to(index)
		move(index - current_index())
	end

	local function to_row(default_amount)
		return function()
			if vim.v.count == 0 then
				move(default_amount)
				return
			end
			go_to(vim.v.count)
		end
	end

	local half = math.max(math.floor((list.last - list.first + 1) / 2), 1)
	local keys = {
		["j"] = by_count(1),
		["<Down>"] = by_count(1),
		["k"] = by_count(-1),
		["<Up>"] = by_count(-1),
		["<C-d>"] = by(half),
		["<C-u>"] = by(-half),
		["<ScrollWheelDown>"] = by(3),
		["<ScrollWheelUp>"] = by(-3),
		["gg"] = to_row(-math.huge),
		["G"] = to_row(math.huge),
	}
	if list.search_texts then
		keys = vim.tbl_extend("error", keys, search.keys(win, list.search_texts, current_index, go_to))
	end
	return keys
end

return M
