local M = {}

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

return M
