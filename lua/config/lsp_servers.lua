-- Mason installs these servers on each machine; binaries stay outside this repo.
local function has_dotnet_sdk()
  if vim.fn.executable("dotnet") == 0 then
    return false
  end
  local ok, result = pcall(function()
    return vim.system({ "dotnet", "--list-sdks" }, { text = true, timeout = 3000 }):wait()
  end)
  if not ok or result.code ~= 0 then
    return false
  end
  for line in (result.stdout or ""):gmatch("[^\r\n]+") do
    if line:match("^10%.0%.%d+%s+%[") then
      return true
    end
  end
  return false
end

return {
  { name = "clangd" },
  -- Keep C# support compatible with the .NET 10 SDK.
  { name = "csharp_ls", version = "0.24.0", enabled = has_dotnet_sdk() },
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
