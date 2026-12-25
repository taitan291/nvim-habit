local M = {}

local config = require("nvimhabit.config")
local logger = require("nvimhabit.log")
local ui = require("nvimhabit.ui")
local i18n = require("nvimhabit.i18n")
local t = i18n.t

local log_path = vim.fn.stdpath("data") .. "/nvimhabit/logs.jsonl"
local image_dir = vim.fn.stdpath("cache") .. "/nvimhabit"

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
		lines = { t("unknown_error") }
	end
	return { title = t("error_title"), blocks = { { type = "text", lines = lines } } }
end

local function run_python(script_name, args, on_done, view)
	logger.flush()

	local script_path = vim.api.nvim_get_runtime_file("python/" .. script_name, false)[1]
	if not script_path then
		on_done(error_output(t("script_not_found", script_name)))
		return
	end

	vim.fn.mkdir(image_dir, "p")
	local image_path = string.format("%s/%s-%d.png", image_dir, vim.fn.fnamemodify(script_name, ":r"), logger.now_ms())
	local argv = { vim.g.python3_host_prog or "python3", script_path, log_path, graph_format(), image_path }
	vim.list_extend(argv, args)

	local env = { NVIMHABIT_LANG = i18n.lang() }
	if view then
		env.NVIMHABIT_WIDTH = tostring(view.width)
		env.NVIMHABIT_COLORS = vim.json.encode(view.colors)
	end

	vim.system(argv, { text = true, env = env }, function(result)
		vim.schedule(function()
			if result.code ~= 0 then
				on_done(error_output(result.stderr))
				return
			end

			local ok, output = pcall(vim.json.decode, result.stdout)
			if not ok then
				on_done(error_output(t("json_parse_failed", result.stdout)))
				return
			end

			if output.error then
				on_done({ title = t("notice_title"), blocks = { { type = "text", lines = { " " .. output.error } } } })
				return
			end

			on_done(output)
		end)
	end)
end

function M.count_char(on_done, _, view)
	run_python("count_char.py", {}, on_done, view)
end

function M.count_command(on_done, _, view)
	local options = config.options
	run_python("count_command.py", {
		table.concat(options.commands.exec_keys, ","),
		table.concat(options.commands.abort_keys, ","),
	}, on_done, view)
end

function M.count_typo(on_done, _, view)
	run_python("count_typo.py", {}, on_done, view)
end

function M.count_during_time(on_done, params, view)
	local options = config.options.during_time
	local bin_seconds = params and params.bin_seconds or options.bin_seconds
	run_python("count_during_time.py", {
		tostring(bin_seconds),
		table.concat(options.bin_steps, ","),
		tostring(options.max_bins),
	}, on_done, view)
end

-- setup() が後から呼ばれても設定が反映されるように、開くたびに組み立てる
function M.analyses()
	return {
		{
			name = t("analysis_count_char"),
			description = t("about_count_char"),
			run = M.count_char,
		},
		{
			name = t("analysis_count_command"),
			description = t("about_count_command"),
			run = M.count_command,
		},
		{
			name = t("analysis_count_typo"),
			description = t("about_count_typo"),
			run = M.count_typo,
		},
		{
			name = t("analysis_count_during_time"),
			description = t("about_count_during_time"),
			run = M.count_during_time,
			adjust = {
				param = "bin_seconds",
				label = t("adjust_interval"),
				unit = t("unit_seconds"),
				steps = config.options.during_time.bin_steps,
			},
		},
	}
end

vim.api.nvim_create_user_command("Habit", function()
	ui.open(M.analyses())
end, {})

return M
