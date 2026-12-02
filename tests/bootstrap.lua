vim.opt.rtp:prepend(vim.fn.getcwd())
local bootstrap = require("snippet_tools.bootstrap")
bootstrap.setup({ keymap = { strategy = "replace" }, paths = {}, extends = { markdown = { "tex" } } })
assert(not package.loaded.snippet_tools)
local ready = 0
vim.api.nvim_create_autocmd("User", {
  pattern = "SnippetToolsReady",
  callback = function()
    ready = ready + 1
  end,
})
vim.api.nvim_exec_autocmds("InsertEnter", {})
assert(package.loaded.snippet_tools and ready == 1)
bootstrap.ensure()
assert(ready == 1 and vim.fn.exists("#SnippetToolsBootstrap") == 0)

require("snippet_tools").dispose()
bootstrap.setup({ keymap = { strategy = "replace" } })
assert(vim.fn.exists(":SnippetTools") == 0)
vim.cmd("SnippetTools reload")
assert(vim.fn.exists(":SnippetTools") == 2)
assert(ready == 2 and vim.fn.exists("#SnippetToolsBootstrap") == 0)
print("Snippet-owned first-input and first-command setup passed")
