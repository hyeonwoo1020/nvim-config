local M = {}

function M.pick_window()
  local target, target_row, target_col
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local config = vim.api.nvim_win_get_config(win)
    local buf = vim.api.nvim_win_get_buf(win)
    if config.relative == "" and not config.external
      and vim.bo[buf].buftype == "" and vim.bo[buf].filetype ~= "NvimTree"
      and not vim.wo[win].previewwindow and not vim.wo[win].winfixbuf then
      local position = vim.api.nvim_win_get_position(win)
      local row, col = position[1], position[2]
      -- Prefer the upper window when the rightmost column is split horizontally.
      if not target or col > target_col or (col == target_col and row < target_row) then
        target, target_row, target_col = win, row, col
      end
    end
  end
  if not target then
    vim.cmd("botright vnew")
    target = vim.api.nvim_get_current_win()
  end
  return target
end

return M
