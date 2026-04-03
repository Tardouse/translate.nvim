-- translate.nvim - A Neovim plugin for text translation
-- Supports LLM and web translation backends

if vim.g.loaded_translate_nvim then
  return
end
vim.g.loaded_translate_nvim = true

-- Register commands
vim.api.nvim_create_user_command("Translate", function(opts)
  require("translate").translate(opts.args, opts)
end, { nargs = "?", range = true, desc = "Translate selected text or input" })

vim.api.nvim_create_user_command("TranslateToEN", function(opts)
  require("translate").translate_to("en-US", opts)
end, { range = true, desc = "Translate to English" })

vim.api.nvim_create_user_command("TranslateToCN", function(opts)
  require("translate").translate_to("zh-CN", opts)
end, { range = true, desc = "Translate to Chinese" })

vim.api.nvim_create_user_command("TranslateTo", function(opts)
  require("translate").translate_to(opts.args, opts)
end, {
  nargs = 1,
  range = true,
  complete = function(arg_lead)
    return require("translate.locale").complete(arg_lead)
  end,
  desc = "Translate to target locale",
})

-- Set up highlight groups
vim.api.nvim_set_hl(0, "TranslateNormal", { link = "Normal", default = true })
vim.api.nvim_set_hl(0, "TranslateBorder", { link = "FloatBorder", default = true })
vim.api.nvim_set_hl(0, "TranslateTitle", { link = "Title", default = true })
