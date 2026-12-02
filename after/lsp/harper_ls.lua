---@brief
---
--- https://github.com/automattic/harper
---
--- Only 'SpellCheck' is kept enabled; every other rule (grammar, style,
--- punctuation, word-choice, ...) is disabled so harper-ls behaves as a pure
--- dictionary spell checker. The rule list is read from `harper-cli config`
--- when this file loads (first `:HarperToggle`), so linters added by a harper
--- update stay off too.

local linters = { SpellCheck = true }
if vim.fn.executable("harper-cli") == 1 then
	local out = vim.system({ "harper-cli", "config" }, { text = true }):wait()
	if out.code == 0 then
		for name in pairs(vim.json.decode(out.stdout)) do
			linters[name] = linters[name] or false
		end
	end
end

---@type vim.lsp.Config
return {
	filetypes = { "markdown", "tex", "plaintex" },
	settings = { ["harper-ls"] = { linters = linters } },
}
