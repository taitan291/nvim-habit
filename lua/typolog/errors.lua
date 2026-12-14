local reg_log = require("typolog.log")
local ens = vim.api.nvim_create_namespace("error_logger")
local error_kinds = {
  emsg = true,
  lua_error = true,
  echoerr = true,
}

vim.ui_attach(ens, { ext_cmdline = true }, function(event, kind, content)
  if event == "msg_show" and error_kinds[kind] then
    local chunks = {}
    for _, chunk in ipairs(content) do
      table.insert(chunks, chunk[2])
    end

    local log = { type = "error", t = reg_log.time(), kind = kind, msg = table.concat(chunks) }
    reg_log.add(log)
  end
end)
