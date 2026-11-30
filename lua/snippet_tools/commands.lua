local M = {}
local registry = require("base_tools.user_command").new()
local cleanup

function M.setup(actions)
  local function info()
    vim.notify(
      vim.inspect(actions.inspect()),
      vim.log.levels.INFO,
      { title = "snippet-tools.nvim", filetype = "lua" }
    )
  end

  cleanup = registry.create_group("SnippetTools", {
    default = "menu",
    menu = true,
    actions = {
      { name = "info", run = info, nargs = 0 },
      { name = "stop", run = actions.stop, nargs = 0 },
      { name = "reload", run = actions.reload, nargs = 0 },
    },
  }, { desc = "Inspect, stop, or reload snippets" })
end

function M.dispose()
  if cleanup then
    pcall(cleanup)
    cleanup = nil
  end
end

return M
