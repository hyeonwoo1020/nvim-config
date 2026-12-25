local M = {}
local api = vim.api

function M.attach(buf)
  local thumb, dragging, queued, last
  local group = api.nvim_create_augroup("CodexScroll", { clear = true })

  local function geometry()
    local win = vim.fn.bufwinid(buf)
    local count, height, size, pos, top

    if win == -1 or api.nvim_win_get_config(win).relative ~= "editor" then
      return
    end

    count = api.nvim_buf_line_count(buf)
    height = api.nvim_win_get_height(win)
    if count <= height or height < 2 then
      return
    end

    pos = api.nvim_win_get_position(win)
    size = math.max(1, math.floor(height * height / count))
    top = vim.fn.getwininfo(win)[1].topline - 1
    return {
      win = win, row = pos[1] + 1, col = pos[2] + api.nvim_win_get_width(win) + 1,
      size = size, range = count - height, travel = height - size,
      offset = math.floor(top * (height - size) / (count - height) + 0.5),
    }
  end

  local function hide()
    if thumb and api.nvim_win_is_valid(thumb) then
      api.nvim_win_close(thumb, true)
    end

    thumb, dragging, last = nil, nil, nil
  end

  local function update()
    local g = api.nvim_buf_is_valid(buf) and geometry()
    local config, scratch

    queued = false
    if not g then
      hide()
      return
    end

    config = {
      relative = "editor", row = g.row + g.offset, col = g.col,
      width = 1, height = g.size, focusable = false, mouse = false,
      style = "minimal", border = "none", zindex = 51,
    }
    if thumb and api.nvim_win_is_valid(thumb) then
      if not vim.deep_equal(last, config) then
        api.nvim_win_set_config(thumb, config)
        last = config
      end
      return
    end

    scratch = api.nvim_create_buf(false, true)
    vim.bo[scratch].bufhidden = "wipe"
    thumb = api.nvim_open_win(scratch, false, config)
    last = config
    vim.wo[thumb].fillchars = "eob: "
    vim.wo[thumb].winhighlight = "Normal:PmenuThumb,NormalFloat:PmenuThumb,EndOfBuffer:PmenuThumb"
  end

  local function refresh()
    if not queued then
      queued = true
      vim.schedule(update)
    end
  end

  api.nvim_buf_attach(buf, false, {
    on_lines = refresh,
    on_detach = function()
      api.nvim_clear_autocmds({ group = group })
      vim.schedule(hide)
    end,
  })
  api.nvim_create_autocmd({ "WinScrolled", "BufWinEnter", "BufWinLeave", "TabEnter", "VimResized" }, {
    group = group, callback = refresh,
  })

  local function mouse(key)
    local g = geometry()
    local pos = vim.fn.getmousepos()
    local y, offset, line, prefix

    if not g or g.win ~= api.nvim_get_current_win() then
      return key
    end

    y = pos.screenrow - 1 - g.row
    if key == "<LeftMouse>" then
      dragging = nil
      if pos.screencol - 1 ~= g.col or y < 0 or y >= g.travel + g.size then
        return key
      end

      dragging = y >= g.offset and y < g.offset + g.size and y - g.offset or math.floor(g.size / 2)
    end

    if not dragging then
      return key
    end

    offset = math.max(0, math.min(g.travel, y - dragging))
    line = math.floor(offset * g.range / g.travel + 0.5) + 1
    prefix = vim.fn.mode() == "t" and "<C-\\><C-n>" or ""
    if key == "<LeftRelease>" then
      dragging = nil
      if offset == g.travel then
        return prefix .. "Gi"
      end
    end

    return prefix .. line .. "Gzt"
  end

  for _, key in ipairs({ "<LeftMouse>", "<LeftDrag>", "<LeftRelease>" }) do
    vim.keymap.set({ "n", "t" }, key, function() return mouse(key) end, { buffer = buf, expr = true })
  end

  refresh()
end

return M
