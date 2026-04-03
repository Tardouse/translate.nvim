local M = {}

local config = require("translate.config")
local backends = require("translate.backends")
local locale = require("translate.locale")
local float = require("translate.ui.float")

function M.setup(opts)
  config.setup(opts)
end

local function get_text_from_positions(start_pos, end_pos)
  if start_pos[2] == 0 or end_pos[2] == 0 then
    return ""
  end

  if start_pos[2] > end_pos[2] or (start_pos[2] == end_pos[2] and start_pos[3] > end_pos[3]) then
    start_pos, end_pos = end_pos, start_pos
  end

  local lines = vim.fn.getline(start_pos[2], end_pos[2])
  if #lines == 0 then return "" end

  lines[#lines] = string.sub(lines[#lines], 1, end_pos[3])
  lines[1] = string.sub(lines[1], start_pos[3])

  return table.concat(lines, "\n")
end

local function get_active_visual_selection()
  -- Exit visual mode first to update '< and '> marks
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    vim.cmd('normal! "vy')
    local text = vim.fn.getreg("v")
    if text and text ~= "" then
      return text
    end
  end

  return ""
end

local function get_range_text(line1, line2)
  local start_line = math.min(line1, line2)
  local end_line = math.max(line1, line2)
  local lines = vim.fn.getline(start_line, end_line)

  if #lines == 0 then
    return ""
  end

  return table.concat(lines, "\n")
end

local function get_marked_range_text(line1, line2)
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")

  if start_pos[2] == 0 or end_pos[2] == 0 then
    return ""
  end

  local start_line = math.min(start_pos[2], end_pos[2])
  local end_line = math.max(start_pos[2], end_pos[2])
  if start_line ~= math.min(line1, line2) or end_line ~= math.max(line1, line2) then
    return ""
  end

  return get_text_from_positions(start_pos, end_pos)
end

local function get_command_text(opts)
  local text = get_active_visual_selection()
  if text ~= "" then
    return text
  end

  if type(opts) ~= "table" or type(opts.line1) ~= "number" or type(opts.line2) ~= "number" then
    return ""
  end

  if opts.range and opts.range > 0 then
    text = get_marked_range_text(opts.line1, opts.line2)
    if text ~= "" then
      return text
    end
  end

  return get_range_text(opts.line1, opts.line2)
end

local function detect_language(text)
  for i = 1, #text do
    local byte = string.byte(text, i)
    if byte >= 0x4E00 and byte <= 0x9FFF then
      return "zh-CN"
    end
  end
  -- Check for Chinese characters using pattern
  if text:match("[\228-\233][\128-\191][\128-\191]") then
    return "zh-CN"
  end
  return "en-US"
end

local function resolve_target_lang(text)
  if config.options.default_target_lang then
    return config.options.default_target_lang
  end

  local source_lang = detect_language(text)
  if locale.base(source_lang) == "zh" then
    return "en-US"
  end

  return "zh-CN"
end

function M.translate(input, opts)
  local text = input
  if not text or text == "" then
    text = get_command_text(opts)
  end

  if not text or text == "" then
    vim.notify("No text to translate", vim.log.levels.WARN)
    return
  end

  M.do_translate(text, resolve_target_lang(text))
end

function M.translate_to(target_lang, opts)
  local text = get_command_text(opts)
  if not text or text == "" then
    vim.notify("No text to translate", vim.log.levels.WARN)
    return
  end

  M.do_translate(text, target_lang)
end

function M.do_translate(text, target_lang, source_lang)
  target_lang = locale.normalize(target_lang)
  source_lang = locale.normalize(source_lang or "auto") or "auto"

  if not target_lang then
    vim.notify("Invalid target language", vim.log.levels.ERROR)
    return
  end

  float.open()
  float.set_loading()

  local backend_name = config.options.backend
  backends.request(backend_name, text, source_lang, target_lang, function(result, err)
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
