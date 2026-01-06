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
  local cfg = config.get_backend_config("deepseek")
  local api_key = type(cfg.api_key) == "function" and cfg.api_key() or cfg.api_key

  if not api_key or api_key == "" then
    callback(nil, "DeepSeek API key not set")
    return
  end

  local body = vim.json.encode({
    model = cfg.model,
    messages = {
      { role = "system", content = get_prompt(target_lang) },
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
