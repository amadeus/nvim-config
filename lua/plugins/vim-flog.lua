return {
  "rbong/vim-flog",
  cmd = { "Flog", "Flogsplit", "Floggit" },
  dependencies = { "vim-fugitive" },
  config = function()
    vim.g.flog_default_opts = {
      date = "format:%Y-%m-%d %H:%M:%S",
    }
  end,
}
