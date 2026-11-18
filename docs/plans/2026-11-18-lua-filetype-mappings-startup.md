# Move Lua `<F5>`/`<F9>` file-type mappings to `autocmds.lua`

## Problem

`init.lua` loads `lua/mappings.lua` inside `vim.schedule`, i.e. after startup.
The Lua `FileType` autocmd defining buffer-local `<F5>` (source file) and
`<F9>` (run line in normal mode, run selection in visual mode) lives there, so
it is created after the startup buffer's `FileType` has fired:
`nvim foo.lua` opens a buffer without these mappings (they appear only for
Lua buffers opened later). Same gap as fixed for the Python `<F29>` alias in
`docs/plans/2026-11-18-ctrl-f5-f29-alias.md`.

## Scope

- Move the Lua `FileType` autocmd from `lua/mappings.lua` to
  `lua/autocmds.lua`, which `init.lua` requires synchronously before files are
  opened. No behavior change other than the startup buffer now getting them.
  The block uses the `map` local from `mappings.lua`, so define
  `local map = vim.keymap.set` in `autocmds.lua` too.
- Move `local blink = require "util.blink"` with it (only used there;
  `util.blink` has no load-time dependencies).
- Update the mapping convention in `.github/copilot-instructions.md` and
  `skills/my-nvchad-config/SKILL.md`: file-type mappings go in `FileType`
  autocmds in `lua/autocmds.lua`, with the reason. Stage only that hunk of
  `copilot-instructions.md` (it has unrelated uncommitted user edits).
- Out of scope: the commented-out alternative `<leader>x` mapping stays in
  `mappings.lua`.

## Review

Code Architect: plan sound; flagged that the block relies on the `map` local
from `mappings.lua` (incorporated above) and asked validation to check for
startup errors (added below). Keypress-time-only use of `blink`, `source %`
and `:.lua` means no dependency on later-loaded state.

## Validation

- `stylua --check lua/autocmds.lua lua/mappings.lua`
- `nvim --headless t.lua` (file on the command line): no errors, and a deferred
  `maparg` probe shows `<F5>` (n) and `<F9>` (n, v) buffer-local with their descs.
- Same probe after `:e other.lua` to confirm later buffers still work.

## Results

Implemented as planned (also merged the Python `<F29>` autocmd under the shared
`map` local and a single explanatory comment in `autocmds.lua`; left a pointer
comment in `mappings.lua`). Validated via the Test selector agent:

- `stylua --check lua/autocmds.lua lua/mappings.lua` -> exit 0.
- `nvim --headless t.lua` + deferred `maparg` probe: `<F5>` n, `<F9>` n/v all
  buffer-local with their descs on the startup buffer and after `:e other.lua`;
  `v:errmsg` empty, no stderr.
- Python regression: `<F29>` rhs=`<C-F5>`, buffer-local.
- Calling the `<F5>` callback sources the file (`vim.g.f5_ran == 1`).
- Interactive keypresses not tested (headless only).

Documentation: updated the mapping convention in
`.github/copilot-instructions.md` and `skills/my-nvchad-config/SKILL.md`.
