local M = {}

local function entries(state)
	return vim.tbl_filter(function(entry)
		return entry.focus ~= nil
	end, state.rendered)
end

function M.available(state)
	return #entries(state) > 0
end

function M.leave(state)
	local entry = state.focused
	if not entry then
		return
	end
	state.focused = nil
	if vim.api.nvim_buf_is_valid(state.buf) then
		for key in pairs(entry.focus.keys) do
			vim.keymap.del("n", key, { buffer = state.buf })
		end
	end
	if vim.api.nvim_win_is_valid(state.win) then
		entry.focus.line = vim.api.nvim_win_get_cursor(state.win)[1]
		vim.wo[state.win].cursorline = false
	end
end

function M.enter(state, entry)
	M.leave(state)
	local focus = entry.focus
	state.focused = entry
	for key, action in pairs(focus.keys) do
		vim.keymap.set("n", key, action, { buffer = state.buf, nowait = true })
	end
	vim.wo[state.win].cursorline = true
	vim.api.nvim_win_set_cursor(state.win, { focus.line or focus.first, focus.col or 0 })
end

function M.exit(state)
	M.leave(state)
	vim.api.nvim_win_set_cursor(state.win, { 1, 0 })
end

function M.enter_first(state)
	local first = entries(state)[1]
	if first then
		M.enter(state, first)
	end
end

function M.cycle(state, direction)
	local list = entries(state)
	local position = 0
	for i, entry in ipairs(list) do
		if entry == state.focused then
			position = i
		end
	end
	local next_entry = list[(position + direction) % (#list + 1)]
	if next_entry then
		M.enter(state, next_entry)
	elseif state.focused then
		M.exit(state)
	end
end

function M.keep_cursor(state)
	if not state.focused or not vim.api.nvim_win_is_valid(state.win) then
		return
	end
	local focus = state.focused.focus
	local col = focus.col or 0
	local line, current_col = unpack(vim.api.nvim_win_get_cursor(state.win))
	local target = math.min(math.max(line, focus.first), focus.last)
	if line ~= target or current_col ~= col then
		vim.api.nvim_win_set_cursor(state.win, { target, col })
	end
	if focus.on_move then
		focus.on_move(target - focus.first + 1)
	end
end

return M
