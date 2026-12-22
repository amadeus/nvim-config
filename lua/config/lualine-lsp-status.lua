-- AI Slop Ahead... not sure if this is the best way to do this, but here we
-- are
local LspStatus = require("lualine.component"):extend()

local progress = {
  initialized = false,
  work_by_client_id = {},
  busy_git_dirs = {},
}

local animation_timer

local function animate(interval)
  if animation_timer or vim.o.laststatus == 0 or (vim.o.laststatus == 1 and vim.fn.winnr("$") == 1) then
    return
  end

  -- Rendering a busy spinner schedules the next frame; an idle or hidden one stops the chain.
  animation_timer = vim.defer_fn(function()
    animation_timer = nil
    if vim.o.laststatus == 0 or (vim.o.laststatus == 1 and vim.fn.winnr("$") == 1) then
      return
    end
    require("lualine").refresh({ scope = "window", place = { "statusline" }, force = true })
  end, interval)
end

progress.setup = function()
  if progress.initialized then
    return
  end

  local group = vim.api.nvim_create_augroup("lualine_minimal_progress", { clear = true })
  vim.api.nvim_create_autocmd("LspProgress", {
    desc = "Track LSP progress for minimal status display",
    pattern = { "begin", "end" },
    group = group,
    callback = function(event)
      local kind = event.data.params.value.kind
      local client_id = event.data.client_id

      local work = progress.work_by_client_id[client_id] or 0
      local work_change = kind == "begin" and 1 or (kind == "end" and -1 or 0)

      progress.work_by_client_id[client_id] = math.max(work + work_change, 0)

      if (work == 0 and work_change > 0) or (work == 1 and work_change < 0) then
        require("lualine").refresh({ scope = "window", place = { "statusline" } })
      end
    end,
  })

  vim.api.nvim_create_autocmd("User", {
    desc = "Track Fugitive status and staging activity per repository",
    pattern = { "FugitiveStatusBusy", "FugitiveStatusIdle" },
    group = group,
    callback = function(event)
      progress.busy_git_dirs[vim.fn.FugitiveGitDir()] = event.match == "FugitiveStatusBusy" or nil
      require("lualine").refresh({ place = { "statusline" } })
    end,
  })

  progress.initialized = true
end

local default_options = {
  spinner_symbols = { "𜴂", "𜴅", "𜴡", "𜶖", "𜷋", "𜶻", "𜵈", "𜴍" },
  done_symbol = "✓",
  spinner_interval = 80,
}

function LspStatus:init(options)
  LspStatus.super.init(self, options)
  self.options = vim.tbl_deep_extend("keep", self.options or {}, default_options)
  progress.setup()
end

function LspStatus:update_status()
  local get_lsp_clients = vim.lsp.get_clients
  local clients = get_lsp_clients({ bufnr = vim.api.nvim_get_current_buf() })
  -- Skip repository lookups on idle redraws.
  local git_busy = next(progress.busy_git_dirs) and progress.busy_git_dirs[vim.fn.FugitiveGitDir()]
  local lsp_busy = false
  for _, client in ipairs(clients) do
    local work = progress.work_by_client_id[client.id] or 0
    if work > 0 then
      lsp_busy = true
      break
    end
  end

  if git_busy or lsp_busy then
    animate(self.options.spinner_interval)
    local hrtime = (vim.uv or vim.loop).hrtime
    local spinner_idx = math.floor(hrtime() / (1e6 * self.options.spinner_interval)) % #self.options.spinner_symbols + 1
    return (git_busy and " " or "") .. (lsp_busy and "💡 " or "") .. self.options.spinner_symbols[spinner_idx]
  else
    return #clients > 0 and self.options.done_symbol or ""
  end
end

return LspStatus
