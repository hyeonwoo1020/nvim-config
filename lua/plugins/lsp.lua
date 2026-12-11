return {
  "neovim/nvim-lspconfig",
  version = "2.*",
  event = { "BufReadPre", "BufNewFile" },
  dependencies = {
    "mason-org/mason.nvim",
    { "mason-org/mason-lspconfig.nvim", version = "2.*" },
    "saghen/blink.cmp",
  },
  config = function()
    require("config.lsp").setup()
  end,
}
