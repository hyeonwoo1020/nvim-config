if not (vim.env.SSH_CONNECTION or vim.env.SSH_TTY or vim.env.SSH_CLIENT) then
  vim.opt.clipboard:append("unnamedplus")
  return
end

-- Send unnamed yanks over SSH. Keep p local to Neovim to avoid OSC 52 read timeouts.
local copy = require("vim.ui.clipboard.osc52").copy("+")
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("SshClipboard", { clear = true }),
  callback = function()
    local event = vim.v.event
    if event.operator ~= "y" or event.regname ~= "" then
      return
    end

    local lines = event.regcontents
    if event.regtype == "V" then
      lines[#lines + 1] = "" -- Preserve the final newline of a linewise selection.
    end
    copy(lines)
  end,
})
