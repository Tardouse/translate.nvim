local M = {}

local config = require("translate.config")

local function get_prompt(target_lang)
  if target_lang == "zh" then
    return "Translate the following text to Chinese. Only output the translation, nothing else."
  else
    return "Translate the following text to English. Only output the translation, nothing else."
  end
end

function M.translate(text, target_lang, callback)
  local cfg = config.get_backend_config("gemini")
  local api_key = type(cfg.api_key) == "function" and cfg.api_key() or cfg.api_key

  if not api_key or api_key == "" then
    callback(nil, "Gemini API key not set")
    return
  end

  local url = string.format(
    "%s/%s:generateContent?key=%s",
    cfg.url, cfg.model, api_key
  )

  local body = vim.json.encode({
    contents = {
      {
        parts = {
          { text = get_prompt(target_lang) .. "\n\n" .. text },
        },
      },
    },
    generationConfig = {
      temperature = config.options.temperature,
      maxOutputTokens = config.options.max_tokens,
    },
  })

  local args = {
    "-s", "-X", "POST",
    "-H", "Content-Type: application/json",
    "-d", body,
    url,
  }

  vim.fn.jobstart({ "curl", unpack(args) }, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      local result = table.concat(data, "")
      if result == "" then return end
      local ok, json = pcall(vim.json.decode, result)
      if ok and json.candidates and json.candidates[1] then
        local content = json.candidates[1].content
        if content and content.parts and content.parts[1] then
          callback(content.parts[1].text)
          return
        end
      end
      callback(nil, json.error and json.error.message or "Unknown error")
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
