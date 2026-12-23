-- Load built-in filetype/indent scripts before applying our defaults.
vim.cmd("filetype plugin indent on")

local indent_widths = {
  c = 4,
  cpp = 4,
  cmake = 4,
  cs = 4,
  python = 4,
  idl = 4, -- OMG / CORBA IDL.
  php = 4,
  ps1 = 4,

  javascript = 2,
  javascriptreact = 2,
  typescript = 2,
  typescriptreact = 2,
  html = 2,
  css = 2,
  scss = 2,
  sass = 2,
  less = 2,
  vue = 2,
  svelte = 2,
  astro = 2,
  xml = 2,
  json = 2,
  jsonc = 2,
  json5 = 2,
  yaml = 2,
  lua = 2,
  sh = 2,

  make = 8, -- Makefile recipes require literal tabs.
  csv = 4, -- Display width only; data files are not automatically indented.
  tsv = 4,
}

-- Use literal tabs for C/C++/OMG IDL (four columns) and Makefile recipes.
local use_tabs = { c = true, cpp = true, idl = true, make = true }

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("LanguageIndent", { clear = true }),
  pattern = vim.tbl_keys(indent_widths),
  callback = function(event)
    local filetype = vim.bo[event.buf].filetype
    local options = vim.bo[event.buf]
    options.tabstop = indent_widths[filetype]
    options.shiftwidth = indent_widths[filetype]
    options.softtabstop = -1
    options.expandtab = not use_tabs[filetype]

    local undo = "setlocal tabstop< shiftwidth< softtabstop< expandtab<"

    if filetype == "idl" then
      -- CORBA IDL uses C-like braces; reuse the built-in C indent engine.
      options.cindent = true
      undo = undo .. " cindent<"
    elseif filetype == "csv" or filetype == "tsv" then
      -- Preserve literal tabs and keep new rows free of automatic whitespace.
      options.expandtab = false
      options.softtabstop = 0
      options.autoindent = false
      options.smartindent = false
      options.cindent = false
      options.indentexpr = ""
      undo = undo .. " autoindent< smartindent< cindent< indentexpr<"
    end

    local previous_undo = vim.b[event.buf].undo_ftplugin
    vim.b[event.buf].undo_ftplugin = previous_undo and (previous_undo .. " | " .. undo) or undo
  end,
})
