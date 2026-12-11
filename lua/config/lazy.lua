if vim.fn.has("nvim-0.11.3") == 0 then
  error("This configuration requires Neovim 0.11.3 or newer.")
end

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  if vim.fn.executable("git") == 0 then
    error("Git is required to install lazy.nvim and plugins.")
  end

  local result = vim.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  }, { text = true }):wait()

  if result.code ~= 0 then
    error("Failed to install lazy.nvim:\n" .. (result.stderr or result.stdout or ""))
  end

  -- Use the recorded manager version on a new machine, too.
  local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"
  if vim.fn.filereadable(lockfile) == 1 then
    local lock = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))
    local locked = lock["lazy.nvim"]
    if locked and locked.commit then
      local checkout = vim.system({
        "git", "-C", lazypath, "checkout", "--detach", locked.commit,
      }, { text = true }):wait()
      if checkout.code ~= 0 then
        error("Failed to restore lazy.nvim from lazy-lock.json:\n" .. (checkout.stderr or checkout.stdout or ""))
      end
    end
  end
end

vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = { { import = "plugins" } },
  defaults = { lazy = false },
  install = { colorscheme = { "gruvbox", "habamax" } },
  checker = { enabled = false },
  rocks = { enabled = false },
  ui = {
    -- Keep the plugin manager readable without a Nerd Font.
    icons = {
      cmd = "cmd",
      config = "cfg",
      debug = "dbg",
      event = "event",
      favorite = "*",
      ft = "ft",
      init = "init",
      import = "import",
      keys = "keys",
      lazy = "z",
      loaded = "+",
      not_loaded = "-",
      plugin = "pkg",
      runtime = "rt",
      require = "req",
      source = "src",
      start = ">",
      task = "+",
      list = { "*", "-", "+" },
    },
  },
})
