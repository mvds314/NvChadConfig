# Migrate completion from nvim-cmp to blink.cmp

## Problem

NvChad commit `0805d9b` ("feat(cmp): switch to blink.cmp", 2026-12-24) made
`saghen/blink.cmp` the default completion engine. Our config still defines an
`hrsh7th/nvim-cmp` spec in `lua/plugins/init.lua` (manual trigger only, `cmp-dap`
source for DAP buffers), and Avante lists `nvim-cmp` as a dependency. The result
is two completion engines: blink auto-pops in every buffer, while nvim-cmp loads
only when Avante pulls it in.

## Goal

Use blink.cmp only, with the same behavior we had under nvim-cmp:

1. The completion menu does not auto-show while typing; `<C-space>` opens it.
2. DAP buffers (`dap-repl`, `dapui_watches`, `dapui_hover`) complete from
   `cmp-dap`.
3. Avante input buffers get Avante's slash commands, `@` mentions and `#`
   shortcuts.

## Scope

- `lua/plugins/init.lua`
  - Replace the `hrsh7th/nvim-cmp` spec with a `saghen/blink.cmp` override spec
    that is merged with NvChad's (NvChad returns `opts` from a function; lazy.nvim
    deep-merges a table `opts` from our spec on top of it):
    - `dependencies = { "saghen/blink.compat" }`. `cmp-dap` is deliberately not a
      dependency here: its module requires `dap` at load time, and blink.cmp
      loads on the first `InsertEnter`/`CmdlineEnter` in any buffer.
    - `completion.menu.auto_show = false`. In blink 1.10.2 the cmdline mode has
      its own `cmdline.completion.menu.auto_show` default, so this only affects
      insert mode.
    - `sources.per_filetype` for `dap-repl`, `dapui_watches`, `dapui_hover` =
      `{ "dap" }`; for `AvanteInput` = `{ inherit_defaults = true,
      "avante_commands", "avante_mentions", "avante_shortcuts" }`; for
      `AvantePromptInput` = `{ inherit_defaults = true, "avante_prompt_mentions" }`.
    - `sources.providers` entries for those five names with
      `module = "blink.compat.source"` (Avante score offsets from its README).
  - Add a `saghen/blink.compat` spec: `version = "2.*"`, `lazy = true`, `opts = {}`.
  - Drop the commented-out `{ import = "nvchad.blink.lazyspec" }` line; it is
    now an empty spec in NvChad's ui plugin.
- `lua/plugins/debug.lua`: add a `rcarriga/cmp-dap` spec with
  `ft = { "dap-repl", "dapui_watches", "dapui_hover" }` and
  `dependencies = { "saghen/blink.compat" }`, so it loads (and registers `dap`
  with blink.compat) only once a DAP buffer exists, which already needs nvim-dap.
- `lua/plugins/ai.lua`: replace the Avante dependency `hrsh7th/nvim-cmp` with
  `saghen/blink.compat`, so the `cmp` shim is on the runtime path when Avante's
  `setup()` calls `pcall(require, "cmp")` and registers its sources. Update the
  stale "nvim-cmp" wording in the copilot.lua comments.
- `lazy-lock.json`: remove `nvim-cmp`, add `blink.compat` (via `:Lazy! clean` /
  `:Lazy! install`, not by updating other plugins).

## Non-goals

- No change to NvChad's blink keymaps, snippets (LuaSnip stays), autopairs or
  appearance.
- No Copilot completion source in blink (existing TODO stays).
- No change to `lua/configs/lspconfig.lua`; NvChad's capabilities do not depend
  on cmp.

## Why blink.compat instead of native sources

- `cmp-dap` has no native blink port; blink.compat is the documented route.
- Avante's README documents blink.compat. Its `setup()` calls
  `cmp.register_source(...)` and `cmp.setup.filetype(...)`; blink.compat's `cmp`
  shim implements `register_source` and stubs `setup.filetype` as a no-op, so
  the call succeeds. The native `Kaiser-Yang/blink-cmp-avante` would add one more
  plugin while we need blink.compat for DAP anyway.
- The `enabled` override (allowing completion in DAP prompt buffers) is no
  longer needed: blink's `enabled()` already makes an exception for `dap-repl`
  and `dapui_*` filetypes.

## Validation

There is no test suite in this repo (validation is StyLua plus headless Neovim
probes, as in earlier plans).

