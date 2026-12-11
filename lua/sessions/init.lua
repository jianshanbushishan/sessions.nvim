local levels = vim.log.levels

local commands = require("sessions.commands")
local project = require("sessions.project")
local picker = require("sessions.select")
local state = require("sessions.state")
local storage = require("sessions.storage")
local utils = require("sessions.utils")

local M = {}
local defaults = {
  select = {
    max_height = 10,
  },
}

local function write_session(opts)
  return storage:write_current_session(opts)
end

local function select_session(names, max_name_len, workdirs, on_choice)
  local select_config = state.config.select or {}

  picker.open(names, {
    prompt = "select your session",
    max_height = select_config.max_height,
    max_name_len = max_name_len,
    workdirs = workdirs,
  }, on_choice)
end

local function set_autocmd()
  vim.api.nvim_clear_autocmds({ group = state.session_group })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = state.session_group,
    callback = function()
      local is_restart = vim.v.exitreason == "restart"
      write_session({ clear_shada = not is_restart })
    end,
  })
end

local function do_project_script(is_enter)
  if is_enter then
    project:enter(storage:get_workdir(state.session_name))
    return
  end

  project:leave()
end

local function save(name)
  if name == nil then
    if state.cur_session == nil then
      utils:notify("sessions.nvim: you must specify a session name.", levels.WARN)
      return false
    end
  else
    state.session_name = name
    state.cur_session = storage:get_path(name)
  end

  set_autocmd()
  return write_session({ clear_shada = false })
end

local function doload(path, name)
  state.cur_session = path
  state.session_name = name
  vim.opt.shada = "'50,<50,s100,:20,/30"

  do_project_script(true)

  vim.cmd("silent! source " .. utils:escape(state.cur_session))

  local shada_path = storage:get_shada_path(state.session_name)
  if vim.fn.filereadable(shada_path) > 0 then
    vim.cmd("delmarks A-Z")
    vim.fn.histdel(":")
    vim.fn.histdel("/")
    vim.fn.histdel("=")
    vim.fn.histdel("@")
    vim.fn.histdel(">")
    vim.cmd("rshada! " .. utils:escape(shada_path))
  end

  set_autocmd()
  utils:notify(("load session '%s' ok!"):format(name), levels.INFO)
end

local function load(name)
  local path = storage:get_path(name)
  if vim.fn.filereadable(path) == 0 then
    utils:notify(("sessions.nvim: file '%s' does not exist."):format(path), levels.WARN)
    return false
  end

  if state.cur_session ~= nil then
    if state.cur_session == path then
      return true
    end

    save()
    do_project_script(false)
    vim.cmd("clearjumps")
    vim.cmd("silent! %bd!")
  end

  vim.defer_fn(function()
    doload(path, name)
  end, 20)

  return true
end

local function loadlast()
  if state.cur_session ~= nil then
    utils:notify("sessions.nvim: you are working in a session yet.", levels.WARN)
    return false
  end

  local sessions = storage:list_sessions()
  local latest_session = sessions[1]
  if latest_session == nil then
    utils:notify("sessions.nvim: no session saved.", levels.WARN)
    return false
  end

  doload(latest_session.path, latest_session.name)
  return true
end

local function loadlist()
  local sessions = storage:list_sessions()
  if vim.tbl_isempty(sessions) then
    utils:notify("sessions.nvim: no session saved.", levels.WARN)
    return false
  end

  local max_name_len = 0
  local names = vim.tbl_map(function(session)
    if #session.name > max_name_len then
      max_name_len = #session.name
    end
    return session.name
  end, sessions)

  local workdirs = {}
  for _, session in ipairs(sessions) do
    workdirs[session.name] = session.workdir
  end

  select_session(names, max_name_len, workdirs, function(choice)
    if choice ~= nil and choice ~= "" then
      load(choice)
    end
  end)

  return true
end

M.save = save
M.load = load
M.loadlast = loadlast
M.loadlist = loadlist

function M.setup(opts)
  state.config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
  commands:setup({
    save = save,
    load = load,
    loadlast = loadlast,
    loadlist = loadlist,
  })
end

return M
