# snippet-tools.nvim

A pure Lua snippet engine with programmable nodes and collections.

## Features

- Expand tabstops, mirrors, choices and nested snippets.
- Compose function/dynamic nodes and readable fmt/fmta templates.
- Load Lua collections lazily and integrate with completion-tools.

## Requirements

Neovim **0.12+** and [base-tools.nvim 0.1.10+](https://github.com/Jacky-Lzx/base-tools.nvim).
Completion integration is optional.

## Installation

With lazy.nvim:

```lua
{
  "Jacky-Lzx/snippet-tools.nvim",
  dependencies = { "Jacky-Lzx/base-tools.nvim" },
  main = "snippet_tools",
  opts = {
    keymap = { bindings = { ["<Tab>"] = "expand_or_jump", ["<S-Tab>"] = "jump_backward" } },
  },
}
```

Or put this repository and base-tools.nvim on `runtimepath`, then call:

```lua
require("snippet_tools").setup({
  keymap = { bindings = { ["<Tab>"] = "expand_or_jump", ["<S-Tab>"] = "jump_backward" } },
})
```

Add a first snippet after setup:

```lua
require("snippet_tools").add("lua", {
  { trigger = "fn", body = "function ${1:name}(${2:args})\n\t$0\nend" },
})
```

## Usage

Run `:SnippetTools` to choose a subcommand, then press Enter to run it.

```vim
:SnippetTools info
```

In a Lua buffer, type `fn`, press Tab to expand, then fill and advance through
the placeholders. These Tab mappings are the example above, not implicit defaults.

## Documentation

- [Complete reference](doc/snippet-tools.txt) — `:help snippet-tools`.
- [Workflow and integration guide](doc/guide.md).
- Diagnose availability with `:checkhealth snippet_tools`.

## Development

Run from the repository root:

```sh
python3 tests/run.py unit --filter docs
python3 tests/run.py default
```

See [the test workflow](tests/README.md) for dependencies, optional suites and
retained failure evidence. Local development overrides belong in your package
manager configuration; public installation uses the repository above.

[License](LICENSE).
