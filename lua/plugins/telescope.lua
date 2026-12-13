local function ensure_ripgrep()
  if vim.fn.executable("rg") == 1 then
    return true
  end

  -- Existing Windows terminals may still have the PATH from before installation.
  if vim.fn.has("win32") == 1 and vim.env.LOCALAPPDATA then
    local winget = vim.env.LOCALAPPDATA .. "/Microsoft/WinGet"
    local candidates = { winget .. "/Links/rg.exe" }
    vim.list_extend(candidates, vim.fn.glob(winget .. "/Packages/BurntSushi.ripgrep.*/**/rg.exe", true, true))

    for _, executable in ipairs(candidates) do
      if vim.fn.executable(executable) == 1 then
        -- Only update this Neovim process; keep the system PATH unchanged.
        vim.env.PATH = vim.fs.dirname(executable) .. ";" .. (vim.env.PATH or "")
        return true
      end
    end
  end

  return false
end

local function search_project()
  if not ensure_ripgrep() then
    vim.notify(
      "ripgrep (rg) is required. Windows: winget install BurntSushi.ripgrep.MSVC; Ubuntu: sudo apt install ripgrep",
      vim.log.levels.ERROR
    )
    return
  end

  local cwd = vim.fn.getcwd()
  local root = vim.fs.root(0, { ".git" }) or vim.fs.root(cwd, { ".git" }) or cwd
  require("telescope.builtin").live_grep({
    cwd = root,
    prompt_title = "Search project",
    additional_args = { "--no-ignore-vcs" },
  })
end

return {
  "nvim-telescope/telescope.nvim",
  version = "0.2.*",
  lazy = true,
  cmd = "Telescope",
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = {
    {
      "<C-h>",
      search_project,
      mode = "n",
      desc = "Search project contents",
      silent = true,
    },
  },
  opts = function()
    ensure_ripgrep()
    return {
      defaults = {
        prompt_prefix = "> ",
        selection_caret = "> ",
        multi_icon = "+",
        color_devicons = false,
        vimgrep_arguments = {
          "rg",
          "--color=never",
          "--no-heading",
          "--with-filename",
          "--line-number",
          "--column",
          "--smart-case",
          "--hidden",
          "--glob", "!.git",
        },
        mappings = {
          i = { ["<Esc>"] = "close" },
        },
      },
      pickers = {
        live_grep = { disable_devicons = true },
        grep_string = { disable_devicons = true },
        find_files = {
          disable_devicons = true,
          find_command = { "rg", "--files", "--hidden", "--no-ignore-vcs", "--glob", "!.git" },
        },
      },
    }
  end,
}
