local config = require("typolog.config")
local logger = require("typolog.log")
local ui = require("typolog.ui")

local log_path = vim.fn.stdpath("data") .. "/typolog/logs.jsonl"

local function run_python(script_name, args)
	logger.flush()

	local script_path = vim.api.nvim_get_runtime_file("python/" .. script_name, false)[1]
	if not script_path then
		vim.notify("typolog: " .. script_name .. " が見つかりません", vim.log.levels.ERROR)
		return
	end

	local argv = { vim.g.python3_host_prog or "python3", script_path, log_path }
	vim.list_extend(argv, args)

	vim.system(argv, { text = true }, function(result)
		vim.schedule(function()
			if result.code ~= 0 then
				vim.notify(result.stderr, vim.log.levels.ERROR)
				return
			end

			local ok, output = pcall(vim.json.decode, result.stdout)
			if not ok then
				vim.notify("JSONを読めません: " .. result.stdout, vim.log.levels.ERROR)
				return
			end

			if output.error then
				vim.notify(output.error, vim.log.levels.WARN)
				return
			end

			ui.open(output.title, output.lines)
		end)
	end)
end

vim.api.nvim_create_user_command("CountChar", function()
	run_python("count_char.py", { tostring(config.options.top_keys) })
end, {})

vim.api.nvim_create_user_command("CountCommand", function()
	local options = config.options
	run_python("count_command.py", {
		tostring(options.top_commands),
		table.concat(options.commands.exec_keys, ","),
		table.concat(options.commands.abort_keys, ","),
	})
end, {})
