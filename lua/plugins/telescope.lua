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

local function search_project(picker)
  local cwd, root, word
  if not ensure_ripgrep() then
    vim.notify(
      "ripgrep (rg) is required. Windows: winget install BurntSushi.ripgrep.MSVC; Ubuntu: sudo apt install ripgrep",
      vim.log.levels.ERROR
    )
    return
  end

  cwd = vim.fn.getcwd()
  root = vim.fs.root(0, { ".git" }) or vim.fs.root(cwd, { ".git" }) or cwd
  if picker == "find_files" then
    require("telescope.builtin").find_files({ cwd = root })
  elseif picker == "grep_string" then
    -- Anchor the match at the cursor so whitespace cannot select the next word.
    word = vim.fn.matchstr(vim.fn.getline("."), [[\k*\%]] .. vim.fn.col(".") .. [[c\k\k*]])
    if word == "" then
      vim.notify("No word under cursor", vim.log.levels.INFO)
      return
    end

    require("telescope.builtin").grep_string({
      cwd = root,
      search = word,
      word_match = "-w",
      additional_args = { "--no-ignore-vcs" },
    })
  else
    require("telescope.builtin").live_grep({
      cwd = root,
      prompt_title = "Search project",
      additional_args = { "--no-ignore-vcs" },
    })
  end
end

return {
  "nvim-telescope/telescope.nvim",
  version = "0.2.*",
  lazy = true,
  cmd = "Telescope",
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = {
    { "<F1>", function() require("config.shortcuts").show() end, mode = { "n", "i" }, desc = "Show shortcuts" },
    { "<F3>", "<Cmd>Telescope lsp_document_symbols<CR>", desc = "Search document symbols" },
    { "<F7>", "<Cmd>Telescope diagnostics severity_limit=WARN<CR>", desc = "List errors and warnings" },
    { "<C-p>", function() search_project("find_files") end, desc = "Search project files" },
    { "<C-b>", "<Cmd>Telescope buffers<CR>", desc = "Switch buffers" },
    { "<C-g>", function() search_project("grep_string") end, desc = "Search project for current word" },
    {
      "<C-h>",
      function() search_project("live_grep") end,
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
