local logger = require("typolog.log")
local session_id

vim.api.nvim_create_autocmd("VimEnter", {
	callback = function()
		session_id = logger.now_ms() .. "-" .. vim.fn.getpid()
		logger.add({ type = "session_start", t = logger.now_ms(), session = session_id })
	end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
	callback = function()
		logger.add({ type = "session_end", t = logger.now_ms(), session = session_id })
		logger.flush()
	end,
})

vim.api.nvim_create_autocmd("CmdlineLeave", {
	pattern = ":",
	callback = function()
		local cmd = vim.fn.getcmdline()

		if vim.v.event.abort then
			logger.add({ type = "cmd", t = logger.now_ms(), cmd = cmd, aborted = true })
			return
		end

		vim.v.errmsg = ""
		vim.schedule(function()
			local success = vim.v.errmsg == ""
			logger.add({ type = "cmd", t = logger.now_ms(), cmd = cmd, aborted = false, success = success })
		end)
	end,
})
