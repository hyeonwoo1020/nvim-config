local M = {}

local terminal_buf
local previous_buf
local previous_win

local function valid_buffer()
  return terminal_buf and vim.api.nvim_buf_is_valid(terminal_buf)
end

local function running()
  if not valid_buffer() then
    return false
  end
  local job = vim.b[terminal_buf].terminal_job_id
  return job and vim.fn.jobwait({ job }, 0)[1] == -1
end

local function hide(win)
  if #vim.api.nvim_tabpage_list_wins(0) == 1 then
    -- Keep the shell alive even if the user closed every other window.
    local buffer = previous_buf
    if not buffer or not vim.api.nvim_buf_is_valid(buffer) then
      buffer = vim.api.nvim_create_buf(true, false)
    end
    vim.api.nvim_win_set_buf(win, buffer)
    return
  end

  local focused = vim.api.nvim_get_current_win() == win
  vim.api.nvim_win_hide(win)
  if focused and previous_win and vim.api.nvim_win_is_valid(previous_win)
    and vim.api.nvim_win_get_tabpage(previous_win) == vim.api.nvim_get_current_tabpage() then
    vim.api.nvim_set_current_win(previous_win)
  end
end

function M.toggle()
  if valid_buffer() then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.api.nvim_win_get_buf(win) == terminal_buf then
        hide(win)
        return
      end
    end
  end

  previous_buf = vim.api.nvim_get_current_buf()
  previous_win = vim.api.nvim_get_current_win()
  vim.cmd("botright 12split")

  if running() then
    vim.api.nvim_win_set_buf(0, terminal_buf)
  else
    if valid_buffer() and #vim.fn.win_findbuf(terminal_buf) == 0 then
      vim.api.nvim_buf_delete(terminal_buf, { force = true })
    end
    -- Use Neovim's configured shell and inherit the current working directory.
    vim.cmd("terminal")
    terminal_buf = vim.api.nvim_get_current_buf()
    vim.bo[terminal_buf].bufhidden = "hide"
  end

  vim.wo.number = false
  vim.wo.relativenumber = false
  vim.wo.signcolumn = "no"
  vim.cmd("startinsert")
end

return M
