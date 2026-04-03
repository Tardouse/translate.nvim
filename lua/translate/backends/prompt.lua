local M = {}

function M.build(target_lang)
  return table.concat({
    "You are a translator.",
    string.format(
      "Translate the following text into the language specified by the locale code %s.",
      target_lang
    ),
    "Preserve the original meaning and formatting.",
    "Only output the translation, nothing else.",
  }, " ")
end

return M
