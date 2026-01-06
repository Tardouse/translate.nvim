local M = {}

local config = require("translate.config")
local backends = require("translate.backends")
local float = require("translate.ui.float")

function M.setup(opts)
  config.setup(opts)
end

local function get_visual_selection()
  -- Exit visual mode first to update '< and '> marks
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    vim.cmd('normal! "vy')
    local text = vim.fn.getreg("v")
    if text and text ~= "" then
      return text
    end
  end

  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")
  local lines = vim.fn.getline(start_pos[2], end_pos[2])

  if #lines == 0 then return "" end

  lines[#lines] = string.sub(lines[#lines], 1, end_pos[3])
  lines[1] = string.sub(lines[1], start_pos[3])

  return table.concat(lines, "\n")
end

local function detect_language(text)
  for i = 1, #text do
    local byte = string.byte(text, i)
    if byte >= 0x4E00 and byte <= 0x9FFF then
      return "zh"
    end
  end
  -- Check for Chinese characters using pattern
  if text:match("[\228-\233][\128-\191][\128-\191]") then
    return "zh"
  end
  return "en"
end

function M.translate(input)
  local text = input
  if not text or text == "" then
    text = get_visual_selection()
  end

  if not text or text == "" then
    vim.notify("No text to translate", vim.log.levels.WARN)
    return
  end

  local source_lang = detect_language(text)
  local target_lang = source_lang == "zh" and "en" or "zh"

  M.do_translate(text, target_lang)
end

function M.translate_to(target_lang)
  local text = get_visual_selection()
  if not text or text == "" then
    vim.notify("No text selected", vim.log.levels.WARN)
    return
  end

  M.do_translate(text, target_lang)
end

function M.do_translate(text, target_lang)
  float.open()
  float.set_loading()

  local backend_name = config.options.backend
  backends.request(backend_name, text, target_lang, function(result, err)
    vim.schedule(function()
      if err then
        float.set_error(err)
      else
        float.set_content(result)
      end
    end)
  end)
end

return M
