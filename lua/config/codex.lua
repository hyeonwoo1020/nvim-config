local M = {}
local api = vim.api
local root = vim.fn.getcwd()
local buf, job, previous_win
local ready, pending

local function running()
  return job ~= nil and api.nvim_buf_is_valid(buf) and vim.fn.jobwait({ job }, 0)[1] == -1
end

local function paste()
  if ready and pending then
    api.nvim_chan_send(job, "\27[200~" .. pending .. "\27[201~")
    pending = nil
  end
end

local function query_terminal_colors()
  local colors = {}
  local listener

  -- Neovim 0.14 supports setting the embedded terminal's OSC 10/11 defaults.
  if vim.fn.has("nvim-0.14") == 0 then
    return
  end

  if vim.fn.has("ttyout") == 0 then
    return
  end

  listener = api.nvim_create_autocmd("TermResponse", {
    callback = function(event)
      local slot, rgb = event.data.sequence:match("^\27%](1[01]);rgba?:(%x+/%x+/%x+)")
      if slot then
        colors[slot] = "rgb:" .. rgb
      end
    end,
  })
  api.nvim_ui_send("\27]10;?\7\27]11;?\7")
  vim.wait(100, function()
    return colors["10"] ~= nil and colors["11"] ~= nil
  end, 5)
  api.nvim_del_autocmd(listener)

  return colors["10"], colors["11"]
end

local function launch(resume)
  local args = { "codex" }
  local output = ""
  local fg, bg
  local ok, id

  -- Codex queries the terminal defaults to tint the input area.
  if vim.fn.executable("sh") == 1 then
    fg, bg = query_terminal_colors()
  end

  if fg or bg then
    args = { "sh", "-c", [[
      [ -z "$1" ] || printf '\033]10;%s\007' "$1"
      [ -z "$2" ] || printf '\033]11;%s\007' "$2"
      shift 2
      exec codex "$@"
    ]], "sh", fg or "", bg or "" }
  end

  if resume then
    table.insert(args, "resume")
  end

  buf = api.nvim_get_current_buf()
  vim.bo.bufhidden = "hide"
  ready, pending = false, nil
  ok, id = pcall(vim.fn.jobstart, args, {
    cwd = root,
    term = true,
    on_stdout = function(channel, data)
      if channel ~= job or ready then
        return
      end

      -- Wait for the CLI composer before pasting into a newly started TUI.
      output = output .. table.concat(data, "\n")
      if output:find("›", 1, true) then
        ready = true
        vim.schedule(function()
          if channel == job and running() then
            paste()
          end
        end)
      end

      output = output:sub(-2)
    end,
  })
  if not ok or id <= 0 then
    vim.cmd.close()
    vim.notify("Codex 실행 실패: " .. tostring(id), vim.log.levels.ERROR)
    return false
  end

  job = id
  vim.keymap.set("t", "<S-CR>", "<C-j>", { buffer = buf, desc = "Insert newline in Codex" })

  return true
end

local function float_config()
  local width = math.max(1, math.min(math.floor(vim.o.columns * 0.85), vim.o.columns - 2))
  local height = math.max(1, math.min(math.floor(vim.o.lines * 0.85), vim.o.lines - 2))

  return {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width - 2) / 2),
    row = math.floor((vim.o.lines - height - 2) / 2),
    style = "minimal",
    border = "rounded",
    title = " Codex ",
    title_pos = "center",
  }
end

api.nvim_create_autocmd("VimResized", {
  callback = function()
    if not buf or not api.nvim_buf_is_valid(buf) then
      return
    end

    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      if api.nvim_win_get_config(win).relative == "editor" then
        api.nvim_win_set_config(win, float_config())
      end
    end
  end,
})

function M.hide()
  local win = buf and api.nvim_buf_is_valid(buf) and vim.fn.bufwinid(buf) or -1
  local focused = win == api.nvim_get_current_win()

  if win == -1 then
    return false
  end

  api.nvim_win_hide(win)
  if focused and previous_win and api.nvim_win_is_valid(previous_win)
    and api.nvim_win_get_tabpage(previous_win) == api.nvim_get_current_tabpage() then
    api.nvim_set_current_win(previous_win)
  end

  return true
end

local function show(resume)
  local terminal = require("config.terminal")
  local win = buf and api.nvim_buf_is_valid(buf) and vim.fn.bufwinid(buf) or -1
  local active = running()

  if not active and vim.fn.executable("codex") == 0 then
    vim.notify("PATH에서 codex를 찾을 수 없습니다.", vim.log.levels.WARN)
    return false
  end

  terminal.hide()
  if win ~= api.nvim_get_current_win() then
    previous_win = api.nvim_get_current_win()
  end

  if win ~= -1 then
    api.nvim_set_current_win(win)
  else
    api.nvim_open_win(active and buf or api.nvim_create_buf(false, true), true, float_config())
  end

  terminal.apply_colors(0)

  if not active then
    if win ~= -1 then
      api.nvim_win_set_buf(win, api.nvim_create_buf(false, true))
    end

    if buf and api.nvim_buf_is_valid(buf) then
      api.nvim_buf_delete(buf, { force = true })
    end

    if not launch(resume) then
      return false
    end
  end

  vim.cmd.startinsert()
  return true
end

function M.toggle()
  if not M.hide() then
    show(false)
  end
end

function M.send(visual)
  local path = api.nvim_buf_get_name(0)
  local first, last, selection, context

  if vim.bo.buftype ~= "" or path == "" then
    vim.notify("파일 버퍼에서 F6을 사용하세요.", vim.log.levels.WARN)
    return
  end

  context = vim.fs.relpath(root, path) or path
  if visual then
    first, last = vim.fn.getpos("v"), vim.fn.getpos(".")
    selection = vim.fn.getregion(first, last, { type = vim.fn.mode(), exclusive = vim.o.selection == "exclusive" })
    context = context .. (":%d-%d"):format(math.min(first[2], last[2]), math.max(first[2], last[2]))
    if vim.bo.modified then
      context = context .. "\n" .. table.concat(selection, "\n")
    end

    vim.cmd.normal({ args = { vim.keycode("<Esc>") }, bang = true })
  elseif vim.bo.modified then
    vim.notify("저장 전 변경 내용은 포함되지 않습니다. 선택 영역은 Visual 모드에서 전달하세요.")
  end

  if show(false) then
    pending = (pending or "") .. context:gsub("\27", "") .. " "
    paste()
  end
end

api.nvim_create_user_command("CodexResume", function()
  if running() then
    show(false)
    vim.notify("실행 중인 Codex에서 /resume 을 입력하세요.")
    return
  end

  show(true)
end, {})

vim.opt.autoread = true
api.nvim_create_autocmd({ "BufEnter", "FocusGained", "CursorHold" }, {
  callback = function()
    if buf and vim.bo.buftype == "" and not vim.bo.modified then
      vim.cmd("silent checktime " .. api.nvim_get_current_buf())
    end
  end,
})

return M
