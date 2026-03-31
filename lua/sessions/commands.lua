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
  end, { nargs = 1 })
end

return M
