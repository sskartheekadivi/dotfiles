-- One plugin instead of five: pairs, surround, statusline, trailing-space.
return {
  "echasnovski/mini.nvim",
  version = false,
  config = function()
    require("mini.pairs").setup()
    require("mini.surround").setup()
    require("mini.trailspace").setup()
    require("mini.statusline").setup({ use_icons = false })
    vim.keymap.set("n", "<leader>cw", function() require("mini.trailspace").trim() end, { desc = "Trim trailing whitespace" })
  end,
}
