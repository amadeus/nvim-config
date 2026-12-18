-- Ensure that closing tabs restores appropriately
vim.opt.tabclose = "uselast"

local api = vim.api
local group = api.nvim_create_augroup("restore-focus", { clear = true })
local recent = {}
local restoring = false

-- The alternate window alone loses the focus order on consecutive closes.
api.nvim_create_autocmd("WinLeave", {
  group = group,
  callback = function()
    if restoring then
      return
    end
    local win = api.nvim_get_current_win()
    recent = vim.tbl_filter(function(id)
      return id ~= win and api.nvim_win_is_valid(id)
    end, recent)
    table.insert(recent, 1, win)
  end,
})

api.nvim_create_autocmd("WinClosed", {
  group = group,
  callback = function(args)
    local closed = tonumber(args.match)
    if closed ~= api.nvim_get_current_win() then
      return
    end
    local tab = api.nvim_get_current_tabpage()
    -- Let Neovim finish closing the split. Don't undo a later focus change.
    vim.schedule(function()
      if recent[1] ~= closed or api.nvim_get_current_tabpage() ~= tab then
        return
      end
      for _, win in ipairs(recent) do
        if vim.fn.win_id2win(win) ~= 0 then
          if win ~= api.nvim_get_current_win() then
            restoring = true
            pcall(api.nvim_set_current_win, win)
            restoring = false
          end
          return
        end
      end
    end)
  end,
})

-- In the last window :bdelete can pick a replacement from the jumplist.
api.nvim_create_autocmd("BufEnter", {
  group = group,
  callback = function(args)
    if vim.w.focused_buf ~= args.buf then
      vim.w.previous_buf = vim.w.focused_buf
      vim.w.focused_buf = args.buf
    end
  end,
})

api.nvim_create_autocmd("BufDelete", {
  group = group,
  callback = function(args)
    local previous = vim.w.previous_buf
    if args.buf ~= api.nvim_get_current_buf() or not previous then
      return
    end
    -- Auto-deleting buffers can disappear during an intentional :edit.
    if vim.bo[args.buf].bufhidden == "delete" or vim.bo[args.buf].bufhidden == "wipe" then
      return
    end
    local win = api.nvim_get_current_win()
    vim.schedule(function()
      if win ~= api.nvim_get_current_win() or vim.w.previous_buf ~= args.buf then
        return
      end
      if previous ~= api.nvim_get_current_buf() and vim.fn.buflisted(previous) == 1 then
        api.nvim_set_current_buf(previous)
      end
    end)
  end,
})

return {}
