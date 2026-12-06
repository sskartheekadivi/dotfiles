-- Press <Space> and wait: shows everything you can press next. This is the "I forgot" fix.
return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    delay = 300,
    icons = { mappings = false },
    spec = { { "<leader>h", group = "git hunk" }, { "<leader>c", group = "cscope" }, { "<leader>m", group = "markdown" } },
  },
}
