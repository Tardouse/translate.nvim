local M = {}

local config = require("translate.config")

local state = {
  bufnr = nil,
  winid = nil,
  anchor_winid = nil,
}

local function clamp(value, min_value, max_value)
  if value < min_value then
    return min_value
  end

  if value > max_value then
    return max_value
  end

  return value
end

local function normalize_lines(lines)
  if type(lines) == "string" then
    lines = vim.split(lines, "\n", { plain = true })
  end

  if type(lines) ~= "table" or vim.tbl_isempty(lines) then
    return { "" }
  end

  return lines
end

local function has_border(border)
  return border and border ~= "none"
end

local function get_anchor_winid()
  if state.anchor_winid and vim.api.nvim_win_is_valid(state.anchor_winid) then
    return state.anchor_winid
  end

  state.anchor_winid = vim.api.nvim_get_current_win()

  return state.anchor_winid
end

local function get_anchor_context(winid)
  local position = vim.api.nvim_win_get_position(winid)
  local ok, metrics = pcall(vim.api.nvim_win_call, winid, function()
    return {
      height = vim.fn.winheight(0),
      width = vim.fn.winwidth(0),
      screen_row = vim.fn.winline(),
      screen_col = vim.fn.wincol(),
    }
  end)

  if not ok then
    metrics = {
      height = vim.api.nvim_win_get_height(winid),
      width = vim.api.nvim_win_get_width(winid),
      screen_row = 1,
      screen_col = 1,
    }
  end

  return {
    top = position[1],
    left = position[2],
    height = math.max(metrics.height, 1),
    width = math.max(metrics.width, 1),
    screen_row = math.max(metrics.screen_row, 1),
    screen_col = math.max(metrics.screen_col, 1),
  }
end

local function measure_content(lines, max_width)
  local width = 1

  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line))
  end

  width = clamp(width, 1, max_width)

  local height = 0
  for _, line in ipairs(lines) do
    local line_width = vim.fn.strdisplaywidth(line)
    height = height + math.max(1, math.ceil(math.max(line_width, 1) / width))
  end

  return width, math.max(height, 1)
end

local function get_window_config(lines)
  local ui = config.options.ui
  local anchor_winid = get_anchor_winid()
  local anchor = get_anchor_context(anchor_winid)
  local border_size = has_border(ui.border) and 2 or 0
  local max_width = math.max(1, math.min(ui.width, math.max(anchor.width - border_size, 1)))
  local content_width, desired_height = measure_content(lines, max_width)

  local available_above = math.max(anchor.screen_row - 1, 0)
  local available_below = math.max(anchor.height - anchor.screen_row, 0)
  local usable_above = math.max(available_above - border_size, 0)
  local usable_below = math.max(available_below - border_size, 0)
  local prefer_below = anchor.screen_row <= math.ceil(anchor.height / 2)
  local place_below = prefer_below

  if prefer_below then
    if usable_below == 0 and usable_above > 0 then
      place_below = false
    elseif desired_height > usable_below and usable_above > usable_below then
      place_below = false
    end
  else
    if usable_above == 0 and usable_below > 0 then
      place_below = true
    elseif desired_height > usable_above and usable_below > usable_above then
      place_below = true
    end
  end

  local usable_height = place_below and usable_below or usable_above
  if usable_height == 0 then
    usable_height = math.max(usable_above, usable_below, 1)
  end

  local content_height = clamp(desired_height, 1, usable_height)
  local total_width = content_width + border_size
  local total_height = content_height + border_size
  local cursor_row = anchor.top + anchor.screen_row - 1
  local cursor_col = anchor.left + anchor.screen_col - 1
  local row = place_below and (cursor_row + 1) or (cursor_row - total_height)
  local max_row = anchor.top + math.max(anchor.height - total_height, 0)
  local max_col = anchor.left + math.max(anchor.width - total_width, 0)

  row = clamp(row, anchor.top, max_row)
  local col = clamp(cursor_col, anchor.left, max_col)

  return {
    relative = "editor",
    width = content_width,
    height = content_height,
    col = col,
    row = row,
    style = "minimal",
    border = ui.border,
    title = ui.title,
    title_pos = "center",
  }
end

local function create_window()
  local bufnr = vim.api.nvim_create_buf(false, true)
  vim.bo[bufnr].buftype = "nofile"
  vim.bo[bufnr].filetype = "translate"
  vim.bo[bufnr].modifiable = false

  local winid = vim.api.nvim_open_win(bufnr, true, get_window_config({ "" }))

  vim.wo[winid].wrap = true
  vim.wo[winid].linebreak = true

  return bufnr, winid
end

local function setup_keymaps(bufnr)
  local keys = config.options.keys
  local close_keys = type(keys.close) == "table" and keys.close or { keys.close }

  for _, key in ipairs(close_keys) do
    vim.keymap.set("n", key, function()
      M.close()
    end, { buffer = bufnr, silent = true })
  end

  vim.keymap.set("n", keys.copy, function()
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local text = table.concat(lines, "\n")
    vim.fn.setreg("+", text)
    vim.notify("Translation copied!", vim.log.levels.INFO)
  end, { buffer = bufnr, silent = true })
end

function M.open()
  state.anchor_winid = vim.api.nvim_get_current_win()

  if state.winid and vim.api.nvim_win_is_valid(state.winid) then
    return state.bufnr, state.winid
  end

  state.bufnr, state.winid = create_window()
  setup_keymaps(state.bufnr)

  return state.bufnr, state.winid
end

function M.close()
  if state.winid and vim.api.nvim_win_is_valid(state.winid) then
    vim.api.nvim_win_close(state.winid, true)
  end
  state.winid = nil
  state.bufnr = nil
  state.anchor_winid = nil
end

function M.set_content(lines)
  if not state.bufnr then return end

  lines = normalize_lines(lines)

  vim.bo[state.bufnr].modifiable = true
  vim.api.nvim_buf_set_lines(state.bufnr, 0, -1, false, lines)
  vim.bo[state.bufnr].modifiable = false

  if state.winid and vim.api.nvim_win_is_valid(state.winid) then
    vim.api.nvim_win_set_config(state.winid, get_window_config(lines))
  end
end

function M.set_loading()
  M.set_content({ "Translating..." })
end

function M.set_error(msg)
  M.set_content({ "Error: " .. msg })
end

return M
