local M = {}

function M:setup(handlers)
  vim.api.nvim_create_user_command("SessionsSave", function(opts)
    handlers.save(opts.args ~= "" and opts.args or nil)
  end, { nargs = "?" })

  vim.api.nvim_create_user_command("SessionsLoadLast", function()
    handlers.loadlast()
  end, {})

  vim.api.nvim_create_user_command("SessionsLoadList", function()
    handlers.loadlist()
  end, {})

  vim.api.nvim_create_user_command("SessionsLoad", function(opts)
    handlers.load(opts.args)
  end, {
    nargs = 1,
    complete = function(arg_lead)
      local storage = require("sessions.storage")
      local names = {}
      for _, session in ipairs(storage:list_sessions()) do
        if arg_lead == "" or session.name:sub(1, #arg_lead) == arg_lead then
          names[#names + 1] = session.name
        end
      end
      return names
    end,
  })
end

return M
