local logger = require("nvimhabit.log")
local session_id
local running_cmd

local function finish_cmd()
	if not running_cmd then
		return
	end
	logger.add({
		type = "cmd",
		t = logger.now_ms(),
		cmd = running_cmd,
		aborted = false,
		success = vim.v.errmsg == "",
	})
	running_cmd = nil
end

vim.api.nvim_create_autocmd("VimEnter", {
	callback = function()
		session_id = logger.now_ms() .. "-" .. vim.fn.getpid()
		logger.add({ type = "session_start", t = logger.now_ms(), session = session_id })
	end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
	callback = function()
		finish_cmd()
		logger.add({ type = "session_end", t = logger.now_ms(), session = session_id })
		logger.flush()
	end,
})

vim.api.nvim_create_autocmd("CmdlineLeave", {
	pattern = ":",
	callback = function()
		finish_cmd()
		local cmd = vim.fn.getcmdline()

		if vim.v.event.abort then
			logger.add({ type = "cmd", t = logger.now_ms(), cmd = cmd, aborted = true })
			return
		end

		vim.v.errmsg = ""
		running_cmd = cmd
		vim.schedule(finish_cmd)
	end,
})
