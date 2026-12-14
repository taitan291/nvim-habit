local reg_log = require("typolog.log")
local session_pid

vim.api.nvim_create_autocmd("VimEnter", {
	callback = function()
		session_pid = reg_log.time() .. vim.fn.getpid()
		local log = { type = "session_start", t = reg_log.time(), session = session_pid }
    reg_log.add(log)
	end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
	callback = function()
		local log = { type = "session_end", t = reg_log.time(), session = session_pid }
    reg_log.add(log)
    reg_log.flush()
	end,
})

vim.api.nvim_create_autocmd("CmdlineLeave", {
  pattern = ":",
  callback = function()
    local event = vim.v.event.abort
    if event then
      local log = { type = "cmd", t = reg_log.time(), cmd = vim.fn.getcmdline(),isExec = event }
      reg_log.add(log)
    end

    vim.v.errmsg = ""

    vim.schedule(function()
      local success = (vim.v.errmsg == "")
      local log = { type = "cmd", t = reg_log.time(), cmd = vim.fn.getcmdline(),isExec = event, isSuccess = success }
      reg_log.add(log)
    end)
  end,
})

