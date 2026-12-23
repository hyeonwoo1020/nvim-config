local M = {}
local is_windows = vim.fn.has("win32") == 1

local function check_move(nodes, prefix)
  local seen = {}
  for _, node in ipairs(nodes) do
    if not vim.uv.fs_lstat(node.absolute_path) then
      return "Move cancelled, source unavailable: " .. node.absolute_path
    end
    local target = prefix .. node.name
    local key = is_windows and vim.fn.tolower(node.name) or node.name
    if seen[key] or vim.uv.fs_lstat(target) or vim.fn.bufloaded(target) == 1 then
      return "Move cancelled, destination in use: " .. target
    end
    seen[key] = true
    if node.type == "directory" then
      local source = vim.uv.fs_realpath(node.absolute_path) or node.absolute_path
      if vim.fs.relpath(source, prefix) then
        return "Cannot move a folder inside itself: " .. node.absolute_path
      end
    end
  end
end

local function release_child_watchers(node)
  -- On Windows, watching a subdirectory can prevent renaming its parent.
  if is_windows and node.type == "directory" then
    for _, child in ipairs(node.nodes) do
      child:destroy()
    end
    node.nodes = {} -- Reload recreates child watchers if the move fails.
  end
end

local function move_selection()
  -- Use nvim-tree's selection and rename helpers without touching bookmarks or cut items.
  local utils = require("nvim-tree.utils")
  local nodes = utils.filter_descendant_nodes(utils.get_visual_nodes() or {})
  if #nodes == 0 then
    return
  end

  vim.ui.input({
    prompt = "Move to: ",
    default = utils.path_add_trailing(vim.fn.fnamemodify(nodes[1].absolute_path, ":h")),
    completion = "dir",
  }, function(input)
    utils.clear_prompt()
    if not input or input == "" then
      return
    end

    local dir = vim.uv.fs_realpath(vim.fn.fnamemodify(input, ":p"))
    if not dir or vim.fn.filewritable(dir) ~= 2 then
      vim.notify("Choose an existing writable directory: " .. input, vim.log.levels.WARN)
      return
    end

    -- Check the entire selection before moving the first item.
    local prefix = utils.path_add_trailing(dir)
    local problem = check_move(nodes, prefix)
    if problem then
      vim.notify(problem, vim.log.levels.WARN)
      return
    end

    local rename = require("nvim-tree.actions.fs.rename-file").rename
    for _, node in ipairs(nodes) do
      release_child_watchers(node)
      rename(node, prefix .. node.name)
      if vim.uv.fs_lstat(node.absolute_path) then
        break -- nvim-tree reports rename errors but does not return a status.
      end
    end
    require("nvim-tree.api").tree.reload()
  end)
end

function M.on_attach(bufnr)
  local api = require("nvim-tree.api")
  api.map.on_attach.default(bufnr)

  local function map(mode, key, action, desc)
    vim.keymap.set(mode, key, action, {
      buffer = bufnr,
      silent = true,
      nowait = true,
      desc = "nvim-tree: " .. desc,
    })
  end

  map("n", "m", api.fs.rename_full, "Move by Full Path")
  map("x", "m", move_selection, "Move Selection to Directory")
  map({ "n", "x" }, "gm", api.marks.toggle, "Toggle Bookmark")
end

function M.pick_window()
  local target, target_row, target_col
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local config = vim.api.nvim_win_get_config(win)
    local buf = vim.api.nvim_win_get_buf(win)
    if config.relative == "" and not config.external
      and vim.bo[buf].buftype == "" and vim.bo[buf].filetype ~= "NvimTree"
      and not vim.wo[win].previewwindow and not vim.wo[win].winfixbuf then
      local position = vim.api.nvim_win_get_position(win)
      local row, col = position[1], position[2]
      -- Prefer the upper window when the rightmost column is split horizontally.
      if not target or col > target_col or (col == target_col and row < target_row) then
        target, target_row, target_col = win, row, col
      end
    end
  end
  if not target then
    vim.cmd("botright vnew")
    target = vim.api.nvim_get_current_win()
  end
  return target
end

return M
