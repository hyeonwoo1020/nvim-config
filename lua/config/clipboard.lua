if not (vim.env.SSH_CONNECTION or vim.env.SSH_TTY or vim.env.SSH_CLIENT) then
  if vim.fn.has("wsl") == 1 and vim.g.clipboard == nil then
    -- WSLg may pass Windows CRLF through to the Linux clipboard unchanged.
    local function read_clipboard(command)
      return function()
        local lines = vim.fn.systemlist(command, "", 1)
        if vim.v.shell_error ~= 0 then
          vim.notify(command[1] .. " failed: " .. table.concat(lines, "\n"), vim.log.levels.WARN)
          return {}
        end

        for i = 1, #lines - 1 do
          lines[i] = lines[i]:gsub("\r$", "")
        end

        return lines
      end
    end

    if vim.env.WAYLAND_DISPLAY and vim.fn.executable("wl-copy") == 1 and vim.fn.executable("wl-paste") == 1 then
      vim.g.clipboard = {
        name = "wl-copy (WSL)",
        copy = {
          ["+"] = { "wl-copy", "--type", "text/plain" },
          ["*"] = { "wl-copy", "--primary", "--type", "text/plain" },
        },
        paste = {
          ["+"] = read_clipboard({ "wl-paste", "--no-newline" }),
          ["*"] = read_clipboard({ "wl-paste", "--no-newline", "--primary" }),
        },
      }
    elseif vim.env.DISPLAY and vim.fn.executable("xclip") == 1 and vim.fn.executable("xsel") == 0 then
      vim.g.clipboard = {
        name = "xclip (WSL)",
        -- xclip -quiet owns the selection until replaced. Do not wait for it to exit.
        cache_enabled = 1,
        copy = {
          ["+"] = { "xclip", "-quiet", "-i", "-selection", "clipboard" },
          ["*"] = { "xclip", "-quiet", "-i", "-selection", "primary" },
        },
        paste = {
          ["+"] = read_clipboard({ "xclip", "-o", "-selection", "clipboard" }),
          ["*"] = read_clipboard({ "xclip", "-o", "-selection", "primary" }),
        },
      }
    end
  end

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
