local M = {}

local focus = require("nvimhabit.ui.focus")
local highlight = require("nvimhabit.ui.highlight")
local t = require("nvimhabit.i18n").t

local components = setmetatable({}, {
	__index = function(cache, name)
		local ok, component = pcall(require, "nvimhabit.ui.components." .. name)
		cache[name] = ok and component or false
		return cache[name]
	end,
})

local function set_footer(state, text)
	if vim.api.nvim_win_is_valid(state.win) then
		vim.api.nvim_win_set_config(state.win, { footer = highlight.key_hints(text), footer_pos = "center" })
	end
end

local function set_title(state, title)
	if vim.api.nvim_win_is_valid(state.win) then
		vim.api.nvim_win_set_config(
			state.win,
			{ title = { { " " .. title .. " ", "NvimhabitTitle" } }, title_pos = "center" }
		)
	end
end

local function max_height()
	return math.max(math.floor(vim.o.lines * 0.8), 1)
end

local function set_height(state, height)
	vim.api.nvim_win_set_config(state.win, {
		relative = "editor",
		width = vim.api.nvim_win_get_width(state.win),
		height = height,
		row = math.floor((vim.o.lines - height) / 2),
		col = math.floor((vim.o.columns - vim.api.nvim_win_get_width(state.win)) / 2),
	})
end

local function fit_height(state, minimum)
	if not vim.api.nvim_win_is_valid(state.win) then
		return
	end
	for _, entry in ipairs(state.rendered) do
		if entry.fills_window then
			set_height(state, max_height())
			return
		end
	end
	local content = vim.api.nvim_win_text_height(state.win, {}).all
	set_height(state, math.min(math.max(content, minimum or 1), max_height()))
end

local function clear_from(state, index)
	for i = #state.rendered, index, -1 do
		local entry = state.rendered[i]
		if entry == state.focused then
			focus.leave(state)
		end
		if entry.cleanup then
			entry.cleanup()
		end
		state.rendered[i] = nil
	end
end

local function first_changed(state, blocks)
	for i, entry in ipairs(state.rendered) do
		if not vim.deep_equal(entry.block, blocks[i]) then
			return i
		end
	end
	return #state.rendered + 1
end

local function render_blocks(state, blocks, keep_same)
	if not vim.api.nvim_win_is_valid(state.win) then
		return
	end
	local start = keep_same and first_changed(state, blocks) or 1
	clear_from(state, start)

	local previous = state.rendered[start - 1]
	local row = previous and previous.row + previous.rows or 0

	vim.bo[state.buf].modifiable = true
	vim.api.nvim_buf_set_lines(state.buf, row, -1, false, { "" })
	highlight.clear(state.buf, row, -1)
	for i = start, #blocks do
		local block = blocks[i]
		local component = components[block.type]
		local rows, cleanup, entry_focus, fills_window = 0, nil, nil, nil
		if component then
			rows, cleanup, entry_focus, fills_window = component.render(state.win, state.buf, block, row)
		else
			vim.notify(t("unknown_block", tostring(block.type)), vim.log.levels.WARN)
		end
		state.rendered[i] = {
			block = block,
			row = row,
			rows = rows,
			cleanup = cleanup,
			focus = entry_focus,
			fills_window = fills_window,
		}
		row = row + rows
	end
	if row > 0 then
		vim.api.nvim_buf_set_lines(state.buf, row, row + 1, false, {})
	end
	vim.bo[state.buf].modifiable = false
end

local function show(state, title, blocks)
	set_title(state, title)
	render_blocks(state, blocks, false)
	pcall(vim.api.nvim_win_set_cursor, state.win, { 1, 0 })
end

local function text_blocks(lines)
	return { { type = "text", lines = lines } }
end

local function analysis_footer(state)
	local adjust = state.analysis and state.analysis.adjust
	if not adjust then
		if state.focused then
			return t("focus_footer")
		end
		return t(focus.available(state) and "table_footer" or "analysis_footer")
	end
	return t("adjust_footer", adjust.label)
end

local function discard(output)
	for _, block in ipairs(output.blocks or {}) do
		if block.path then
			os.remove(block.path)
		end
	end
end

local function start(state, analysis, params, on_output)
	state.request_id = state.request_id + 1
	local my_id = state.request_id
	state.in_menu = false
	state.analysis = analysis
	analysis.run(function(output)
		if my_id ~= state.request_id or not vim.api.nvim_win_is_valid(state.win) then
			discard(output)
			return
		end
		state.params = output.params or {}
		on_output(output)
		set_footer(state, analysis_footer(state))
	end, params, { width = vim.api.nvim_win_get_width(state.win), colors = highlight.colors() })
end

