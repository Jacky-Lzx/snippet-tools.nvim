local path = require("base_tools.path")
local M = {}
local buffers = {}

function M.normalize(value, cwd)
  local expanded = vim.fn.expand(value)
  return path.absolute(expanded ~= "" and expanded or ".", { cwd = cwd, symlinks = "all" })
end

function M.buffer(buf)
  buf = buf and buf ~= 0 and buf or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(buf) then
    return nil
  end
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or vim.bo[buf].buftype ~= "" then
    return nil
  end
  if not buffers[buf] or buffers[buf].name ~= name then
    buffers[buf] = { name = name, path = path.absolute(name, { symlinks = "all" }) }
  end
  return buffers[buf].path
end

function M.contains(root, path)
  return path ~= nil and (root == "/" or path:sub(1, #root + 1) == root .. "/")
end

function M.invalidate(buf)
  if buf then
    buffers[buf] = nil
  else
    buffers = {}
  end
end

return M
