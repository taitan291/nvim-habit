local M = {}

local messages = {
	ja = {
		menu_footer = " j/k: 選ぶ  <CR>: 実行  q: 閉じる ",
		analysis_footer = " <BS>: メニュー  q: 閉じる ",
		table_footer = " <Tab>: 表に入る  <BS>: メニュー  q: 閉じる ",
		focus_footer = " j/k: 移動  /: 検索  n/N: 次/前  <Esc>: 出る  q: 閉じる ",
		adjust_footer = " +/-: %s  =: 入力  <BS>: メニュー  q: 閉じる ",
		menu_prompt = " 見たい分析を選んでください",
		analyzing = " 分析中...",
		redrawing = " 描き直し中... ",
		unknown_block = "nvimhabit: 知らない表示の種類です: %s",
		search_not_found = "nvimhabit: 見つかりません: %s",
		step_limit = "nvimhabit: %sはこれ以上変えられません（=で入力できます）",
		invalid_integer = "nvimhabit: 1以上の整数を入力してください",
		unknown_error = " 原因不明のエラーです",
		error_title = "エラー",
		notice_title = "お知らせ",
		script_not_found = "%s が見つかりません",
		json_parse_failed = "JSONを読めません: %s",
		log_write_failed = "nvimhabit: ログを書き込めません: %s",
		analysis_count_char = "よく押すキー",
		analysis_count_command = "コマンドの統計",
		analysis_count_typo = "打ち間違いの直し方",
		analysis_count_during_time = "起動ごとの統計",
		about_count_char = "どのキーを何回押したか",
		about_count_command = "成功率と使用回数",
		about_count_typo = "失敗してすぐ直した組",
		about_count_during_time = "起動時間の分布",
		adjust_interval = "区間",
		unit_seconds = "秒",
		image_failed = " 画像を表示できませんでした: %s",
		image_nvim_missing = "image.nvim がありません",
		image_unreadable = "画像を読めません",
	},
	en = {
		menu_footer = " j/k: select  <CR>: run  q: close ",
		analysis_footer = " <BS>: menu  q: close ",
		table_footer = " <Tab>: enter table  <BS>: menu  q: close ",
		focus_footer = " j/k: move  /: search  n/N: next/prev  <Esc>: leave  q: close ",
		adjust_footer = " +/-: %s  =: input  <BS>: menu  q: close ",
		menu_prompt = " Choose an analysis",
		analyzing = " Analyzing...",
		redrawing = " Redrawing... ",
		unknown_block = "nvimhabit: unknown block type: %s",
		search_not_found = "nvimhabit: not found: %s",
		step_limit = "nvimhabit: no further step for %s (use = to enter a value)",
		invalid_integer = "nvimhabit: enter an integer of 1 or more",
		unknown_error = " Unknown error",
		error_title = "Error",
		notice_title = "Notice",
		script_not_found = "%s not found",
		json_parse_failed = "Failed to parse JSON: %s",
		log_write_failed = "nvimhabit: failed to write log: %s",
		analysis_count_char = "Most Used Keys",
		analysis_count_command = "Command Stats",
		analysis_count_typo = "Typo Fixes",
		analysis_count_during_time = "Per-Session Stats",
		about_count_char = "How often each key is pressed",
		about_count_command = "Success rate and usage",
		about_count_typo = "Failed commands fixed right away",
		about_count_during_time = "Session length distribution",
		adjust_interval = "Interval",
		unit_seconds = "s",
		image_failed = " Could not display the image: %s",
		image_nvim_missing = "image.nvim is not installed",
		image_unreadable = "Could not read the image",
	},
}

-- 未対応の言語は ja にフォールバックする
function M.lang()
	local lang = require("nvimhabit.config").options.lang
	return messages[lang] and lang or "ja"
end

function M.t(key, ...)
	local template = messages[M.lang()][key] or messages.ja[key] or key
	if select("#", ...) > 0 then
		return string.format(template, ...)
	end
	return template
end

return M
