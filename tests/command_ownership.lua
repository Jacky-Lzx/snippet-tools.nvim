local plugin = require("snippet_tools")

plugin.dispose()
assert(not package.loaded["snippet_tools.commands"])

plugin.setup()
assert(vim.deep_equal(vim.fn.getcompletion("SnippetTools ", "cmdline"), { "info", "stop", "reload", "menu" }))
assert(vim.deep_equal(vim.fn.getcompletion("SnippetTools re", "cmdline"), { "reload" }))
assert(not pcall(vim.cmd, "SnippetTools unknown"))

local select = vim.ui.select
local menu_calls = 0
vim.ui.select = function(items, opts, on_choice)
  assert(opts.prompt == "SnippetTools")
  assert(vim.deep_equal(vim.tbl_map(opts.format_item, items), { "info", "stop", "reload" }))
  menu_calls = menu_calls + 1
  on_choice(nil)
end
vim.cmd("SnippetTools")
vim.cmd("SnippetTools menu")
vim.ui.select = select
assert(menu_calls == 2)

local info
vim.notify = function(message, level, opts)
  info = { message, level, opts }
end
vim.cmd("SnippetTools info")
assert(info[1] == vim.inspect(plugin.inspect()))
assert(info[2] == vim.log.levels.INFO)
assert(vim.deep_equal(info[3], { title = "snippet-tools.nvim", filetype = "lua" }))

vim.cmd("SnippetTools reload")
assert(plugin.expand("${1:field}$0"))
assert(plugin.active())
assert(not pcall(vim.cmd, "SnippetTools stop extra"))
assert(plugin.active())
vim.cmd("SnippetTools stop")
assert(not plugin.active())

local external_calls = 0
vim.api.nvim_create_user_command("SnippetTools", function()
  external_calls = external_calls + 1
end, {})
plugin.dispose()
plugin.dispose()
vim.cmd("SnippetTools")
assert(external_calls == 1)

local ok, err = pcall(plugin.setup)
assert(not ok and tostring(err):find("Command already exists: SnippetTools", 1, true))
vim.cmd("SnippetTools")
assert(external_calls == 2)
vim.api.nvim_del_user_command("SnippetTools")
plugin.setup()
vim.cmd("SnippetTools stop")
plugin.dispose()
assert(vim.fn.exists(":SnippetTools") == 0)

print("Snippet commands: menu, completion, dispatch, argument validation, ownership and setup retry passed")
