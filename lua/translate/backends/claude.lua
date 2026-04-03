local M = {}

local config = require("translate.config")
local prompt = require("translate.backends.prompt")

function M.translate(text, source_lang, target_lang, callback)
  _ = source_lang
  local cfg = config.get_backend_config("claude")
  local api_key = type(cfg.api_key) == "function" and cfg.api_key() or cfg.api_key

  if not api_key or api_key == "" then
    callback(nil, "Anthropic API key not set")
    return
  end

  local body = vim.json.encode({
    model = cfg.model,
    max_tokens = config.options.max_tokens,
    system = prompt.build(target_lang),
    messages = {
      { role = "user", content = text },
    },
  })

  local args = {
    "-s", "-X", "POST",
    "-H", "Content-Type: application/json",
    "-H", "x-api-key: " .. api_key,
    "-H", "anthropic-version: 2023-06-01",
    "-d", body,
    cfg.url,
  }

  vim.fn.jobstart({ "curl", unpack(args) }, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      local result = table.concat(data, "")
      if result == "" then return end
      local ok, json = pcall(vim.json.decode, result)
      if ok and json.content and json.content[1] then
        callback(json.content[1].text)
      else
        callback(nil, json.error and json.error.message or "Unknown error")
      end
    end,
    on_stderr = function(_, data)
      local err = table.concat(data, "")
      if err ~= "" then
        callback(nil, err)
      end
    end,
  })
end

return M
