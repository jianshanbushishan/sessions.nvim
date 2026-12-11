local state = require("sessions.state")

local M = {}

function M:notify(message, level)
  vim.notify(message, level, { title = state.plugin })
end

function M:escape(path)
  return vim.fn.fnameescape(path)
end

function M:ensure_dir(path)
  local ok = pcall(vim.fs.mkdir, path, { parents = true })
  if ok then
    return
  end

  if vim.fn.isdirectory(path) == 0 then
    vim.fn.mkdir(path, "p")
  end
end

return M
