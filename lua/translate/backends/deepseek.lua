local M = {}

local config = require("translate.config")
local prompt = require("translate.backends.prompt")

function M.translate(text, source_lang, target_lang, callback)
  _ = source_lang
  local cfg = config.get_backend_config("deepseek")
  local api_key = type(cfg.api_key) == "function" and cfg.api_key() or cfg.api_key

  if not api_key or api_key == "" then
    callback(nil, "DeepSeek API key not set")
    return
  end

  local body = vim.json.encode({
    model = cfg.model,
    messages = {
      { role = "system", content = prompt.build(target_lang) },
      { role = "user", content = text },
    },
    temperature = config.options.temperature,
    max_tokens = config.options.max_tokens,
  })

  local args = {
    "-s", "-X", "POST",
    "-H", "Content-Type: application/json",
    "-H", "Authorization: Bearer " .. api_key,
    "-d", body,
    cfg.url,
  }

  vim.fn.jobstart({ "curl", unpack(args) }, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      local result = table.concat(data, "")
      if result == "" then return end
      local ok, json = pcall(vim.json.decode, result)
      if ok and json.choices and json.choices[1] then
        callback(json.choices[1].message.content)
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
