return {
  "ellisonleao/gruvbox.nvim",
  lazy = false,
  priority = 1000,
  opts = {
    italic = {
      comments = false,
      strings = false,
    },
  },
  config = function(_, opts)
    vim.opt.termguicolors = true
    vim.opt.background = "dark"

    require("gruvbox").setup(opts)
    vim.cmd.colorscheme("gruvbox")
  end,
}