local function run(state, analysis)
	state.in_menu = false
	state.params = {}
	show(state, analysis.name, text_blocks({ "", t("analyzing") }))
	set_footer(state, t("analyzing") .. " ")
	start(state, analysis, nil, function(output)
		show(state, output.title, output.blocks or {})
		fit_height(state)
	end)
end

local function show_menu(state)
	state.request_id = state.request_id + 1
	state.in_menu = true
	state.analysis = nil
	set_footer(state, t("menu_footer"))
	local items = vim.tbl_map(function(analysis)
		return { name = analysis.name, description = analysis.description }
	end, state.analyses)
	show(state, "Nvimhabit", {
		{ type = "text", lines = { "", t("menu_prompt"), "" } },
		{
			type = "menu",
			items = items,
			selected = state.menu_index,
			on_select = function(index)
				state.menu_index = index
				run(state, state.analyses[index])
			end,
		},
		{ type = "text", lines = { "" } },
	})
	fit_height(state)
	focus.enter_first(state)
end

local function cycle_focus(state, direction)
	if state.in_menu then
		return
	end
	focus.cycle(state, direction)
	set_footer(state, analysis_footer(state))
end

local function redraw(state, params)
	set_footer(state, t("redrawing"))
	start(state, state.analysis, params, function(output)
		local cursor = vim.api.nvim_win_get_cursor(state.win)
		set_title(state, output.title)
		render_blocks(state, output.blocks or {}, true)
		fit_height(state, vim.api.nvim_win_get_height(state.win))
		pcall(vim.api.nvim_win_set_cursor, state.win, cursor)
	end)
end

local function adjustable(state)
	local adjust = state.analysis and state.analysis.adjust
	if state.in_menu or not adjust or not state.params[adjust.param] then
		return nil
	end
	return adjust
end

local function step(state, direction)
	local adjust = adjustable(state)
	if not adjust then
		return
	end
	local value = state.params[adjust.param]
	local next_value
	for _, candidate in ipairs(adjust.steps) do
		if direction > 0 and candidate > value then
			next_value = candidate
			break
		end
		if direction < 0 and candidate < value then
			next_value = candidate
		end
	end
	if next_value then
		redraw(state, { [adjust.param] = next_value })
	else
		vim.notify(t("step_limit", adjust.label), vim.log.levels.INFO)
	end
end

local function input_value(state)
	local adjust = adjustable(state)
	if not adjust then
		return
	end
	vim.ui.input({ prompt = string.format("%s(%s): ", adjust.label, adjust.unit) }, function(text)
		local value = tonumber(text)
		if not value or value < 1 or value ~= math.floor(value) then
			if text and text ~= "" then
				vim.notify(t("invalid_integer"), vim.log.levels.WARN)
			end
			return
		end
		redraw(state, { [adjust.param] = value })
	end)
end

local function close(state)
	state.request_id = state.request_id + 1
	clear_from(state, 1)
	if vim.api.nvim_win_is_valid(state.win) then
		vim.api.nvim_win_close(state.win, true)
	end
end

local function set_keymaps(state)
	local function map(key, fn)
		vim.keymap.set("n", key, fn, { buffer = state.buf, nowait = true })
	end

	map("<BS>", function()
		show_menu(state)
	end)
	map("<Tab>", function()
		cycle_focus(state, 1)
	end)
	map("<S-Tab>", function()
		cycle_focus(state, -1)
	end)
	map("+", function()
		step(state, 1)
	end)
	map("-", function()
		step(state, -1)
	end)
	map("=", function()
		input_value(state)
	end)

	map("q", function()
		close(state)
	end)
	map("<Esc>", function()
		if state.in_menu or not state.focused then
			close(state)
			return
		end
		focus.exit(state)
		set_footer(state, analysis_footer(state))
	end)
end

function M.open(analyses)
	highlight.setup()
	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].modifiable = false

	local width = math.floor(vim.o.columns * 0.8)
	local height = max_height()

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2),
		col = math.floor((vim.o.columns - width) / 2),
		style = "minimal",
		border = "rounded",
		title = " Nvimhabit ",
		title_pos = "center",
	})

	local state = {
		analyses = analyses,
		buf = buf,
		win = win,
		in_menu = false,
		request_id = 0,
		analysis = nil,
		params = {},
		rendered = {},
		menu_index = 1,
		focused = nil,
	}

	vim.api.nvim_create_autocmd("WinClosed", {
		pattern = tostring(win),
		once = true,
		callback = function()
			state.request_id = state.request_id + 1
			clear_from(state, 1)
		end,
	})

	vim.api.nvim_create_autocmd("CursorMoved", {
		buffer = buf,
		callback = function()
			focus.keep_cursor(state)
		end,
	})

	set_keymaps(state)
	show_menu(state)
end

return M
