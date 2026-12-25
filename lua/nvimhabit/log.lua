local M = {}
local config = require("nvimhabit.config")
vim.fn.mkdir(vim.fn.stdpath("data") .. "/nvimhabit/", "p")
local log_path = vim.fn.stdpath("data") .. "/nvimhabit/logs.jsonl"

local pending = {}

function M.now_ms()
	local sec, usec = vim.uv.gettimeofday()
	return math.floor(sec * 1000 + usec / 1000)
end

function M.add(record)
	table.insert(pending, vim.json.encode(record))
	if #pending >= config.options.log.flush_every then
		M.flush()
	end
end

function M.flush()
	if #pending == 0 then
		return
	end
	local file, err = io.open(log_path, "a")
	if not file then
		vim.notify(require("nvimhabit.i18n").t("log_write_failed", tostring(err)), vim.log.levels.ERROR)
		return
	end
	file:write(table.concat(pending, "\n") .. "\n")
	file:close()
	pending = {}
end

return M
