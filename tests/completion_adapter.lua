vim.opt.rtp:prepend(vim.fn.getcwd())
local bridge = require("snippet_tools.integrations.completion_tools")
local opts = bridge.options()
assert(not package.loaded.snippet_tools)
assert(not opts.snippets.active(1) and not opts.snippets.jump(1))
assert(not package.loaded.snippet_tools)
local calls, expansions = 0, {}
local engine = {
  expand = function(text, options)
    expansions[#expansions + 1] = { text, options }
    return true
  end,
  available = function()
    return {}
  end,
}
package.loaded["snippet_tools.bootstrap"] = {
  ensure = function()
    calls = calls + 1
    return engine
  end,
}
assert(opts.snippets.expand("value", { insert_text_mode = 1 }))
assert(vim.deep_equal(expansions[1][2], { indent = false, expand_tabs = false, join_undo = true }))
opts.snippets.expand("value")
assert(vim.deep_equal(expansions[2][2], { indent = true, expand_tabs = true, join_undo = true }))
local result
package.loaded.snippet_tools = engine
opts.providers.snippets.complete({ mode = "insert" }, function(value)
  result = value
end)
assert(result and #result.items == 0 and calls == 3)
print("Completion adapter: cold queries, first-use initialization and expansion options passed")

-- A directly configured engine is reused without replacing project definitions.
package.loaded["snippet_tools.bootstrap"] = nil
package.loaded.snippet_tools = nil
local real = require("snippet_tools")
real.setup({ keymap = false, paths = {} })
real.add("all", { { trigger = "kept", body = "kept" } })
local result2
bridge.new().complete({ filetype = "lua", before = "", start_col = 0 }, function(value)
  result2 = value
end)
assert(result2.items[1] and result2.items[1].label == "kept")
real.dispose()
assert(not real.is_configured())
