local M = {}

local config = require("translate.config")

local state = {
  bufnr = nil,
  winid = nil,
}

local function create_window()
  local ui = config.options.ui
  local width = ui.width
  local height = ui.height

  local col = math.floor((vim.o.columns - width) / 2)
  local row = math.floor((vim.o.lines - height) / 2)

  local bufnr = vim.api.nvim_create_buf(false, true)
  vim.bo[bufnr].buftype = "nofile"
  vim.bo[bufnr].filetype = "translate"

  local winid = vim.api.nvim_open_win(bufnr, true, {
    relative = "editor",
    width = width,
    height = height,
    col = col,
    row = row,
    style = "minimal",
    border = ui.border,
    title = ui.title,
    title_pos = "center",
  })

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
end

function M.toggle()
  if state.winid and vim.api.nvim_win_is_valid(state.winid) then
    M.close()
  else
    M.open()
  end
end

function M.set_content(lines)
  if not state.bufnr then return end

  if type(lines) == "string" then
    lines = vim.split(lines, "\n")
  end

  vim.bo[state.bufnr].modifiable = true
  vim.api.nvim_buf_set_lines(state.bufnr, 0, -1, false, lines)
  vim.bo[state.bufnr].modifiable = false
end

function M.set_loading()
  M.set_content({ "Translating..." })
end

function M.set_error(msg)
  M.set_content({ "Error: " .. msg })
end

return M
