local M = {}
local registry = require("base_tools.user_command").new()
local cleanup

local function without_arguments(run)
  return function(args)
    assert(#args.fargs == 1, "Usage: SnippetTools " .. args.fargs[1])
    return run()
  end
end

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
      { name = "info", run = without_arguments(info) },
      { name = "stop", run = without_arguments(actions.stop) },
      { name = "reload", run = without_arguments(actions.reload) },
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
