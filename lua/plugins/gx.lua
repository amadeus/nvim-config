return {
  "chrishrb/gx.nvim",
  version = false,
  keys = { { "gx", "<cmd>Browse<cr>", mode = { "n", "x" } } },
  cmd = { "Browse" },
  submodules = false,
  init = function()
    -- disable netrw gx
    vim.g.netrw_nogx = 1
  end,
  opts = {
    handlers = {
      plugin = true,
      github = true,
      brewfile = true,
      package_json = true,
      search = false,
    },
  },
  config = function(_, opts)
    if (vim.env.REX_BLOCK or "") ~= "" then
      opts.open_browser_app = assert(vim.api.nvim_get_runtime_file("scripts/gx-rex", false)[1])
      opts.open_browser_args = {}
    end
    require("gx").setup(opts)
  end,
}
