local M = {}

function M.setup()
  vim.diagnostic.config({
    severity_sort = true,
    update_in_insert = false,
    virtual_text = false,
    virtual_lines = false,
    float = { border = "single", source = true, anchor_bias = "below", max_width = 80 },
    signs = {
      text = {
        [vim.diagnostic.severity.ERROR] = "E",
        [vim.diagnostic.severity.WARN] = "W",
        [vim.diagnostic.severity.INFO] = "I",
        [vim.diagnostic.severity.HINT] = "H",
      },
    },
  })

  vim.api.nvim_create_autocmd("CursorHold", {
    group = vim.api.nvim_create_augroup("DiagnosticFloat", { clear = true }),
    callback = function()
      if vim.bo.buftype ~= "" or vim.fn.mode() ~= "n" then
        return
      end
      -- Leave hover documentation and other existing popups undisturbed.
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_get_config(win).relative ~= "" then
          return
        end
      end
      vim.diagnostic.open_float({
        scope = "line",
        focus = false,
        focusable = false,
        close_events = { "CursorMoved", "CursorMovedI", "InsertEnter", "BufHidden", "WinLeave" },
      })
    end,
  })

  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("LanguageSupport", { clear = true }),
    callback = function(event)
      local client = vim.lsp.get_client_by_id(event.data.client_id)
      if not client then
        return
      end

      local function map(key, action, description, method)
        if not method or client:supports_method(method, event.buf) then
          vim.keymap.set("n", key, action, { buffer = event.buf, silent = true, desc = description })
        end
      end

      map("gd", vim.lsp.buf.definition, "Go to definition", "textDocument/definition")
      map("gD", vim.lsp.buf.declaration, "Go to declaration", "textDocument/declaration")
      map("grr", vim.lsp.buf.references, "Find references", "textDocument/references")
      map("gri", vim.lsp.buf.implementation, "Go to implementation", "textDocument/implementation")
      map("grn", vim.lsp.buf.rename, "Rename symbol", "textDocument/rename")
      map("gra", vim.lsp.buf.code_action, "Code actions", "textDocument/codeAction")
      map("K", vim.lsp.buf.hover, "Show documentation", "textDocument/hover")
      map("gl", vim.diagnostic.open_float, "Show line diagnostics")
    end,
  })

  vim.lsp.config("*", {
    capabilities = require("blink.cmp").get_lsp_capabilities(),
  })

  local ensure_installed, enabled = {}, {}
  for _, server in ipairs(require("config.lsp_servers")) do
    if server.enabled ~= false then
      vim.lsp.config(server.name, server.config or {})
      table.insert(enabled, server.name)
      table.insert(ensure_installed, server.name .. (server.version and ("@" .. server.version) or ""))
    else
      -- Also disable a server left installed or enabled from an earlier setup.
      vim.lsp.enable(server.name, false)
    end
  end

  require("mason-lspconfig").setup({
    ensure_installed = ensure_installed,
    automatic_enable = enabled,
  })
end

return M
