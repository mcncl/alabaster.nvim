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

vim.cmd(failures == 0 and "qa!" or "cquit")
