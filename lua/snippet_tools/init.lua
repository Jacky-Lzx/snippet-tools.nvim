local M = {}

local keymap = require("base_tools.keymap")
local keys = require("base_tools.keys")
local registry = require("snippet_tools.registry")
local session = require("snippet_tools.session")
local config = {}
local group, maps, auto_pending = nil, {}, false
local generation = 0
local auto_guard = {}
local selections = {}
local function load(filetype, reload, buf)
  return require("snippet_tools.loader").load(registry.filetypes(filetype), reload, buf)
end

local function feed(key)
  vim.api.nvim_feedkeys(keys.encode(key), "in", false)
end

local function enabled(ctx)
  return config.enabled ~= false and (type(config.enabled) ~= "function" or config.enabled(ctx))
end

function M.get_selection(buf)
  return selections[buf or vim.api.nvim_get_current_buf()] or ""
end

function M.clear_selection(buf)
  selections[buf or vim.api.nvim_get_current_buf()] = nil
end

function M.cut_selection()
  local mode = vim.fn.mode()
  if mode ~= "v" and mode ~= "V" and mode ~= "\22" then
    return false
  end

  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), {
    type = mode,
    exclusive = vim.o.selection == "exclusive",
  })
  local text = table.concat(lines, "\n")
  selections[vim.api.nvim_get_current_buf()] = text
  feed('"_c')
  return text
end

function M.context()
  local pos = vim.api.nvim_win_get_cursor(0)
  local line = vim.api.nvim_get_current_line()
  return {
    bufnr = vim.api.nvim_get_current_buf(),
    filetype = vim.bo.filetype,
    row = pos[1] - 1,
    col = pos[2],
    before = line:sub(1, pos[2]),
    line = line,
    tick = vim.api.nvim_buf_get_changedtick(0),
    cache = {},
    selected_text = M.get_selection(),
  }
end

function M.expand(body, options)
  options = vim.tbl_extend("force", {}, options or {})
  options.context = options.context or M.context()
  if options.selected_text == nil then
    options.selected_text = M.get_selection()
  end
  options.context.selected_text = options.selected_text
  options.variables = require("snippet_tools.variables").snapshot(options)
  if type(body) == "string" then
    body = require("snippet_tools.parser").parse(body)
  end
  local expanded = session.expand(require("snippet_tools.nodes").normalize(body), options)
  if expanded then
    M.clear_selection()
    vim.api.nvim_exec_autocmds(
      "User",
      { pattern = "SnippetToolsExpand", modeline = false, data = { bufnr = vim.api.nvim_get_current_buf() } }
    )
  end

  return expanded
end

function M.expand_definition(entry, match, options)
  options = vim.tbl_extend("force", {}, options or {})
  local ctx = options.context or M.context()
  if entry.root then
    local path = require("snippet_tools.path")
    if not path.contains(entry.root, path.buffer(ctx.bufnr)) then
      return false
    end
  end
  options.context = ctx
  options.context.match = match
  if match and not options.keep_trigger then
    options.range = { { ctx.row, match.start_col }, { ctx.row, ctx.col } }
  end
  return M.expand(entry.body, options)
end

function M.expand_trigger()
  local ctx = M.context()
  if not enabled(ctx) then
    return false
  end
  load(ctx.filetype, false, ctx.bufnr)
  local entry, match = registry.find(ctx, false)
  if not entry then
    return false
  end
  return M.expand_definition(entry, match, { context = ctx })
end

function M.expand_or_jump()
  if M.expand_trigger() then
    return true
  end
  return M.jump(1)
end
M.add = registry.add
M.remove = registry.remove
M.filetype_extend = function(filetype, parents)
  registry.extend(filetype, parents)
  if group then
    load(vim.bo.filetype)
  end
end
M.available = function(ctx)
  ctx = ctx or M.context()
  ctx.selected_text = ctx.selected_text or M.get_selection(ctx.bufnr)
  load(ctx.filetype, false, ctx.bufnr)
  return registry.available(ctx)
end
M.active = session.active
M.jump = session.jump
M.stop = function()
  session.stop(nil, true)
  return true
end
M.reload = function()
  return load(vim.bo.filetype, true)
end
M.update = session.update
M.change_choice = session.change_choice
M.select_choice = session.select_choice
M.choices = session.choices
M.inspect = function()
  local result, ctx = session.inspect(), M.context()
  result.sources = require("snippet_tools.loader").inspect(registry.filetypes(ctx.filetype), ctx.bufnr)
  result.definitions = registry.explain(ctx)
  return result
end

