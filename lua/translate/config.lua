local M = {}

M.defaults = {
  -- Default backend: openai, gemini, claude, deepseek
  backend = "openai",

  -- Backend configurations
  backends = {
    openai = {
      url = "https://api.openai.com/v1/chat/completions",
      model = "gpt-4o-mini",
      api_key = "",  -- Set your API key here
    },
    gemini = {
      url = "https://generativelanguage.googleapis.com/v1beta/models",
      model = "gemini-1.5-flash",
      api_key = "",  -- Set your API key here
    },
    claude = {
      url = "https://api.anthropic.com/v1/messages",
      model = "claude-3-5-sonnet-20241022",
      api_key = "",  -- Set your API key here
    },
    deepseek = {
      url = "https://api.deepseek.com/chat/completions",
      model = "deepseek-chat",
      api_key = "",  -- Set your API key here
    },
  },

  -- Model parameters
  temperature = 0.3,
  max_tokens = 2048,

  -- UI settings
  ui = {
    width = 60,
    height = 10,
    border = "rounded",
    title = " Translate ",
  },

  -- Keymaps
  keys = {
    close = { "q", "<Esc>" },
    copy = "y",
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

function M.get_backend_config(name)
  name = name or M.options.backend
  return M.options.backends[name]
end

return M
