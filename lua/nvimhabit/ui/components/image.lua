local text = require("nvimhabit.ui.components.text")
local t = require("nvimhabit.i18n").t

local M = {}

local MAX_WIDTH = 90

local function fallback(win, buf, block, row, message)
	local rows = text.render(win, buf, block.fallback or {}, row)
	return rows + text.render(win, buf, { lines = { t("image_failed", message) } }, row + rows)
end

local function remove_file(path)
	return function()
		os.remove(path)
	end
end

function M.render(win, buf, block, row)
	local ok, image_api = pcall(require, "image")
	if not ok then
		return fallback(win, buf, block, row, t("image_nvim_missing")), remove_file(block.path)
	end

	local caption_rows = text.render(win, buf, block.caption or {}, row)
	local image_row = row + caption_rows

	local function give_up(message)
		vim.api.nvim_buf_set_lines(buf, row, image_row + 1, false, {})
		return fallback(win, buf, block, row, message), remove_file(block.path)
	end

	vim.api.nvim_buf_set_lines(buf, image_row, image_row, false, { "" })
	local image = image_api.from_file(block.path, {
		window = win,
		buffer = buf,
		with_virtual_padding = true,
		x = 1,
		y = image_row,
		width = math.min(vim.api.nvim_win_get_width(win) - 4, MAX_WIDTH),
	})
	if not image then
		return give_up(t("image_unreadable"))
	end

	local rendered, err = pcall(image.render, image)
	if not rendered then
		local message = tostring(err):gsub("\n.*", "")
		return give_up(message)
	end

	return caption_rows + 1, function()
		image:clear()
		os.remove(block.path)
	end, nil, true
end

return M
