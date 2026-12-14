local M = {}
vim.fn.mkdir(vim.fn.stdpath("data") .. "/typolog/", "p")
local logs_path = vim.fn.stdpath("data") .. "/typolog/logs.jsonl"

local logs_cache = {}

function M.time()
	local sec, usec = vim.uv.gettimeofday()
	local ms = math.floor(sec * 1000 + usec / 1000)
	return ms
end

function M.add(log)
  table.insert(logs_cache, vim.json.encode(log))
  if #logs_cache >= 50 then
    M.flush()
  end
end

function M.flush()
  local text = table.concat(logs_cache, "\n") .. "\n"
  local f = io.open(logs_path, "a")
  f:write(text)
  f:close()
  logs_cache = {}
end

return M
