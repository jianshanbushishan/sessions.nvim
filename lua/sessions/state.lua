local data_path = vim.fn.stdpath("data")

return {
  save_path = data_path .. "/sessions",
  shada_path = data_path .. "/shada",
  cur_session = nil,
  session_name = "",
  plugin = "Session.nvim",
  session_group = vim.api.nvim_create_augroup("sessions.nvim", { clear = true }),
}
