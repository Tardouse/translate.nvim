local M = {}

local web = require("translate.backends.web")

function M.translate(text, source_lang, target_lang, callback)
  web.translate("google", text, source_lang, target_lang, callback)
end

return M
