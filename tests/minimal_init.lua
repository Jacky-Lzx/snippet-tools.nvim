vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.opt.runtimepath:append(
  vim.env.BASE_TOOLS_PATH or vim.fs.joinpath(vim.fn.getcwd(), "..", "base-tools.nvim")
)
vim.o.swapfile = false
vim.o.shadafile = "NONE"
vim.o.termguicolors = true
