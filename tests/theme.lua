-- Run from the repository root: nvim --clean --headless -l tests/theme.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())

local failures = 0
local function test(name, run)
  vim.g.colors_name = nil
  package.loaded.alabaster = nil
  local ok, err = pcall(run)
  if ok then
    print("PASS: " .. name)
  else
    failures = failures + 1
    print("FAIL: " .. name .. ": " .. tostring(err))
  end
end

local function hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

-- The color a group draws with, after links and capture-name fallback.
local function fg(name)
  local id = vim.fn.synIDtrans(vim.fn.hlID(name))
  return vim.fn.synIDattr(id, "fg#", "gui"):upper()
end

test("toggle follows the displayed style", function()
  vim.o.background = "dark"
  vim.cmd.colorscheme("alabaster")
  assert(vim.o.background == "dark")
  vim.cmd("Alabaster toggle")
  assert(vim.o.background == "light", "first toggle must switch dark to light")
  vim.cmd("Alabaster toggle")
  assert(vim.o.background == "dark")
end)

test("style follows background unless explicitly set", function()
  vim.o.background = "light"
  vim.cmd.colorscheme("alabaster")
  assert(hl("Normal").fg == tonumber(require("alabaster").colors.light.fg:sub(2), 16))
  vim.o.background = "dark"
  assert(hl("Normal").fg == tonumber(require("alabaster").colors.dark.fg:sub(2), 16))
  require("alabaster").setup({ style = "light" })
  vim.o.background = "dark"
  vim.wait(100, function()
    return vim.o.background == "light"
  end)
  assert(vim.o.background == "light", "explicit style must win over background")
  assert(vim.g.colors_name == "alabaster")
  assert(hl("Normal").fg == tonumber(require("alabaster").colors.light.fg:sub(2), 16))
end)

test(":Alabaster overrides an explicit style for the session", function()
  require("alabaster").setup({ style = "light" })
  vim.cmd("Alabaster dark")
  assert(vim.o.background == "dark")
  assert(hl("Normal").fg == tonumber(require("alabaster").colors.dark.fg:sub(2), 16))
end)

test(":Alabaster reloads when background already matches", function()
  vim.o.background = "dark"
  vim.cmd.colorscheme("default")
  vim.cmd("Alabaster dark")
  assert(vim.g.colors_name == "alabaster")
end)

test("invalid style leaves the active theme and configuration unchanged", function()
  local theme = require("alabaster")
  theme.setup({ style = "dark" })
  local normal = hl("Normal")
  local ok = pcall(theme.setup, { style = "drak" })
  assert(not ok, "invalid style must report an error")
  assert(theme.config.style == "dark")
  assert(vim.deep_equal(normal, hl("Normal")))
end)

test("word diffs remain distinct from changed lines in both styles", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    assert(not vim.deep_equal(hl("DiffText"), hl("DiffChange")), style)
  end
end)

test("method calls stay neutral while definitions remain highlighted", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    assert(hl("@function.method.call").fg == hl("Normal").fg, style)
    local definition_fg = hl("@function.method").fg
    assert(definition_fg ~= nil and definition_fg == hl("Function").fg, style)
    assert(hl("@character").fg == hl("Constant").fg, style)
  end
end)

test("options survive colorscheme reloads and style switches", function()
  require("alabaster").setup({ style = "light", transparent = true, italic_comments = true })
  vim.cmd.colorscheme("alabaster")
  vim.cmd("Alabaster dark")
  assert(hl("Normal").bg == nil)
  assert(hl("NormalFloat").bg == nil)
  assert(hl("Comment").italic)
  assert(hl("@comment").italic)
end)

test("language server tokens highlight definitions but not uses", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    local entity = require("alabaster").colors[style].entity
    for _, kind in ipairs({ "class", "enum", "function", "interface", "macro", "method", "namespace", "struct" }) do
      local token = "@lsp.type." .. kind
      assert(fg(token .. ".rust") == "", style .. ": " .. token .. " must keep the color underneath")
      for _, modifier in ipairs({ "declaration", "definition" }) do
        token = "@lsp.typemod." .. kind .. "." .. modifier .. ".rust"
        assert(fg(token) == entity, style .. ": " .. token)
      end
    end
    -- Some servers send booleans as keywords and whole strings with escapes.
    assert(fg("@lsp.type.keyword") == "" and fg("@lsp.type.string") == "", style)
    assert(fg("@lsp.mod.readonly.cpp") == "", style .. ": const methods are not constants")
  end
end)

test("built-in calls, macros and constructors are not highlighted", function()
  local entity = require("alabaster").colors.light.entity
  require("alabaster").setup({ style = "light" })
  for _, capture in ipairs({ "@function.builtin.lua", "@function.macro.rust", "@constructor.python" }) do
    assert(fg(capture) == "", capture)
  end
  assert(fg("@module.builtin.lua") == require("alabaster").colors.light.fg)
  assert(fg("@function.macro.c") == entity, "C uses @function.macro for macro definitions")
end)

