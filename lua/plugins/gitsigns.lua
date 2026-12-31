local signs = {
  add = { text = "+" },
  change = { text = "~" },
  delete = { text = "_" },
  topdelete = { text = "^" },
  changedelete = { text = "~_" },
}

local function on_attach(bufnr)
  local gitsigns = require("gitsigns")

  local function map(key, action, description)
    vim.keymap.set("n", key, action, { buffer = bufnr, silent = true, desc = description })
  end

  local function map_navigation(key, direction, description)
    map(key, function()
      if vim.wo.diff then
        vim.cmd.normal({ vim.v.count1 .. key, bang = true })
      else
        gitsigns.nav_hunk(direction, { target = "all" })
      end
    end, description)
  end

  map_navigation("[c", "prev", "Go to previous Git change")
  map_navigation("]c", "next", "Go to next Git change")
  map("gh", gitsigns.preview_hunk, "Preview Git change")
  map("gb", gitsigns.blame_line, "Show commit for current line")
end

return {
  "lewis6991/gitsigns.nvim",
  -- Includes the staged preview fix and still supports Neovim 0.11.
  commit = "01c2e4effe12f8a8ee3c3398de31ae23a05b4033",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    signs = signs,
    signs_staged = signs,
    on_attach = on_attach,
  },
}
