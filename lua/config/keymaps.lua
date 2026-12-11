vim.keymap.set("n", "<Space>", "<C-w>w", {
  desc = "Go to next window",
  silent = true,
})

local terminal_toggle = "<Cmd>lua require('config.terminal').toggle()<CR>"
local terminal_options = { desc = "Toggle bottom terminal", silent = true }
vim.keymap.set("n", "<F4>", terminal_toggle, terminal_options)
vim.keymap.set("i", "<F4>", "<Esc>" .. terminal_toggle, terminal_options)
vim.keymap.set("t", "<F4>", "<C-\\><C-n>" .. terminal_toggle, terminal_options)
