local M = {}

local completion_locales = {
  { code = "ar-SA", label = "Arabic (Saudi Arabia)" },
  { code = "bn-BD", label = "Bengali (Bangladesh)" },
  { code = "cs-CZ", label = "Czech (Czech Republic)" },
  { code = "da-DK", label = "Danish (Denmark)" },
  { code = "de-DE", label = "German (Germany)" },
  { code = "el-GR", label = "Greek (Greece)" },
  { code = "en-AU", label = "English (Australia)" },
  { code = "en-GB", label = "English (United Kingdom)" },
  { code = "en-US", label = "English (United States)" },
  { code = "es-ES", label = "Spanish (Spain)" },
  { code = "es-MX", label = "Spanish (Mexico)" },
  { code = "fi-FI", label = "Finnish (Finland)" },
  { code = "fr-CA", label = "French (Canada)" },
  { code = "fr-FR", label = "French (France)" },
  { code = "he-IL", label = "Hebrew (Israel)" },
  { code = "hi-IN", label = "Hindi (India)" },
  { code = "hu-HU", label = "Hungarian (Hungary)" },
  { code = "id-ID", label = "Indonesian (Indonesia)" },
  { code = "it-IT", label = "Italian (Italy)" },
  { code = "ja-JP", label = "Japanese (Japan)" },
  { code = "ko-KR", label = "Korean (South Korea)" },
  { code = "ms-MY", label = "Malay (Malaysia)" },
  { code = "nl-NL", label = "Dutch (Netherlands)" },
  { code = "no-NO", label = "Norwegian (Norway)" },
  { code = "pl-PL", label = "Polish (Poland)" },
  { code = "pt-BR", label = "Portuguese (Brazil)" },
  { code = "pt-PT", label = "Portuguese (Portugal)" },
  { code = "ro-RO", label = "Romanian (Romania)" },
  { code = "ru-RU", label = "Russian (Russia)" },
  { code = "sk-SK", label = "Slovak (Slovakia)" },
  { code = "sv-SE", label = "Swedish (Sweden)" },
  { code = "ta-IN", label = "Tamil (India)" },
  { code = "th-TH", label = "Thai (Thailand)" },
  { code = "tr-TR", label = "Turkish (Turkey)" },
  { code = "uk-UA", label = "Ukrainian (Ukraine)" },
  { code = "vi-VN", label = "Vietnamese (Vietnam)" },
  { code = "zh-CN", label = "Chinese (Simplified)" },
  { code = "zh-HK", label = "Chinese (Hong Kong)" },
  { code = "zh-TW", label = "Chinese (Traditional)" },
}

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

function M.normalize(code)
  if code == nil then
    return nil
  end

  code = trim(tostring(code))
  if code == "" then
    return nil
  end

  if code:lower() == "auto" then
    return "auto"
  end

  local parts = vim.split(code:gsub("_", "-"), "-", { plain = true, trimempty = true })
  if #parts == 0 then
    return nil
  end

  for index, part in ipairs(parts) do
    if index == 1 then
      parts[index] = part:lower()
    elseif #part == 4 then
      parts[index] = part:sub(1, 1):upper() .. part:sub(2):lower()
    elseif #part == 2 or #part == 3 then
      parts[index] = part:upper()
    else
      parts[index] = part:lower()
    end
  end

  return table.concat(parts, "-")
end

function M.base(code)
  local normalized = M.normalize(code)
  if not normalized or normalized == "auto" then
    return normalized
  end

  return normalized:match("^[^-]+")
end

function M.same_language(a, b)
  local base_a = M.base(a)
  local base_b = M.base(b)
  return base_a ~= nil and base_a == base_b
end

function M.complete(arg_lead)
  local lead = arg_lead and trim(tostring(arg_lead)) or ""
  local lead_lower = lead:lower()
  local normalized_lead = M.normalize(lead)
  local normalized_lower = normalized_lead and normalized_lead:lower() or nil
  local matches = {}

  for _, item in ipairs(completion_locales) do
    local code_lower = item.code:lower()
    local label_lower = item.label:lower()
    local matches_code = lead == ""
      or code_lower:find(lead_lower, 1, true) == 1
      or (normalized_lower and code_lower:find(normalized_lower, 1, true) == 1)
    local matches_label = lead ~= "" and label_lower:find(lead_lower, 1, true) == 1

    if matches_code or matches_label then
      matches[#matches + 1] = item.code
    end
  end

  return matches
end

return M