test("transparency clears floats but keeps cursor and column guides", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style, transparent = true })
    for _, group in ipairs({ "CursorLine", "CursorColumn", "ColorColumn", "CursorLineFold", "CursorLineSign" }) do
      assert(hl(group).bg ~= nil, style .. ": " .. group .. " must stay visible")
    end
    for _, group in ipairs({ "WhichKeyFloat", "NoicePopup", "NoiceCmdlinePopup", "NoiceMini" }) do
      assert(hl(group).bg == nil, style .. ": " .. group .. " must be transparent")
    end
    assert(dofile("lua/lualine/themes/alabaster.lua").normal.c.bg == "NONE", style)
  end
  require("alabaster").setup({ transparent = false })
  assert(dofile("lua/lualine/themes/alabaster.lua").normal.c.bg ~= "NONE")
end)

test("keywords stay plain in syntax files without Treesitter", function()
  vim.cmd("syntax on")
  require("alabaster").setup({ style = "light" })
  local plain = require("alabaster").colors.light.fg
  -- Each word is a keyword that its syntax file links to a highlighted group.
  for syntax, sample in pairs({
    clojure = { "(let [a b] c)", "let" },
    groovy = { "def a = b", "def" },
    javascript = { "function f() { }", "function" },
    lua = { "function f() end", "function", "end" },
    scala = { "private lazy val a = b", "private", "lazy" },
    sql = { "SELECT a FROM b WHERE c", "SELECT", "FROM", "WHERE" },
    swift = { "deinit { }", "deinit" },
    typescript = { "export const a = b as C", "export", "const", "as" },
    vim = { "function! F() abort", "function", "abort" },
    zig = { "const a = b; return a;", "const", "return" },
  }) do
    vim.cmd("enew!")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { sample[1] })
    vim.bo.syntax = syntax
    for i = 2, #sample do
      local group = vim.fn.synIDattr(vim.fn.synID(1, sample[1]:find(sample[i], 1, true), 1), "name")
      assert(group ~= "", syntax .. ": no syntax group for " .. sample[i])
      local color = fg(group)
      assert(color == "" or color == plain, syntax .. ": " .. sample[i] .. " is " .. group .. " " .. color)
    end
  end
end)

test("symbols are constants and Clojure def and let are plain", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    local c = require("alabaster").colors[style]
    for _, language in ipairs({ "clojure", "elixir", "ruby" }) do
      assert(fg("@string.special.symbol." .. language) == c.constant, style .. ": " .. language)
    end
    assert(fg("@keyword.clojure") == c.fg, style .. ": def and let must be plain")
    assert(fg("@string.special.symbol.blood") == c.escape, style .. ": Bloodlang uses it for quote splices")
  end
end)

local function luminance(color)
  local channels = {}
  for i, divisor in ipairs({ 65536, 256, 1 }) do
    local value = math.floor(color / divisor) % 256 / 255
    channels[i] = value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
  end
  return 0.2126 * channels[1] + 0.7152 * channels[2] + 0.0722 * channels[3]
end

test("interface text has at least 3:1 contrast", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    local normal = hl("Normal")
    for _, group in ipairs({
      "StatusLine",
      "StatusLineNC",
      "TabLine",
      "TabLineSel",
      "Search",
      "CurSearch",
      "DiagnosticError",
      "DiagnosticWarn",
      "DiagnosticInfo",
      "DiagnosticHint",
      "DiagnosticOk",
      "WarningMsg",
      "Added",
      "Changed",
      "Removed",
    }) do
      local colors = hl(group)
      local text, back = luminance(colors.fg or normal.fg), luminance(colors.bg or normal.bg)
      local ratio = (math.max(text, back) + 0.05) / (math.min(text, back) + 0.05)
      assert(ratio >= 3, ("%s: %s is %.2f:1"):format(style, group, ratio))
    end
  end
end)

test("active window and current match stand out", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    assert(not vim.deep_equal(hl("StatusLine"), hl("StatusLineNC")), style)
    assert(hl("CurSearch").bg ~= hl("Search").bg, style)
  end
end)

test("change and success colors come from the palette", function()
  for _, style in ipairs({ "light", "dark" }) do
    require("alabaster").setup({ style = style })
    local c = require("alabaster").colors[style]
    assert(fg("Added") == c.string and fg("Changed") == c.info and fg("Removed") == c.invalid_fg, style)
    assert(fg("DiagnosticOk") == c.string, style)
  end
end)

vim.cmd(failures == 0 and "qa!" or "cquit")
