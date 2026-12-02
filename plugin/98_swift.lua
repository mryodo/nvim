local add = vim.pack.add

-- Loaded on the first `swift` buffer: nothing here is useful before that.
Config.on_filetype("swift", function()
	add({ "https://github.com/devswiftzone/swift.nvim" })
	require("swift").setup({
		features = {
			-- Off: swift.nvim uses the deprecated lspconfig framework.
			-- sourcekit is enabled in 'plugin/40_lsp.lua' instead.
			lsp = { enabled = false },
			formatter = {
				-- conform formats on save through sourcekit; this would run a second pass
				format_on_save = false,
				tool = "swift-format", -- or "swiftformat"
			},
		},
	})

	-- Xcode projects (.xcodeproj/.xcworkspace); swift.nvim only handles SwiftPM.
	-- Needs: brew install xcbeautify xcode-build-server
	add({
		"https://github.com/MunifTanjim/nui.nvim",
		"https://github.com/ibhagwan/fzf-lua", -- Its picker; else `later()` loads it too late
		"https://github.com/wojciech-kulik/xcodebuild.nvim",
	})
	require("xcodebuild").setup({})

	local function map_xcode(buf)
		local map = function(lhs, rhs, desc)
			vim.keymap.set("n", lhs, rhs, { buf = buf, desc = desc })
		end
		map("<leader>xb", "<cmd>XcodebuildBuild<cr>", "Xcode build")
		map("<leader>xr", "<cmd>XcodebuildBuildRun<cr>", "Xcode build & run")
		map("<leader>xt", "<cmd>XcodebuildTest<cr>", "Xcode test")
		map("<leader>xs", "<cmd>XcodebuildSetup<cr>", "Xcode setup project")
		map("<leader>xx", "<cmd>XcodebuildPicker<cr>", "Xcode actions")
	end
	-- This block runs inside the first buffer's `FileType`, so map it directly.
	map_xcode(vim.api.nvim_get_current_buf())
	Config.new_autocmd("FileType", "swift", function(args)
		map_xcode(args.buf)
	end, "Xcode keymaps")
end)
