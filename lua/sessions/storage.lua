local state = require("sessions.state")
local utils = require("sessions.utils")

local M = {}

local function get_workdir_from_path(path)
  local file = io.open(path, "r")
  if file == nil then
    return ""
  end

  for line in file:lines("*l") do
    local dir = line and line:match("^%s*[lt]?cd%s+(.+)$")
    if dir ~= nil then
      file:close()
      return dir
    end
  end

  file:close()
  return ""
end

function M:get_path(name)
  return state.save_path .. "/" .. name .. ".vim"
end

function M:get_shada_path(name)
  return state.shada_path .. "/" .. name .. ".shada"
end

function M:get_workdir(name)
  return get_workdir_from_path(self:get_path(name))
end

function M:list_sessions()
  if vim.fn.isdirectory(state.save_path) == 0 then
    return {}
  end

  local sessions = {}
  for _, filename in ipairs(vim.fn.readdir(state.save_path)) do
    if filename:sub(-4) == ".vim" then
      local name = vim.fn.fnamemodify(filename, ":t:r")
      local path = state.save_path .. "/" .. filename
      sessions[#sessions + 1] = {
        name = name,
        path = path,
        workdir = get_workdir_from_path(path),
        last_edited = vim.fn.getftime(path),
      }
    end
  end

  table.sort(sessions, function(left, right)
    return left.last_edited > right.last_edited
  end)

  return sessions
end

function M:write_current_session()
  if state.cur_session == nil or state.session_name == "" then
    return false
  end

  utils:ensure_dir(state.save_path)
  utils:ensure_dir(state.shada_path)

  vim.cmd("mksession! " .. utils:escape(state.cur_session))
  vim.cmd("wshada! " .. utils:escape(self:get_shada_path(state.session_name)))
  vim.opt.shada = ""
  return true
end

return M
