-- translate.nvim - A Neovim plugin for Chinese-English translation
-- Supports multiple LLM backends: OpenAI, Gemini, Claude, DeepSeek

if vim.g.loaded_translate_nvim then
  return
end
vim.g.loaded_translate_nvim = true

-- Register commands
vim.api.nvim_create_user_command("Translate", function(opts)
  require("translate").translate(opts.args)
end, { nargs = "?", range = true, desc = "Translate selected text or input" })

vim.api.nvim_create_user_command("TranslateToEN", function()
  require("translate").translate_to("en")
end, { range = true, desc = "Translate to English" })

vim.api.nvim_create_user_command("TranslateToCN", function()
  require("translate").translate_to("zh")
end, { range = true, desc = "Translate to Chinese" })

vim.api.nvim_create_user_command("TranslateToggle", function()
  require("translate.ui.float").toggle()
end, { desc = "Toggle translation window" })

-- Set up highlight groups
vim.api.nvim_set_hl(0, "TranslateNormal", { link = "Normal", default = true })
vim.api.nvim_set_hl(0, "TranslateBorder", { link = "FloatBorder", default = true })
vim.api.nvim_set_hl(0, "TranslateTitle", { link = "Title", default = true })
