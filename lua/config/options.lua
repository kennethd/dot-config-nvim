-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- zig doesn't work w/tree-sitter; don't want bloat of vs tools
vim.env.CC = "gcc"

-- built-in completion on <Tab> instead of blink.cmp
require("config.completion")
