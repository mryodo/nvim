-- Proof (github.com/eugenebokhan/proof-theme), ported from its Helix themes.
-- Follows 'background'; 'proof-dark' / 'proof-light' pin one variant.
vim.cmd("hi clear")
vim.g.colors_name = "proof"

-- stylua: ignore
local p = vim.o.background == "light" and {
  bg = "#f5f3ed", bg_dim = "#efede6", line = "#f0eee8", float = "#faf9f5", border = "#e4e1d8",
  ws = "#d7d5cd", sel = "#dce5da", fg = "#2f312d", muted = "#4b4d48", nr = "#8b877c",
  comment = "#716e64", punct = "#4b4d48", green = "#3d755d", yellow = "#87691f", warn = "#8b6d24",
  red = "#a44b42", blue = "#486f9b", purple = "#5b65b9", cyan = "#367478", hint = "#397c80",
} or {
  bg = "#1e211e", bg_dim = "#191c19", line = "#242724", float = "#282c27", border = "#30352e",
  ws = "#40443d", sel = "#354437", fg = "#deded5", muted = "#b6b8ac", nr = "#818679",
  comment = "#97958a", punct = "#aaa79a", green = "#99bc9c", yellow = "#d3b45b", warn = "#d3b45b",
  red = "#dc9488", blue = "#9ab8d4", purple = "#b0afe0", cyan = "#8ebdbc", hint = "#8ebdbc",
}

