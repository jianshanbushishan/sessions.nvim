local M = {}

local ns = vim.api.nvim_create_namespace("sessions.nvim.select")

local function display_width(text)
  return vim.fn.strdisplaywidth(text)
end

local function max_width(entries)
  local width = 0
  for _, entry in ipairs(entries) do
    width = math.max(width, display_width(entry.line))
  end

  return width
end

local function build_entries(items, workdirs, max_name_len)
  local entries = {}

  for _, item in ipairs(items) do
    local blanks = string.rep(" ", max_name_len - #item)
    entries[#entries + 1] = {
      name = item,
      workdir = workdirs[item] or "",
      line = ("%s%s    %s"):format(item, blanks, workdirs[item] or ""),
    }
  end

  return entries
end

local function filter_entries(entries, query)
  if query == "" then
    return vim.deepcopy(entries)
  end

  local lowered = query:lower()
  local filtered = {}

  for _, entry in ipairs(entries) do
    local haystack = ("%s %s"):format(entry.name, entry.workdir):lower()
    if haystack:find(lowered, 1, true) ~= nil then
      filtered[#filtered + 1] = vim.deepcopy(entry)
    end
  end

  return filtered
end

function M.open(items, opts, on_choice)
  opts = opts or {}

  local workdirs = opts.workdirs or {}
  local max_name_len = opts.max_name_len or 0
  local title = opts.prompt or "select"
  local entries = build_entries(items, workdirs, max_name_len)
  local list_height = math.min(math.max(#entries, 1), opts.max_height or 10)
  local inner_height = 1 + 1 + list_height
  local width = math.max(display_width(title) + 4, max_width(entries) + 6)

  width = math.min(width, math.max(40, vim.o.columns - 4))

  local row = math.max(0, math.floor((vim.o.lines - inner_height - 2) / 2) - 1)
  local col = math.max(0, math.floor((vim.o.columns - width) / 2))
  local previous_win = vim.api.nvim_get_current_win()

  local root_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[root_buf].bufhidden = "wipe"
  vim.bo[root_buf].buftype = "nofile"
  vim.bo[root_buf].modifiable = true

  local root_lines = { "", string.rep("─", width) }
  for _ = 1, list_height do
    root_lines[#root_lines + 1] = ""
  end
  vim.api.nvim_buf_set_lines(root_buf, 0, -1, false, root_lines)
  vim.bo[root_buf].modifiable = false
  vim.bo[root_buf].modified = false

  local root_win = vim.api.nvim_open_win(root_buf, false, {
    relative = "editor",
    row = row,
    col = col,
    width = width,
    height = inner_height,
    border = "single",
    style = "minimal",
    title = (" %s "):format(title),
    title_pos = "center",
  })

  vim.wo[root_win].winblend = 0
  vim.wo[root_win].wrap = false
  vim.wo[root_win].winhighlight =
    "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:NormalFloat,EndOfBuffer:NormalFloat"

  local prompt_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[prompt_buf].bufhidden = "wipe"
  vim.bo[prompt_buf].buftype = "prompt"
  vim.bo[prompt_buf].filetype = "sessions-select-prompt"
  vim.fn.prompt_setprompt(prompt_buf, "> ")
  vim.api.nvim_buf_set_lines(prompt_buf, 0, -1, false, { "" })

  local prompt_win = vim.api.nvim_open_win(prompt_buf, true, {
    relative = "win",
    win = root_win,
    row = 0,
    col = 0,
    width = width,
    height = 1,
    style = "minimal",
  })

  vim.wo[prompt_win].winblend = 0
  vim.wo[prompt_win].wrap = false
  vim.wo[prompt_win].number = false
  vim.wo[prompt_win].relativenumber = false
  vim.wo[prompt_win].signcolumn = "no"
  vim.wo[prompt_win].winhighlight = "Normal:NormalFloat,EndOfBuffer:NormalFloat"

  local list_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[list_buf].bufhidden = "wipe"
  vim.bo[list_buf].buftype = "nofile"
  vim.bo[list_buf].filetype = "sessions-select"
  vim.bo[list_buf].modifiable = false

  local list_win = vim.api.nvim_open_win(list_buf, false, {
    relative = "win",
    win = root_win,
    row = 2,
    col = 0,
    width = width,
    height = list_height,
    style = "minimal",
  })

  vim.wo[list_win].winblend = 0
  vim.wo[list_win].wrap = false
  vim.wo[list_win].number = false
  vim.wo[list_win].relativenumber = false
  vim.wo[list_win].signcolumn = "no"
  vim.wo[list_win].cursorline = false
  vim.wo[list_win].winhighlight = "Normal:NormalFloat,EndOfBuffer:NormalFloat"

  local closed = false
  local current_index = 1
  local filtered = vim.deepcopy(entries)

  local function focus_prompt()
    if not vim.api.nvim_win_is_valid(prompt_win) then
      return
    end

    vim.api.nvim_set_current_win(prompt_win)
    vim.cmd("startinsert")
  end

  local function close(choice)
    if closed then
      return
    end

    closed = true

    for _, win in ipairs({ prompt_win, list_win, root_win }) do
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
    end

    if vim.api.nvim_win_is_valid(previous_win) then
      vim.api.nvim_set_current_win(previous_win)
    end

    if on_choice ~= nil then
      on_choice(choice)
    end
  end

  local function choose_current()
    if #filtered == 0 then
      return
    end

    close(filtered[current_index].name)
  end

  local function sync_list_view()
    if not vim.api.nvim_win_is_valid(list_win) then
      return
    end

    local line = math.max(1, math.min(current_index, math.max(#filtered, 1)))
    vim.api.nvim_win_set_cursor(list_win, { line, 0 })
  end

  local function render_list()
    local lines = {}

    if #filtered == 0 then
      lines[1] = "No matching sessions"
      current_index = 1
    else
      current_index = math.min(current_index, #filtered)
      for index, entry in ipairs(filtered) do
        lines[index] = ("%d. %s"):format(index, entry.line)
      end
    end

    for index = #lines + 1, list_height do
      lines[index] = ""
    end

    vim.bo[list_buf].modifiable = true
    vim.api.nvim_buf_clear_namespace(list_buf, ns, 0, -1)
    vim.api.nvim_buf_set_lines(list_buf, 0, -1, false, lines)
    vim.bo[list_buf].modifiable = false
    vim.bo[list_buf].modified = false

    if #filtered == 0 then
      vim.api.nvim_buf_add_highlight(list_buf, ns, "Comment", 0, 0, -1)
      sync_list_view()
      return
    end

    for index, entry in ipairs(filtered) do
      local prefix_len = #tostring(index) + 1
      vim.api.nvim_buf_add_highlight(list_buf, ns, "Number", index - 1, 0, prefix_len)

      if entry.workdir ~= "" then
        local workdir_start = #lines[index] - #entry.workdir
        vim.api.nvim_buf_add_highlight(list_buf, ns, "Comment", index - 1, workdir_start, -1)
      end
    end

    vim.api.nvim_buf_add_highlight(list_buf, ns, "Visual", current_index - 1, 0, -1)
    sync_list_view()
  end

  local function get_query()
    local line = vim.api.nvim_buf_get_lines(prompt_buf, 0, 1, false)[1]
    line = line or ""
    line = line:gsub("^>%s*", "")
    return vim.trim(line)
  end

  local function refresh()
    filtered = filter_entries(entries, get_query())
    render_list()
  end

  local function move_selection(delta)
    if #filtered == 0 then
      return
    end

    current_index = math.max(1, math.min(current_index + delta, #filtered))
    render_list()
  end

  local function map_prompt(lhs, rhs)
    vim.keymap.set({ "i", "n" }, lhs, rhs, {
      buffer = prompt_buf,
      nowait = true,
      silent = true,
    })
  end

  local function map_list(lhs, rhs)
    vim.keymap.set("n", lhs, rhs, {
      buffer = list_buf,
      nowait = true,
      silent = true,
    })
  end

  map_prompt("<CR>", choose_current)
  map_prompt("<Esc>", function()
    close(nil)
  end)
  map_prompt("<C-c>", function()
    close(nil)
  end)
  map_prompt("<Down>", function()
    move_selection(1)
  end)
  map_prompt("<Up>", function()
    move_selection(-1)
  end)
  map_prompt("<C-j>", function()
    move_selection(1)
  end)
  map_prompt("<C-k>", function()
    move_selection(-1)
  end)
  map_prompt("<Tab>", function()
    move_selection(1)
  end)
  map_prompt("<S-Tab>", function()
    move_selection(-1)
  end)

  map_list("<CR>", choose_current)
  map_list("<Esc>", function()
    close(nil)
  end)
  map_list("q", function()
    close(nil)
  end)
  map_list("j", function()
    move_selection(1)
  end)
  map_list("k", function()
    move_selection(-1)
  end)
  map_list("<Down>", function()
    move_selection(1)
  end)
  map_list("<Up>", function()
    move_selection(-1)
  end)
  map_list("/", focus_prompt)
  map_list("i", focus_prompt)

  vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, {
    buffer = prompt_buf,
    callback = refresh,
  })

  vim.api.nvim_create_autocmd("WinClosed", {
    once = true,
    pattern = { tostring(root_win), tostring(prompt_win), tostring(list_win) },
    callback = function()
      close(nil)
    end,
  })

  render_list()
  focus_prompt()
end

return M
