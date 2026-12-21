local M = {}

local config = require("typolog.config")
local logger = require("typolog.log")
local ui = require("typolog.ui")

local log_path = vim.fn.stdpath("data") .. "/typolog/logs.jsonl"
local image_dir = vim.fn.stdpath("cache") .. "/typolog"

local function graph_format()
	if config.options.graph == "text" then
		return "text"
	end
	if pcall(require, "image") then
		return "image"
	end
	return "text"
end

local function error_output(message)
	local lines = {}
	for _, line in ipairs(vim.split(message or "", "\n", { trimempty = true })) do
		table.insert(lines, " " .. line)
	end
	if #lines == 0 then
		lines = { " 原因不明のエラーです" }
	end
	return { title = "エラー", blocks = { { type = "text", lines = lines } } }
end

local function run_python(script_name, args, on_done)
	logger.flush()

	local script_path = vim.api.nvim_get_runtime_file("python/" .. script_name, false)[1]
	if not script_path then
		on_done(error_output(script_name .. " が見つかりません"))
		return
	end

	vim.fn.mkdir(image_dir, "p")
	local image_path = string.format("%s/%s-%d.png", image_dir, vim.fn.fnamemodify(script_name, ":r"), logger.now_ms())
	local argv = { vim.g.python3_host_prog or "python3", script_path, log_path, graph_format(), image_path }
	vim.list_extend(argv, args)

	vim.system(argv, { text = true }, function(result)
		vim.schedule(function()
			if result.code ~= 0 then
				on_done(error_output(result.stderr))
				return
			end

			local ok, output = pcall(vim.json.decode, result.stdout)
			if not ok then
				on_done(error_output("JSONを読めません: " .. result.stdout))
				return
			end

			if output.error then
				on_done({ title = "お知らせ", blocks = { { type = "text", lines = { " " .. output.error } } } })
				return
			end

			on_done(output)
		end)
	end)
end

function M.count_char(on_done)
	run_python("count_char.py", {}, on_done)
end

function M.count_command(on_done)
	local options = config.options
	run_python("count_command.py", {
		table.concat(options.commands.exec_keys, ","),
		table.concat(options.commands.abort_keys, ","),
	}, on_done)
end

function M.count_during_time(on_done, params)
	local options = config.options.during_time
	local bin_seconds = params and params.bin_seconds or options.bin_seconds
	run_python("count_during_time.py", {
		tostring(bin_seconds),
		table.concat(options.bin_steps, ","),
		tostring(options.max_bins),
	}, on_done)
end

M.analyses = {
	{ name = "よく押すキー", run = M.count_char },
	{ name = "コマンドの統計", run = M.count_command },
	{
		name = "起動ごとの統計",
		run = M.count_during_time,
		adjust = {
			param = "bin_seconds",
			label = "区間",
			unit = "秒",
			steps = config.options.during_time.bin_steps,
		},
	},
}

vim.api.nvim_create_user_command("Typolog", function()
	ui.open(M.analyses)
end, {})

return M
