local config = require("base_tools.config")
local validate = require("base_tools.config.validators")

local disabled = validate.one_of({ false })
local paths = validate.list_of(validate.nonempty_string())
local actions = validate.one_of({
  "expand_trigger",
  "expand_or_jump",
  "jump_forward",
  "jump_backward",
  "choice_next",
  "choice_prev",
  "select_choice",
  "stop",
})

return config.new({
  auto = { default = true, validate = validate.type("boolean") },
  enabled = {
    validate = validate.optional(validate.any_of(validate.type("boolean"), validate.type("function"))),
  },
  keymap = {
    default = {},
    validate = validate.any_of(disabled, validate.map_of(actions, validate.type("string"))),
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
