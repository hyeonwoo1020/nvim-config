-- Mason installs these servers on each machine; binaries stay outside this repo.
return {
  { name = "clangd" },
  -- Keep C# support compatible with the .NET 10 SDK.
  { name = "csharp_ls", version = "0.24.0" },
  { name = "pyright" },
  { name = "ts_ls" },
  { name = "html" },
  { name = "cssls" },
  { name = "jsonls" },
  { name = "lemminx" },
  {
    name = "lua_ls",
    config = {
      settings = {
        Lua = {
          runtime = { version = "LuaJIT" },
          diagnostics = { globals = { "vim" } },
          workspace = { library = { vim.env.VIMRUNTIME }, checkThirdParty = false },
          telemetry = { enable = false },
        },
      },
    },
  },
}
