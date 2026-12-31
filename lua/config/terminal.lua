local M = {}

local highlights = vim.api.nvim_create_namespace("TerminalFloat")
local terminal_buf
local previous_win

-- Leave the foreground and background at the host terminal's defaults.
for _, group in ipairs({ "Normal", "NormalFloat", "FloatBorder", "FloatTitle" }) do
  vim.api.nvim_set_hl(highlights, group, { fg_indexed = true, bg_indexed = true })
end

vim.api.nvim_create_autocmd("TermOpen", {
  callback = function(event)
    if vim.api.nvim_get_hl_ns({ winid = 0 }) ~= highlights then
      return
    end

    -- Mask Gruvbox's RGB overrides so the TUI forwards the original ANSI indices.
    for index = 0, 15 do
      vim.b[event.buf]["terminal_color_" .. index] = "NONE"
    end
  end,
})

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

local function float_config()
  local width = math.max(1, math.min(math.floor(vim.o.columns * 0.85), vim.o.columns - 2))
  local height = math.max(1, math.min(math.floor(vim.o.lines * 0.85), vim.o.lines - 2))

  return {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width - 2) / 2),
    row = math.floor((vim.o.lines - height - 2) / 2),
    style = "minimal",
    border = "rounded",
    title = " Terminal ",
    title_pos = "center",
  }
end

function M.apply_colors(win)
  vim.api.nvim_win_set_hl_ns(win, highlights)
  vim.wo[win].winblend = 0
end

local function open_float(buf)
  local win = vim.api.nvim_open_win(buf, true, float_config())
  M.apply_colors(win)
end

vim.api.nvim_create_autocmd("VimResized", {
  callback = function()
    if not valid_buffer() then
      return
    end

    for _, win in ipairs(vim.fn.win_findbuf(terminal_buf)) do
      if vim.api.nvim_win_get_config(win).relative == "editor" then
        vim.api.nvim_win_set_config(win, float_config())
      end
    end
  end,
})

function M.hide()
  local win = valid_buffer() and vim.fn.bufwinid(terminal_buf) or -1
  local focused = vim.api.nvim_get_current_win() == win

  if win == -1 then
    return false
  end

  vim.api.nvim_win_hide(win)
  if focused and previous_win and vim.api.nvim_win_is_valid(previous_win)
    and vim.api.nvim_win_get_tabpage(previous_win) == vim.api.nvim_get_current_tabpage() then
    vim.api.nvim_set_current_win(previous_win)
  end

  return true
end

function M.toggle()
  if M.hide() then
    return
  end

  require("config.codex").hide()
  previous_win = vim.api.nvim_get_current_win()

  if running() then
    open_float(terminal_buf)
  else
    if valid_buffer() and #vim.fn.win_findbuf(terminal_buf) == 0 then
      vim.api.nvim_buf_delete(terminal_buf, { force = true })
    end

    open_float(vim.api.nvim_create_buf(false, true))
    -- Use Neovim's configured shell and inherit the current working directory.
    vim.cmd("terminal")
    terminal_buf = vim.api.nvim_get_current_buf()
    vim.bo[terminal_buf].bufhidden = "hide"
  end

  vim.cmd("startinsert")
end

return M
