_G.Config = {}

vim.pack.add({ "https://github.com/nvim-mini/mini.nvim" })

local misc = require("mini.misc")
Config.now = function(f)
	misc.safely("now", f)
end
Config.later = function(f)
	misc.safely("later", f)
end
Config.now_if_args = vim.fn.argc(-1) > 0 and Config.now or Config.later
Config.on_filetype = function(ft, f)
	misc.safely("filetype:" .. ft, f)
end

-- Inside Rex? `REX_SESSION` is not always exported, so also look for the Rex
-- server (`rex server run`, process name `rex`) among nvim's ancestors.
Config.in_rex = (function()
	if vim.env.REX_SESSION then
		return true
	end
	local pid = vim.uv.os_getppid()
	for _ = 1, 10 do
		local proc = pid and pid > 1 and vim.api.nvim_get_proc(pid)
		if not proc then
			return false
		end
		if proc.name == "rex" then
			return true
		end
		pid = proc.ppid
	end
	return false
end)()

local gr = vim.api.nvim_create_augroup("custom-config", {})
Config.new_autocmd = function(event, pattern, callback, desc)
	local opts = { group = gr, pattern = pattern, callback = callback, desc = desc }
	vim.api.nvim_create_autocmd(event, opts)
end

Config.on_packchanged = function(plugin_name, kinds, callback, desc)
	local f = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if not (name == plugin_name and vim.tbl_contains(kinds, kind)) then
			return
		end
		if not ev.data.active then
			vim.cmd.packadd(plugin_name)
		end
		callback()
	end
	Config.new_autocmd("PackChanged", "*", f, desc)
end
