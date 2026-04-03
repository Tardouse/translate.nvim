local M = {}

local config = require("translate.config")

local function join_chunks(chunks)
  local lines = {}

  for _, chunk in ipairs(chunks or {}) do
    if chunk and chunk ~= "" then
      table.insert(lines, chunk)
    end
  end

  return table.concat(lines, "\n")
end

local function get_script_path()
  local matches = vim.api.nvim_get_runtime_file("python/translate_web.py", false)
  return matches[1]
end

function M.translate(engine, text, source_lang, target_lang, callback)
  local python_cmd = config.options.python_cmd or "python3"
  if vim.fn.executable(python_cmd) ~= 1 then
    callback(nil, string.format("`%s` is required for the %s backend", python_cmd, engine))
    return
  end

  local script = get_script_path()
  if not script then
    callback(nil, "python/translate_web.py not found in runtimepath")
    return
  end

  local stdout_chunks = {}
  local stderr_chunks = {}
  local args = {
    python_cmd,
    script,
    "--engine",
    engine,
    "--source-lang",
    source_lang or "auto",
    "--target-lang",
    target_lang,
    text,
  }

  local job_id = vim.fn.jobstart(args, {
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then
        vim.list_extend(stdout_chunks, data)
      end
    end,
    on_stderr = function(_, data)
      if data then
        vim.list_extend(stderr_chunks, data)
      end
    end,
    on_exit = function(_, code)
      local stderr = join_chunks(stderr_chunks)
      if code ~= 0 then
        callback(nil, stderr ~= "" and stderr or string.format("%s backend exited with code %d", engine, code))
        return
      end

      local stdout = join_chunks(stdout_chunks)
      if stdout == "" then
        callback(nil, stderr ~= "" and stderr or "Translation helper returned an empty response")
        return
      end

      local ok, payload = pcall(vim.json.decode, stdout)
      if not ok then
        callback(nil, "Failed to decode translation helper response")
        return
      end

      if payload.error and payload.error ~= "" then
        callback(nil, payload.error)
        return
      end

      if not payload.translation or payload.translation == "" then
        callback(nil, "Translation result is empty")
        return
      end

      callback(payload.translation)
    end,
  })

  if job_id <= 0 then
    callback(nil, "Failed to start translation helper")
  end
end

return M
