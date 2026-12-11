local state = require("sessions.state")
local utils = require("sessions.utils")

local M = {}
local uv = vim.uv

local function unescape_vim_path(dir)
  return (dir:gsub("\\ ", " "))
end

local function get_workdir_from_path(path)
  local file = io.open(path, "r")
  if file == nil then
    return ""
  end

  local fallback_dir = ""
  for line in file:lines("*l") do
    local cmd, dir = line:match("^%s*([ltb]?cd)%s+(.+)$")
    if cmd ~= nil and dir ~= nil then
      dir = unescape_vim_path(dir)
      if cmd == "cd" or cmd == "tcd" then
        file:close()
        return dir
      end
      if fallback_dir == "" then
        fallback_dir = dir
      end
    end
  end

  file:close()
  return fallback_dir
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
  local dir_stat = uv.fs_stat(state.save_path)
  if not dir_stat or dir_stat.type ~= "directory" then
    return {}
  end

  local sessions = {}
  for filename, entry_type in vim.fs.dir(state.save_path) do
    if (entry_type == "file" or entry_type == nil) and filename:sub(-4) == ".vim" then
      local name = filename:sub(1, -5)
      local path = state.save_path .. "/" .. filename
      local stat = uv.fs_stat(path)
      sessions[#sessions + 1] = {
        name = name,
        path = path,
        workdir = get_workdir_from_path(path),
        last_edited = (stat and stat.mtime and stat.mtime.sec) or 0,
      }
    end
  end

  table.sort(sessions, function(left, right)
    return left.last_edited > right.last_edited
  end)

  return sessions
end

function M:write_current_session(opts)
  if state.cur_session == nil or state.session_name == "" then
    return false
  end

  utils:ensure_dir(state.save_path)
  utils:ensure_dir(state.shada_path)

  vim.cmd("mksession! " .. utils:escape(state.cur_session))
  vim.cmd("wshada! " .. utils:escape(self:get_shada_path(state.session_name)))

  if opts and opts.clear_shada then
    vim.opt.shada = ""
  end

  return true
end

return M
