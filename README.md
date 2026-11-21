# alabaster.nvim

A Neovim port of [Alabaster](https://github.com/tonsky/vscode-theme-alabaster), a minimal light and dark theme.

![Alabaster light and dark palettes on the same Lua example, split diagonally over a stone-textured background](assets/alabaster.png)

Only strings, constants, comments, and global definitions are highlighted. Keywords and everything else stay plain.

## Installation

Requires `termguicolors` (on by default in Neovim 0.10+ when the terminal supports it).

[vim.pack](https://neovim.io/doc/user/pack.html) (Neovim 0.12+):

```lua
vim.pack.add({ 'https://github.com/mcncl/alabaster.nvim' })
vim.cmd.colorscheme('alabaster')
```

[lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  'mcncl/alabaster.nvim',
  lazy = false,
  priority = 1000,
  config = function()
    vim.cmd.colorscheme('alabaster')
  end,
}
```

## Configuration

Call `setup()` before loading the colorscheme. All options are optional:

```lua
require('alabaster').setup({
  style = nil,             -- "light" or "dark"; nil follows 'background'
  transparent = false,     -- don't set a background colour
  italic_comments = false,
})
vim.cmd.colorscheme('alabaster')
```

By default the style follows `background`, which Neovim detects from your terminal. Set `style` to pin one.

`:Alabaster light|dark|toggle` switches style for the current session.

## Lualine

```lua
require('lualine').setup({ options = { theme = 'alabaster' } })
```

## Ghostty

Copy `extras/ghostty/*` to `~/.config/ghostty/themes/`, then add:

```ini
theme = light:alabaster-light,dark:alabaster-dark
```

## Credits

Original theme by [Nikita Prokopov](https://github.com/tonsky). Licensed under the [MIT License](LICENSE).
