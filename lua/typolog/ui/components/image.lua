local text = require("typolog.ui.components.text")
local t = require("typolog.i18n").t

local M = {}

local function fallback(win, buf, block, row, message)
	local lines = vim.deepcopy(block.fallback or {})
	table.insert(lines, t("image_failed", message))
	return text.render(win, buf, { lines = lines }, row)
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

	vim.api.nvim_buf_set_lines(buf, row, row, false, { "" })
	local image = image_api.from_file(block.path, {
		window = win,
		buffer = buf,
		with_virtual_padding = true,
		x = 1,
		y = row,
		width = vim.api.nvim_win_get_width(win) - 4,
	})
	if not image then
		vim.api.nvim_buf_set_lines(buf, row, row + 1, false, {})
		return fallback(win, buf, block, row, t("image_unreadable")), remove_file(block.path)
	end

	local rendered, err = pcall(image.render, image)
	if not rendered then
		vim.api.nvim_buf_set_lines(buf, row, row + 1, false, {})
		local message = tostring(err):gsub("\n.*", "")
		return fallback(win, buf, block, row, message), remove_file(block.path)
	end

	return 1, function()
		image:clear()
		os.remove(block.path)
	end
end

return M
