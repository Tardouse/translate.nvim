local M = {}

local config = require("translate.config")

local function get_prompt(target_lang)
  if target_lang == "zh" then
    return "You are a translator. Translate the following text to Chinese. Only output the translation, nothing else."
  else
    return "You are a translator. Translate the following text to English. Only output the translation, nothing else."
  end
end

function M.translate(text, target_lang, callback)
  local cfg = config.get_backend_config("claude")
  local api_key = type(cfg.api_key) == "function" and cfg.api_key() or cfg.api_key

  if not api_key or api_key == "" then
    callback(nil, "Anthropic API key not set")
    return
  end

  local body = vim.json.encode({
    model = cfg.model,
    max_tokens = config.options.max_tokens,
    system = get_prompt(target_lang),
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
