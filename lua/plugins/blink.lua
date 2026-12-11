return {
  "saghen/blink.cmp",
  version = "1.*",
  event = "InsertEnter",
  opts = {
    keymap = {
      preset = "default",
      ["<C-j>"] = { "select_next", "fallback" },
      ["<C-k>"] = { "select_prev", "fallback" },
      ["<C-y>"] = { "select_and_accept", "fallback" },
    },
    fuzzy = { implementation = "lua" },
    sources = { default = { "lsp", "path", "snippets", "buffer" } },
    completion = {
      list = { selection = { preselect = true, auto_insert = false } },
      menu = {
        border = "single",
        draw = {
          -- Show text such as Function and Variable instead of Nerd Font icons.
          columns = { { "label", "label_description", gap = 1 }, { "kind" } },
        },
      },
      documentation = { auto_show = true, window = { border = "single" } },
    },
    cmdline = { enabled = false },
  },
}
