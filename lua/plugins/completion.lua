-- Use Neovim's built-in completion instead of blink.cmp: no menu pops up while typing.
-- The replacement setup (keys, sources) is in lua/config/completion.lua.
return {
  { "saghen/blink.cmp", enabled = false },
}