function M._auto(version)
  if version and version ~= generation then
    return
  end
  auto_pending = false
  local buf = vim.api.nvim_get_current_buf()
  if not group or not config.auto or vim.api.nvim_get_mode().mode ~= "i" or not vim.bo.modifiable then
    return
  end
  local ctx = M.context()
  if not enabled(ctx) then
    return
  end
  load(ctx.filetype, false, ctx.bufnr)
  if auto_guard[buf] == ctx.tick then
    return
  end
  local entry, match = registry.find(ctx, true)
  if entry then
    local ok, err = pcall(M.expand_definition, entry, match, { context = ctx })
    auto_guard[buf] = vim.api.nvim_buf_get_changedtick(buf)
    if not ok then
      vim.notify("snippet-tools: " .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

function M.is_configured()
  return group ~= nil
end

function M.dispose()
  generation = generation + 1
  session.dispose()
  local loader = package.loaded["snippet_tools.loader"]
  if loader then
    loader.dispose()
  end
  local display = package.loaded["snippet_tools.display"]
  if display then
    display.configure()
  end
  if group then
    vim.api.nvim_del_augroup_by_id(group)
    group = nil
  end
  local commands = package.loaded["snippet_tools.commands"]
  if commands then
    commands.dispose()
  end
  for index = #maps, 1, -1 do
    maps[index]()
  end
  maps, auto_guard, selections = {}, {}, {}
  auto_pending = false
  config = {}
end

function M.setup(options)
  assert(vim.fn.has("nvim-0.12") == 1, "snippet-tools requires Neovim 0.12+")
  assert(
    vim.version.ge(require("base_tools").version, "0.1.11"),
    "snippet-tools requires base-tools.nvim 0.1.11+"
  )
  options = require("snippet_tools.config"):resolve(options)
  local bindings = keymap.resolve_config(options.keymap)
  local loader = require("snippet_tools.loader")
  local prepared = loader.prepare(options.paths, options.project)
  require("snippet_tools.display").resolve(options.ext_opts)
  local commands = require("snippet_tools.commands")
  M.dispose()
  require("snippet_tools.display").configure(options.ext_opts)
  config = { auto = options.auto, enabled = options.enabled }
  group = vim.api.nvim_create_augroup("SnippetTools", { clear = true })
  loader.apply(prepared)
  load(vim.bo.filetype)
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(args)
      load(vim.bo[args.buf].filetype, false, args.buf)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufFilePost" }, {
    group = group,
    callback = function(args)
      require("snippet_tools.path").invalidate(args.buf)
      load(vim.bo[args.buf].filetype, false, args.buf)
    end,
  })
  commands.setup({
    inspect = M.inspect,
    stop = M.stop,
    reload = M.reload,
  })
  local function highlights()
    vim.api.nvim_set_hl(0, "SnippetToolsPlaceholder", { default = true, link = "Visual" })
    vim.api.nvim_set_hl(0, "SnippetToolsActive", { default = true, link = "IncSearch" })
  end
  highlights()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlights })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "InsertLeave", "ModeChanged" }, {
    group = group,
    callback = function()
      session.check_cursor()
    end,
  })
  vim.api.nvim_create_autocmd("BufLeave", {
    group = group,
    callback = function(args)
      session.leave_buffer(args.buf)
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(args)
      auto_guard[args.buf] = nil
      selections[args.buf] = nil
      require("snippet_tools.path").invalidate(args.buf)
    end,
  })
  vim.api.nvim_create_autocmd("InsertCharPre", {
    group = group,
    callback = function()
      if config.auto and not auto_pending and registry.has_auto(vim.bo.filetype) then
        auto_pending = true
        feed("<Cmd>lua require('snippet_tools')._auto(" .. generation .. ")<CR>")
      end
    end,
  })
  for _, binding in ipairs(bindings) do
    for _, mode in ipairs({ "i", "s" }) do
      local cleanup, previous, installed
      local descriptions = vim.tbl_map(function(action)
        return type(action) == "string" and action or "custom action"
      end, binding.actions)
      cleanup, previous, installed = keymap.install(mode, binding.lhs, function()
        for _, action in ipairs(binding.actions) do
          local handled
          if type(action) == "function" then
            handled = action(M)
          else
            handled = M[action]()
          end
          if handled then
            return
          end
        end
        keymap.replay(installed.lhs, previous)
      end, {
        silent = true,
        desc = binding.desc or "snippet-tools " .. table.concat(descriptions, " / "),
      })
      maps[#maps + 1] = cleanup
    end
  end
  return M
end
M.jump_forward = function()
  return M.jump(1)
end
M.jump_backward = function()
  return M.jump(-1)
end
M.choice_next = function()
  return M.change_choice(1)
end
M.choice_prev = function()
  return M.change_choice(-1)
end

for name, fn in pairs(require("snippet_tools.nodes")) do
  if name ~= "normalize" then
    M[name] = fn
  end
end

M.t, M.i, M.c, M.f, M.d, M.rep = M.text, M.insert, M.choice, M.func, M.dynamic, M.mirror

function M.fmt(template, args, opts)
  return require("snippet_tools.fmt").fmt(template, args, opts)
end

function M.fmta(template, args, opts)
  return require("snippet_tools.fmt").fmta(template, args, opts)
end

return M