-- stylua: ignore
local hl = {
  Normal = { fg = p.fg, bg = p.bg }, NormalNC = { link = "Normal" },
  NormalFloat = { fg = p.fg, bg = p.float }, FloatBorder = { fg = p.nr, bg = p.float },
  FloatTitle = { fg = p.green, bg = p.float, bold = true },
  Cursor = { fg = p.bg, bg = p.green }, CursorLine = { bg = p.line }, CursorColumn = { bg = p.line },
  ColorColumn = { bg = p.line }, CursorLineNr = { fg = p.green, bold = true }, LineNr = { fg = p.nr },
  SignColumn = { bg = p.bg }, FoldColumn = { fg = p.nr }, Folded = { fg = p.comment, bg = p.line },
  WinSeparator = { fg = p.border }, VertSplit = { link = "WinSeparator" },
  StatusLine = { fg = p.fg, bg = p.bg_dim }, StatusLineNC = { fg = p.muted, bg = p.bg_dim },
  TabLine = { fg = p.muted, bg = p.bg_dim }, TabLineFill = { bg = p.bg_dim }, TabLineSel = { fg = p.fg, bg = p.bg, bold = true },
  WinBar = { fg = p.muted }, WinBarNC = { fg = p.nr },
  Pmenu = { fg = p.fg, bg = p.float }, PmenuSel = { bg = p.sel, bold = true }, PmenuSbar = { bg = p.float },
  PmenuThumb = { bg = p.border }, PmenuMatch = { fg = p.green, bold = true },
  Visual = { bg = p.sel }, Search = { fg = p.bg, bg = p.yellow }, CurSearch = { fg = p.bg, bg = p.green },
  IncSearch = { link = "CurSearch" }, Substitute = { link = "Search" }, MatchParen = { fg = p.green, bg = p.sel, bold = true },
  NonText = { fg = p.ws }, Whitespace = { fg = p.ws }, SpecialKey = { fg = p.ws }, EndOfBuffer = { fg = p.bg },
  Directory = { fg = p.blue }, Title = { fg = p.green, bold = true }, Question = { fg = p.green },
  ModeMsg = { fg = p.muted }, MoreMsg = { fg = p.green }, ErrorMsg = { fg = p.red }, WarningMsg = { fg = p.warn },
  QuickFixLine = { bg = p.sel }, WildMenu = { link = "PmenuSel" }, Conceal = { fg = p.nr },
  SpellBad = { sp = p.red, undercurl = true }, SpellCap = { sp = p.warn, undercurl = true },
  SpellRare = { sp = p.purple, undercurl = true }, SpellLocal = { sp = p.blue, undercurl = true },

  Comment = { fg = p.comment, italic = true }, Constant = { fg = p.yellow }, String = { fg = p.cyan },
  Character = { fg = p.cyan }, Number = { fg = p.red }, Boolean = { fg = p.red }, Float = { fg = p.red },
  Identifier = { fg = p.fg }, Function = { fg = p.green }, Statement = { fg = p.purple }, Keyword = { fg = p.purple },
  Operator = { fg = p.purple }, PreProc = { fg = p.purple }, Type = { fg = p.yellow }, Special = { fg = p.yellow },
  SpecialChar = { fg = p.yellow }, Tag = { fg = p.green }, Delimiter = { fg = p.punct }, Underlined = { fg = p.blue, underline = true },
  Todo = { fg = p.bg, bg = p.yellow, bold = true }, Error = { fg = p.red }, Added = { fg = p.green },
  Changed = { fg = p.warn }, Removed = { fg = p.red },

  ["@variable"] = { fg = p.fg }, ["@variable.builtin"] = { fg = p.purple }, ["@variable.parameter"] = { fg = p.fg },
  ["@variable.member"] = { fg = p.blue }, ["@property"] = { fg = p.blue }, ["@module"] = { fg = p.yellow },
  ["@label"] = { fg = p.yellow }, ["@constructor"] = { fg = p.green }, ["@attribute"] = { fg = p.purple },
  ["@function.macro"] = { fg = p.purple }, ["@string.regexp"] = { fg = p.yellow }, ["@string.escape"] = { fg = p.yellow },
  ["@punctuation.bracket"] = { fg = p.fg }, ["@comment.documentation"] = { fg = p.muted },
  ["@tag.attribute"] = { fg = p.purple }, ["@tag.delimiter"] = { fg = p.punct },
  ["@markup.heading"] = { fg = p.green, bold = true }, ["@markup.strong"] = { fg = p.blue, bold = true },
  ["@markup.italic"] = { fg = p.blue, italic = true }, ["@markup.link"] = { fg = p.blue },
  ["@markup.link.url"] = { fg = p.blue, underline = true }, ["@markup.raw"] = { fg = p.cyan },
  ["@markup.math"] = { fg = p.blue }, ["@markup.quote"] = { fg = p.muted, italic = true },
  ["@markup.list"] = { fg = p.purple }, ["@lsp.type.parameter"] = { fg = p.fg },

  DiagnosticError = { fg = p.red }, DiagnosticWarn = { fg = p.warn }, DiagnosticInfo = { fg = p.blue },
  DiagnosticHint = { fg = p.hint }, DiagnosticOk = { fg = p.green },
  DiagnosticUnderlineError = { sp = p.red, undercurl = true }, DiagnosticUnderlineWarn = { sp = p.warn, undercurl = true },
  DiagnosticUnderlineInfo = { sp = p.blue, undercurl = true }, DiagnosticUnderlineHint = { sp = p.hint, undercurl = true },
  LspInlayHint = { fg = p.hint, italic = true }, LspReferenceText = { bg = p.sel },
  LspReferenceRead = { bg = p.sel }, LspReferenceWrite = { bg = p.sel },

  DiffAdd = { bg = p.sel }, DiffDelete = { fg = p.red }, DiffChange = { bg = p.line }, DiffText = { bg = p.border },
  GitSignsAdd = { fg = p.green }, GitSignsChange = { fg = p.warn }, GitSignsDelete = { fg = p.red },
  MiniDiffSignAdd = { fg = p.green }, MiniDiffSignChange = { fg = p.warn }, MiniDiffSignDelete = { fg = p.red },

  -- VimTeX (same mapping the koda setup used)
  texMathZone = { link = "@markup.math" }, texMathDelimZone = { fg = p.blue, bold = true },
  texMathCmd = { link = "Function" }, texEnvArgName = { link = "Constant" }, texCmdPart = { link = "@markup.heading" },
  texPartArgTitle = { link = "@markup.heading" }, texRefArg = { link = "@markup.link" }, texSpecialChar = { link = "Delimiter" },
}
for name, spec in pairs(hl) do
  vim.api.nvim_set_hl(0, name, spec)
end

-- stylua: ignore
local ansi = vim.o.background == "light"
  and { "#2f312d", "#a44b42", "#3d755d", "#8b6d24", "#486f9b", "#5f6ac2", "#397c80", "#62665b",
        "#7a766d", "#b35046", "#417e63", "#97742a", "#4c78aa", "#716ac9", "#3d8489", "#2f312d" }
  or  { "#252922", "#dc9488", "#99bc9c", "#d3b45b", "#9ab8d4", "#b0afe0", "#8ebdbc", "#deded5",
        "#97958a", "#efaa9f", "#b2d2ad", "#e5cb80", "#b5cfe7", "#c9c3f0", "#a7d3cf", "#f5f3ed" }
for i, c in ipairs(ansi) do
  vim.g["terminal_color_" .. (i - 1)] = c
end
