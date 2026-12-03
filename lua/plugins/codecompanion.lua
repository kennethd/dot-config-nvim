-- AI chat against the local Ollama server. Chat only: nothing is ever inserted
-- into your code; yank what you want from the chat buffer yourself.
--
--   <leader>ac   toggle the chat split (creates one if none exists)
--   <leader>an   new chat
--   <leader>aa   (visual) add the selection to the chat as context
--
-- In the chat buffer: <CR> (normal) or <C-s> (normal/insert) sends,
-- q stops a response, ga switches model, gx clears, <C-c> closes.
-- Docs: :help codecompanion  (guides/running-local-models.md in the plugin repo)
return {
  "olimorris/codecompanion.nvim",
  dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
  cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions" },
  keys = {
    { "<leader>ac", "<cmd>CodeCompanionChat Toggle<cr>", desc = "AI chat (toggle)" },
    { "<leader>an", "<cmd>CodeCompanionChat<cr>", desc = "AI chat (new)" },
    { "<leader>aa", ":CodeCompanionChat Add<cr>", mode = "v", desc = "AI chat: add selection" },
  },
  opts = {
    adapters = {
      http = {
        ollama = function()
          return require("codecompanion.adapters").extend("ollama", {
            schema = {
              model = { default = "qwen2.5-coder:7b" },
              num_ctx = { default = 8192 }, -- context window; larger costs RAM (CPU-only machine)
              keep_alive = { default = "30m" }, -- keep the model loaded between questions
            },
          })
        end,
      },
    },
    -- Every interaction uses the local model; the plugin's default is Copilot.
    interactions = {
      chat = { adapter = "ollama" },
      inline = { adapter = "ollama" },
      cmd = { adapter = "ollama" },
      background = { adapter = "ollama" },
    },
  },
}
