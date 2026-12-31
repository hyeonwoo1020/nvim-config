-- Show absolute line numbers in editing windows.
vim.opt.number = true
vim.opt.relativenumber = false

-- Keep Git changes and diagnostics visible together without shifting the code.
vim.opt.signcolumn = "yes:2"
vim.opt.updatetime = 500 -- CursorHold delay for diagnostic popups.

-- Ignore case unless the search pattern contains uppercase letters.
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Default indentation: four spaces. Project .editorconfig rules take priority.
vim.opt.expandtab = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = -1 -- Follow shiftwidth when pressing Tab or Backspace.
vim.opt.autoindent = true
