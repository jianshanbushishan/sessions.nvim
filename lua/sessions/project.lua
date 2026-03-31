local levels = vim.log.levels

local utils = require("sessions.utils")

local M = {}

function M:enter(workdir)
  if workdir == "" then
    return
  end

  local project_settings = vim.fs.joinpath(vim.fs.normalize(workdir), "project.lua")
  if vim.fn.filereadable(project_settings) == 0 then
    return
  end

  local ok, settings = pcall(dofile, project_settings)
  if not ok then
    utils:notify("sessions.nvim: failed to load project.lua: " .. settings, levels.ERROR)
    return
  end

  if type(settings) ~= "table" then
    return
  end

  if type(settings.enter) == "function" then
    local enter_ok, enter_err = pcall(settings.enter)
    if not enter_ok then
      utils:notify("sessions.nvim: project enter() failed: " .. enter_err, levels.ERROR)
    end
  end

  vim.g.session_settings = settings
end

function M:leave()
  local settings = vim.g.session_settings
  if type(settings) == "table" and type(settings.exit) == "function" then
    local ok, err = pcall(settings.exit)
    if not ok then
      utils:notify("sessions.nvim: project exit() failed: " .. err, levels.ERROR)
    end
  end

  vim.g.session_settings = nil
end

return M
