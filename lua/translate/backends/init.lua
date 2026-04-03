local M = {}

local backends = {
  openai = "translate.backends.openai",
  gemini = "translate.backends.gemini",
  claude = "translate.backends.claude",
  deepseek = "translate.backends.deepseek",
  google = "translate.backends.google",
  bing = "translate.backends.bing",
}

function M.get(name)
  local module_path = backends[name]
  if not module_path then
    error("Unknown backend: " .. name)
  end
  return require(module_path)
end

function M.request(backend_name, text, source_lang, target_lang, callback)
  local backend = M.get(backend_name)
  backend.translate(text, source_lang, target_lang, callback)
end

return M
