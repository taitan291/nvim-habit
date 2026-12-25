local M = {}

local ns = vim.api.nvim_create_namespace("nvimhabit")

local links = {
	NvimhabitTitle = "Title",
	NvimhabitLabel = "Comment",
	NvimhabitFailed = "DiagnosticError",
	NvimhabitBar = "Function",
}

local groups = {
	title = "NvimhabitTitle",
	label = "NvimhabitLabel",
	failed = "NvimhabitFailed",
	bar = "NvimhabitBar",
}

function M.setup()
	for group, target in pairs(links) do
		vim.api.nvim_set_hl(0, group, { link = target, default = true })
	end
end

function M.clear(buf, first, last)
	vim.api.nvim_buf_clear_namespace(buf, ns, first, last)
end

function M.mark(buf, row, marks)
	for _, mark in ipairs(marks or {}) do
		vim.api.nvim_buf_set_extmark(buf, ns, row, mark[1], { end_col = mark[2], hl_group = groups[mark[3]] })
	end
end

function M.key_hints(text)
	local chunks = {}
	for i, hint in ipairs(vim.split(vim.trim(text), "  ", { plain = true })) do
		local key, label = hint:match("^(.-)(: .*)$")
		table.insert(chunks, { i == 1 and " " or "  ", "NvimhabitLabel" })
		if key then
			table.insert(chunks, { key, "NvimhabitTitle" })
		end
		table.insert(chunks, { label or hint, "NvimhabitLabel" })
	end
	table.insert(chunks, { " ", "NvimhabitLabel" })
	return chunks
end

local function color(group, attribute)
	local value = vim.api.nvim_get_hl(0, { name = group, link = false })[attribute]
	return value and string.format("#%06x", value) or nil
end

function M.colors()
	return {
		bg = color("NormalFloat", "bg") or color("Normal", "bg"),
		fg = color("NormalFloat", "fg") or color("Normal", "fg"),
		label = color("NvimhabitLabel", "fg"),
		bar = color("NvimhabitBar", "fg"),
		dark = vim.o.background == "dark",
	}
end

return M
