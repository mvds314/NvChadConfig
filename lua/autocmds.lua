require "nvchad.autocmds"

-- Terminals such as Alacritty report Ctrl+F5 as <F29>; alias it to togglepy's <C-F5> rerun mapping.
-- Defined here rather than in mappings.lua, which loads after startup and would miss the first buffer.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function(args)
    vim.keymap.set({ "n", "i", "v" }, "<F29>", "<C-F5>", { buffer = args.buf, remap = true, desc = "ReRun (Ctrl+F5)" })
  end,
})
