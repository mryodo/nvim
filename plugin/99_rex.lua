-- rex-navigator: <C-h/j/k/l> across Neovim windows and Rex panes.
-- Only active inside Rex; elsewhere mini.basics' window maps stay.
-- Companion half lives in ~/.config/rex/init.lua.
if not Config.in_rex then
	return
end

-- `rex` on PATH is Homebrew's Perl deployment tool, not the Rex CLI
local rex_cmd = vim.env.HOME
	.. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"

local setup = function()
	vim.pack.add({ "https://github.com/baggiponte/rex-navigator.nvim" })
	require("rex-navigator").setup({ rex_cmd = rex_cmd })
end

Config.later(function()
	if vim.env.REX_SESSION or not vim.env.REX_BLOCK then
		return setup()
	end
	-- Rex exports `REX_BLOCK` but (currently) not `REX_SESSION`, which the plugin
	-- needs: ask the server which session owns this block (~25ms, async).
	local cmd = { rex_cmd, "--autostart=false", "--timeout", "2s", "do", "-b", vim.env.REX_BLOCK }
	vim.list_extend(cmd, { "-e", "return rex.session_id" })
	vim.system(cmd, { text = true }, function(r)
		local session = r.code == 0 and vim.trim(r.stdout or ""):gsub('^"(.*)"$', "%1") or ""
		vim.schedule(function()
			if session ~= "" then
				vim.env.REX_SESSION = session
			end
			setup()
		end)
	end)
end)
