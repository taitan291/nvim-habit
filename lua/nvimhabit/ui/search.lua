local t = require("nvimhabit.i18n").t

local M = {}

local function matches(text, query)
	if query == vim.fn.tolower(query) then
		text = vim.fn.tolower(text)
	end
	return text:find(query, 1, true) ~= nil
end

local function find(texts, query, from, direction)
	for step = 1, #texts do
		local index = (from - 1 + direction * step) % #texts + 1
		if matches(texts[index], query) then
			return index
		end
	end
end

function M.keys(win, texts, current_index, go_to)
	local query
	local query_direction = 1

	local function jump(direction, count)
		if not query then
			return
		end
		for _ = 1, count do
			local index = find(texts, query, current_index(), direction)
			if not index then
				vim.notify(t("search_not_found", query), vim.log.levels.WARN)
				return
			end
			go_to(index)
		end
	end

	local function start(direction, prompt)
		return function()
			vim.ui.input({ prompt = prompt }, function(text)
				if not text or text == "" or not vim.api.nvim_win_is_valid(win) then
					return
				end
				query = text
				query_direction = direction
				jump(direction, 1)
			end)
		end
	end

	return {
		["/"] = start(1, "/"),
		["?"] = start(-1, "?"),
		["n"] = function()
			jump(query_direction, vim.v.count1)
		end,
		["N"] = function()
			jump(-query_direction, vim.v.count1)
		end,
	}
end

return M
