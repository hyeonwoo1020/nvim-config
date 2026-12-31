vim.keymap.set("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlighting", silent = true })

vim.keymap.set("n", "<Space>", "<C-w>w", {
  desc = "Go to next window",
  silent = true,
})

local function move_lines(delta)
  if vim.bo.buftype ~= "" or not vim.bo.modifiable then
    return
  end

  local cursor = vim.api.nvim_win_get_cursor(0)
  local anchor = vim.fn.line("v") -- In Normal mode this is the cursor line.
  local first, last = math.min(anchor, cursor[1]), math.max(anchor, cursor[1])
  if first + delta < 1 or last + delta > vim.api.nvim_buf_line_count(0) then
    return
  end

  -- Leave Visual mode so :move updates the selection marks used by gv.
  local visual = vim.fn.mode() ~= "n"
  if visual then
    vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
  end
  -- :move places the range after the specified line.
  local address = delta > 0 and last + 1 or first - 2
  vim.cmd.move({ range = { first, last }, args = { tostring(address) }, mods = { silent = true } })
  if visual then
    vim.cmd.normal({ "gv", bang = true })
  else
    vim.api.nvim_win_set_cursor(0, { cursor[1] + delta, cursor[2] })
  end
end

vim.keymap.set({ "n", "x" }, "<C-j>", function() move_lines(1) end, { desc = "Move lines down" })
vim.keymap.set({ "n", "x" }, "<C-k>", function() move_lines(-1) end, { desc = "Move lines up" })

local terminal_toggle = "<Cmd>lua require('config.terminal').toggle()<CR>"
local terminal_options = { desc = "Toggle floating terminal", silent = true }
vim.keymap.set("n", "<F4>", terminal_toggle, terminal_options)
vim.keymap.set("i", "<F4>", "<Esc>" .. terminal_toggle, terminal_options)
vim.keymap.set("t", "<F4>", "<C-\\><C-n>" .. terminal_toggle, terminal_options)

local codex = require("config.codex")
vim.keymap.set("n", "<F5>", codex.toggle, { desc = "Toggle Codex" })
vim.keymap.set("i", "<F5>", "<Esc><Cmd>lua require('config.codex').toggle()<CR>", { desc = "Toggle Codex" })
vim.keymap.set("t", "<F5>", "<C-\\><C-n><Cmd>lua require('config.codex').toggle()<CR>", { desc = "Toggle Codex" })
vim.keymap.set("n", "<F6>", function() codex.send(false) end, { desc = "Send file path to Codex" })
vim.keymap.set("x", "<F6>", function() codex.send(true) end, { desc = "Send selection to Codex" })
