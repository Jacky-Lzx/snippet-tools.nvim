local config = require("base_tools.config")
local validate = require("base_tools.config.validators")

local disabled = validate.one_of({ false })
local paths = validate.list_of(validate.nonempty_string())
local actions = {
  expand_trigger = true,
  expand_or_jump = true,
  jump_forward = true,
  jump_backward = true,
  choice_next = true,
  choice_prev = true,
  select_choice = true,
  stop = true,
}

return config.new({
  auto = { default = true, validate = validate.type("boolean") },
  enabled = {
    validate = validate.optional(validate.any_of(validate.type("boolean"), validate.type("function"))),
  },
  keymap = {
    default = {},
    replace = true,
    validate = function(spec)
      require("base_tools.keymap").resolve_config(spec, { name = "keymap", actions = actions })
      return true
    end,
  },
  paths = { default = {}, validate = paths },
  project = {
    default_choice = "disabled",
    choices = {
      disabled = { value = false },
      enabled = {
        fields = {
          root = { validate = validate.nonempty_string() },
          paths = { validate = validate.optional(validate.any_of(disabled, paths)) },
        },
      },
    },
  },
  ext_opts = { validate = validate.optional(validate.type("table")) },
}, { context = require("base_tools.context").new("snippet-tools") })
