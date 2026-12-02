local root = assert(vim.env.SNIPPET_BENCH_ROOT)
local engine = vim.env.SNIPPET_BENCH_ENGINE
vim.opt.rtp:prepend(root)
if engine == "luasnip" then
  vim.opt.rtp:append(assert(vim.env.SNIPPET_BENCH_LUASNIP))
else
  vim.opt.rtp:append(vim.env.BASE_TOOLS_PATH or vim.fs.joinpath(root, "..", "base-tools.nvim"))
end
vim.loader.enable()
vim.o.swapfile = false
vim.o.shadafile = "NONE"
vim.o.termguicolors = true
vim.o.timeoutlen = 300
vim.o.ttimeoutlen = 10
vim.o.showmode = false
vim.o.showcmd = false
vim.o.ruler = false
vim.o.laststatus = 0
vim.o.hidden = true
vim.bo.filetype = "bench"
vim.bo.expandtab = true
vim.bo.shiftwidth = 2
if engine == "snippet-tools" then
  require("snippet_tools").setup({ keymap = { strategy = "replace" } })
else
  require("luasnip").setup({
    enable_autosnippets = true,
    keep_roots = false,
    link_roots = false,
    link_children = true,
    exit_roots = true,
    update_events = { "TextChanged", "TextChangedI" },
    delete_check_events = { "TextChanged", "TextChangedI" },
  })
end
dofile(vim.env.SNIPPET_BENCH_ROOT .. "/bench/input.lua")
