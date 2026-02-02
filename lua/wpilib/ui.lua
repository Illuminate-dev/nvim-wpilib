-- UI utilities for nvim-wpilib
-- Handles floating windows, split windows, quickfix, and notifications

local M = {}

local config = require("wpilib.config")

-- Track active output buffer and window
M.state = {
  buf = nil,
  win = nil,
  job_id = nil,
}

--- Create a floating window for output display
---@param title string|nil Window title
---@return number buf Buffer handle
---@return number win Window handle
function M.create_float(title)
  local cfg = config.get()
  local float_cfg = cfg.float

  -- Calculate dimensions
  local width = math.floor(vim.o.columns * float_cfg.width)
  local height = math.floor(vim.o.lines * float_cfg.height)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  -- Create buffer
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "wpilib-output"

  -- Create window
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = float_cfg.border,
    title = title or float_cfg.title,
    title_pos = "center",
  })

  -- Set window options
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = true
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"

  -- Setup keymaps
  M.setup_output_keymaps(buf)

  M.state.buf = buf
  M.state.win = win

  return buf, win
end

--- Create a split window for output display
---@param title string|nil Window title (shown in buffer name)
---@return number buf Buffer handle
---@return number win Window handle
function M.create_split(title)
  local cfg = config.get()
  local split_cfg = cfg.split

  -- Create the split
  vim.cmd(string.format("%s %dnew", split_cfg.position, split_cfg.size))

  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()

  -- Configure buffer
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "wpilib-output"

  if title then
    vim.api.nvim_buf_set_name(buf, title)
  end

  -- Set window options
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = true
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"

  -- Setup keymaps
  M.setup_output_keymaps(buf)

  M.state.buf = buf
  M.state.win = win

  return buf, win
end

--- Setup keymaps for output buffer
---@param buf number Buffer handle
function M.setup_output_keymaps(buf)
  local cfg = config.get()
  local keymaps = cfg.output_keymaps

  -- Close window
  vim.keymap.set("n", keymaps.close, function()
    M.close_output()
  end, { buffer = buf, noremap = true, silent = true, desc = "Close WPILib output" })

  -- Also close on Escape
  vim.keymap.set("n", "<Esc>", function()
    M.close_output()
  end, { buffer = buf, noremap = true, silent = true, desc = "Close WPILib output" })

  -- Scroll down
  vim.keymap.set("n", keymaps.scroll_down, function()
    if M.state.win and vim.api.nvim_win_is_valid(M.state.win) then
      local line_count = vim.api.nvim_buf_line_count(M.state.buf)
      local current = vim.api.nvim_win_get_cursor(M.state.win)[1]
      local height = vim.api.nvim_win_get_height(M.state.win)
      local new_pos = math.min(current + math.floor(height / 2), line_count)
      vim.api.nvim_win_set_cursor(M.state.win, { new_pos, 0 })
    end
  end, { buffer = buf, noremap = true, silent = true, desc = "Scroll down" })

  -- Scroll up
  vim.keymap.set("n", keymaps.scroll_up, function()
    if M.state.win and vim.api.nvim_win_is_valid(M.state.win) then
      local current = vim.api.nvim_win_get_cursor(M.state.win)[1]
      local height = vim.api.nvim_win_get_height(M.state.win)
      local new_pos = math.max(current - math.floor(height / 2), 1)
      vim.api.nvim_win_set_cursor(M.state.win, { new_pos, 0 })
    end
  end, { buffer = buf, noremap = true, silent = true, desc = "Scroll up" })
end

--- Close the output window and stop any running job
function M.close_output()
  -- Stop running job if any
  if M.state.job_id then
    pcall(vim.fn.jobstop, M.state.job_id)
    M.state.job_id = nil
  end

  -- Close window if valid
  if M.state.win and vim.api.nvim_win_is_valid(M.state.win) then
    vim.api.nvim_win_close(M.state.win, true)
  end

  M.state.win = nil
  M.state.buf = nil
end

--- Create output display based on configured mode
---@param title string|nil Window/buffer title
---@return number|nil buf Buffer handle (nil for quickfix mode)
---@return number|nil win Window handle (nil for quickfix mode)
function M.create_output(title)
  local cfg = config.get()

  -- Close existing output first
  M.close_output()

  if cfg.output_mode == "float" then
    return M.create_float(title)
  elseif cfg.output_mode == "split" then
    return M.create_split(title)
  elseif cfg.output_mode == "quickfix" then
    -- Quickfix is handled differently - just clear and open it
    vim.fn.setqflist({}, "r")
    vim.cmd("copen")
    return nil, nil
  else
    -- Default to float
    return M.create_float(title)
  end
end

--- Append lines to output buffer
---@param lines string[] Lines to append
function M.append_output(lines)
  local cfg = config.get()

  if cfg.output_mode == "quickfix" then
    -- Parse and add to quickfix
    local qf_items = {}
    for _, line in ipairs(lines) do
      -- Try to parse Gradle/Java error format
      local filename, lnum, col, text = line:match("^(.+):(%d+):(%d+): (.+)$")
      if filename then
        table.insert(qf_items, {
          filename = filename,
          lnum = tonumber(lnum),
          col = tonumber(col),
          text = text,
        })
      else
        -- Try simpler format: file:line: message
        filename, lnum, text = line:match("^(.+):(%d+): (.+)$")
        if filename then
          table.insert(qf_items, {
            filename = filename,
            lnum = tonumber(lnum),
            text = text,
          })
        else
          -- Just add as text
          table.insert(qf_items, { text = line })
        end
      end
    end
    vim.fn.setqflist(qf_items, "a")
  else
    -- Append to buffer
    if M.state.buf and vim.api.nvim_buf_is_valid(M.state.buf) then
      local line_count = vim.api.nvim_buf_line_count(M.state.buf)
      vim.api.nvim_buf_set_lines(M.state.buf, line_count, line_count, false, lines)

      -- Auto-scroll to bottom if window is valid
      if M.state.win and vim.api.nvim_win_is_valid(M.state.win) then
        local new_count = vim.api.nvim_buf_line_count(M.state.buf)
        pcall(vim.api.nvim_win_set_cursor, M.state.win, { new_count, 0 })
      end
    end
  end
end

--- Show a notification
---@param msg string Message to display
---@param level number|nil vim.log.levels.* (default: INFO)
---@param opts table|nil Additional options
function M.notify(msg, level, opts)
  level = level or vim.log.levels.INFO
  opts = vim.tbl_extend("force", { title = "WPILib" }, opts or {})
  vim.notify(msg, level, opts)
end

--- Show a loading indicator (simple notification)
---@param msg string Loading message
function M.notify_loading(msg)
  M.notify(msg .. "...", vim.log.levels.INFO)
end

--- Show success notification
---@param msg string Success message
function M.notify_success(msg)
  M.notify(msg, vim.log.levels.INFO)
end

--- Show error notification
---@param msg string Error message
function M.notify_error(msg)
  M.notify(msg, vim.log.levels.ERROR)
end

--- Show warning notification
---@param msg string Warning message
function M.notify_warn(msg)
  M.notify(msg, vim.log.levels.WARN)
end

--- Set the current job ID (for tracking and cancellation)
---@param job_id number|nil Job ID
function M.set_job_id(job_id)
  M.state.job_id = job_id
end

--- Get the current output buffer
---@return number|nil Buffer handle
function M.get_buf()
  return M.state.buf
end

--- Check if output window is currently open
---@return boolean
function M.is_output_open()
  return M.state.win ~= nil and vim.api.nvim_win_is_valid(M.state.win)
end

return M
