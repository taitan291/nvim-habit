local logs_path = vim.fn.stdpath("data") .. "/typolog/logs.jsonl"
local config = require("typolog.config")

vim.api.nvim_create_user_command("CountChar", function()
	local logs_temp_path = vim.fn.stdpath("data") .. "/typolog/" .. os.time() .. "logs_backup.jsonl"
	vim.fn.filecopy(logs_path, logs_temp_path)
	vim.system({
		"python3",
		vim.api.nvim_get_runtime_file("python/count_char.py", false)[1],
		logs_temp_path,
		tostring(config.options.top_char),
	}, { text = true }, function(obj)
		os.remove(logs_temp_path)

		vim.schedule(function()
			if obj.code ~= 0 then
				vim.notify(obj.stderr, vim.log.levels.ERROR)
				return
			end
			vim.notify(vim.trim(obj.stdout), vim.log.levels.INFO)
		end)
	end)
end, {})

vim.api.nvim_create_user_command("CountCommand", function()
	local logs_temp_path = vim.fn.stdpath("data") .. "/typolog/" .. os.time() .. "logs_temp.jsonl"
	vim.fn.filecopy(logs_path, logs_temp_path)
	vim.system({
		"python3",
		vim.api.nvim_get_runtime_file("python/count_command.py", false)[1],
		logs_temp_path,
		tostring(config.options.top_char),
		table.concat(config.options.commands.stop_maps, ","),
		table.concat(config.options.commands.exec_maps, ","),
	}, { text = true }, function(obj)
		os.remove(logs_temp_path)

		vim.schedule(function()
			if obj.code ~= 0 then
				vim.notify(obj.stderr, vim.log.levels.ERROR)
				return
			end
			vim.notify(vim.trim(obj.stdout), vim.log.levels.INFO)
		end)
	end)
end, {})
