return {
  "mason-org/mason.nvim",
  version = "2.*",
  lazy = false,
  opts = {
    ui = {
      border = "single",
      icons = {
        package_installed = "+",
        package_pending = ">",
        package_uninstalled = "-",
      },
    },
  },
}