- `stylua --check lua/`.
- `nvim --headless "+Lazy! clean" "+Lazy! install" +qa`: no errors, lockfile
  has `blink.compat` and no `nvim-cmp`.
- Headless probe after `require("lazy").load { plugins = { "blink.cmp" } }`:
  - `completion.menu.auto_show` is turned into a mode-specific function by
    blink; calling it in normal mode returns `false`.
  - `sources.per_filetype["dap-repl"]` contains `"dap"` and the `dap` provider
    module is `blink.compat.source`; same check for the Avante providers.
  - `require("lazy.core.config").plugins["nvim-cmp"] == nil`.
  - `pcall(require, "cmp")` resolves to blink.compat's shim (has
    `register_source`, `setup.filetype` is callable, and
    `cmp.lsp.CompletionItemKind ~= nil`, which `cmp_dap` reads at load).
  - Opening a `dap-repl` buffer loads `cmp-dap` and registers the `dap` source
    in `blink.compat.registry`; nvim-dap is not loaded by entering insert mode
    in a plain Lua buffer.
  - `v:errmsg` empty, no stderr.
- Error path: with `blink.compat` not loaded, Avante's `pcall(require, "cmp")`
  returns false and setup continues (no crash). Checked by reading Avante's
  code, not tested.
- Not covered headless: actually popping the menu with `<C-space>`, DAP REPL
  completion during a live session, Avante `@`/`/` completion. You need to check
  these by hand.

## Risks

- lazy.nvim merges our table `opts` onto NvChad's function `opts`; if blink
  changes `per_filetype` semantics, the Avante/DAP lists could replace instead of
  extend defaults. `inherit_defaults = true` covers Avante; DAP intentionally
  uses `dap` only, as before.
- cmp-dap registers its source from `after/plugin`; it must load after
  blink.compat. Its own spec declares blink.compat as a dependency, and its `ft`
  trigger fires on `FileType`, before you can type in the DAP buffer.
- With `auto_show = false`, blink still fetches items on each keystroke and only
  hides them; nvim-cmp's `autocomplete = false` fetched nothing. Small
  performance difference, no behavior change.
- `<C-e>` is both Copilot's accept key and blink's default `hide`. blink uses
  `fallback`, so with the menu closed `<C-e>` still reaches Copilot. Check by hand.

## Review

Architect: APPROVE WITH CHANGES. It confirmed the opts merge, `inherit_defaults`
support and that cmdline `auto_show` is unaffected. Its two required changes
are now in the plan: move `cmp-dap` to its own `ft`-gated spec in `debug.lua`
(otherwise blink would load nvim-dap everywhere), and probe `auto_show` as a
mode-specific function.

## Open questions

None.

## Results

Implemented as planned. `lazy-lock.json` is gitignored, so the lockfile change
(`nvim-cmp` removed, `blink.compat` `2ed6d9a` added) is local only. `Lazy! clean` /
`Lazy! install` installed blink.compat and removed nvim-cmp. Validated by the
Validator agent; the Simplifier proposed no changes.

- `stylua --check lua/` -> PASS.
- Headless startup -> PASS.
- Loading blink.cmp and avante.nvim headless -> PASS.

Headless probe results:

- `completion.menu.auto_show` resolves to `false` in normal mode; `cmdline.enabled`
  is `true`.
- `per_filetype["dap-repl"]` = `{ "dap" }`; `AvanteInput` has `inherit_defaults`
  plus the three Avante sources.
- Providers use `blink.compat.source`; no `nvim-cmp` spec remains.
- nvim-dap is not loaded after loading blink.cmp in a Lua buffer.
- `require "cmp"` is blink.compat's shim, with `register_source`, `setup.filetype`
  and `cmp.lsp.CompletionItemKind`.
- Setting filetype `dap-repl` loads `cmp-dap` and registers `dap` in
  `blink.compat.registry`.
- Loading avante.nvim registers `avante_commands`, `avante_mentions`,
  `avante_shortcuts` and `avante_prompt_mentions`.
- `v:errmsg` holds a pre-existing `E216: No such group or event: matchparen`, with
  and without the change (unrelated).

Not tested (by hand): interactive `<C-space>`, live DAP REPL completion, Avante
`@` / `/` completion, `<C-e>` Copilot accept with blink.
