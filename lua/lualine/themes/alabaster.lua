-- Lualine theme for Alabaster
-- Supports both light and dark modes based on vim.o.background

local function generate_theme()
  local alabaster = require("alabaster")
  local c = alabaster.colors[vim.o.background]
  local bg = alabaster.config.transparent and "NONE" or c.line_highlight

  return {
    normal = {
      a = { fg = c.bg, bg = c.entity, gui = "bold" },
      b = { fg = c.fg, bg = c.statusline_bg },
      c = { fg = c.statusline_fg, bg = bg },
    },
    insert = {
      a = { fg = c.bg, bg = c.string, gui = "bold" },
      b = { fg = c.fg, bg = c.statusline_bg },
      c = { fg = c.statusline_fg, bg = bg },
    },
    visual = {
      a = { fg = c.bg, bg = c.constant, gui = "bold" },
      b = { fg = c.fg, bg = c.statusline_bg },
      c = { fg = c.statusline_fg, bg = bg },
    },
    replace = {
      a = { fg = c.bg, bg = c.comment, gui = "bold" },
      b = { fg = c.fg, bg = c.statusline_bg },
      c = { fg = c.statusline_fg, bg = bg },
    },
    command = {
      a = { fg = c.bg, bg = c.warning, gui = "bold" },
      b = { fg = c.fg, bg = c.statusline_bg },
      c = { fg = c.statusline_fg, bg = bg },
    },
    inactive = {
      a = { fg = c.statusline_fg, bg = bg },
      b = { fg = c.statusline_fg, bg = bg },
      c = { fg = c.statusline_fg, bg = bg },
    },
  }
end

return generate_theme()
