local tree = require("config.nvim_tree")

return {
  "nvim-tree/nvim-tree.lua",
  lazy = false,
  init = function()
    -- Replace the built-in directory browser with nvim-tree.
    vim.g.loaded_netrw = 1
    vim.g.loaded_netrwPlugin = 1
  end,
  keys = {
    {
      "<F2>",
      "<Cmd>NvimTreeToggle<CR>",
      mode = "n",
      desc = "Toggle file explorer",
      silent = true,
    },
  },
  opts = {
    on_attach = tree.on_attach,
    filters = {
      git_ignored = false,
    },
    actions = {
      open_file = {
        window_picker = {
          picker = tree.pick_window,
        },
      },
    },
    renderer = {
      add_trailing = true,
      icons = {
        -- Use plain folder markers and bracketed Git states.
        web_devicons = {
          file = { enable = false },
          folder = { enable = false },
        },
        symlink_arrow = " -> ",
        git_placement = "before",
        show = {
          file = false,
          folder = false,
          folder_arrow = true,
          git = true,
          modified = false,
          hidden = false,
          diagnostics = false,
          bookmarks = false,
        },
        glyphs = {
          folder = {
            arrow_closed = "+",
            arrow_open = "-",
          },
          git = {
            unstaged = "[M]",
            staged = "[S]",
            unmerged = "[U]",
            renamed = "[R]",
            untracked = "[?]",
            deleted = "[D]",
            ignored = "[I]",
          },
        },
      },
    },
  },
}
