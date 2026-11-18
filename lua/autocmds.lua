require "nvchad.autocmds"
local blink = require "util.blink"

local map = vim.keymap.set

-- File-type mappings live here rather than in mappings.lua: init.lua loads mappings.lua via vim.schedule,
-- after the startup buffer's FileType event, so `nvim foo.lua` would miss them.

-- Lua: run file / line / selection with Neovim's Lua interpreter
vim.api.nvim_create_autocmd("FileType", {
  pattern = "lua",
  callback = function(args)
    local buf = args.buf or nil
    if not buf then
      vim.notify("Buffer not found for lua key mappings", vim.log.levels.ERROR)
      return
    end
    map("n", "<F5>", function()
      blink.entire_file(80)
      vim.cmd "source %"
    end, { buffer = buf, noremap = true, desc = "Run lua file with Neovim's lua interpreter" })
    map("n", "<F9>", function()
      blink.current_line(80)
      vim.cmd ".lua"
    end, { buffer = buf, noremap = true, desc = "Run current line in lua file with Neovim's lua interpreter" })
    map("v", "<F9>", function()
      local start_pos = vim.fn.getpos "v"
      local end_pos = vim.fn.getpos "."
      -- Ensure start is before end
      if start_pos[2] > end_pos[2] or (start_pos[2] == end_pos[2] and start_pos[3] > end_pos[3]) then
        start_pos, end_pos = end_pos, start_pos
      end
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
      blink.selection(80, start_pos[2] - 1, end_pos[2], nil, nil)
      vim.cmd(string.format("%d,%dlua", start_pos[2], end_pos[2]))
    end, { buffer = buf, noremap = true, desc = "Run selected lines in lua file with Neovim's lua interpreter" })
  end,
})

-- Python: terminals such as Alacritty report Ctrl+F5 as <F29>; alias it to togglepy's <C-F5> rerun mapping.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function(args)
    map({ "n", "i", "v" }, "<F29>", "<C-F5>", { buffer = args.buf, remap = true, desc = "ReRun (Ctrl+F5)" })
  end,
})
