-- 'lua_ls' overrides. Runtime version, `package.path` and the Neovim library
-- are injected per workspace by 'lazydev.nvim' (see 'plugin/94_completion.lua').
return {
	settings = {
		Lua = {
			workspace = { ignoreSubmodules = true }, -- Don't analyze code from submodules
		},
	},
}
