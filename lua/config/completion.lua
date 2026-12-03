-- Built-in insert-mode completion, shown only when asked for.
-- (Replaces LazyVim's blink.cmp, which is disabled in lua/plugins/completion.lua.)
--
--   <Tab>        after a word: open the menu; with the menu open: next match;
--                anywhere else: a literal tab (or jump to the next snippet field)
--   <S-Tab>      previous match
--   <C-n>/<C-p>  words from buffers + the tags file, exactly as in Vim
--   <C-x><C-o>   LSP completion (language-aware)
--   <C-x><C-]>   tags only
--   <C-y>        accept; for LSP items this also applies extras such as auto-imports
--
-- <Tab> uses the LSP when a language server is attached to the buffer,
-- otherwise falls back to <C-n> (buffers + tags).

vim.opt.completeopt = { "menuone", "popup" } -- like Vim: first match is inserted immediately
vim.opt.complete = { ".", "w", "b", "u", "t" } -- buffers + tags (Neovim's default)

-- Let LSP completion apply its extras on <C-y>; never trigger it automatically.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("user_completion", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = false })
    end
  end,
})

local function has_lsp_completion()
  return #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/completion" }) > 0
end

-- Is the character before the cursor part of a word ('iskeyword'),
-- or a "." after which a language server can offer members?
local function after_word()
  local col = vim.fn.col(".") - 1
  if col == 0 then
    return false
  end
  local char = vim.api.nvim_get_current_line():sub(col, col)
  return vim.fn.match(char, [[\k]]) >= 0 or (char == "." and has_lsp_completion())
end

vim.keymap.set("i", "<Tab>", function()
  if vim.fn.pumvisible() == 1 then
    return "<C-n>"
  end
  if vim.snippet.active({ direction = 1 }) then
    return "<Cmd>lua vim.snippet.jump(1)<CR>"
  end
  if not after_word() then
    return "<Tab>"
  end
  return has_lsp_completion() and "<C-x><C-o>" or "<C-n>"
end, { expr = true, desc = "Complete / next match / tab" })

vim.keymap.set("i", "<S-Tab>", function()
  if vim.fn.pumvisible() == 1 then
    return "<C-p>"
  end
  if vim.snippet.active({ direction = -1 }) then
    return "<Cmd>lua vim.snippet.jump(-1)<CR>"
  end
  return "<S-Tab>"
end, { expr = true, desc = "Previous match" })
