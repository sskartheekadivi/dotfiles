-- cscope: "who calls this / what does this call / who includes this" — ctags and clangd can't answer those on an unbuilt kernel tree.
-- Index lives in .git/cscope.out, built in the background (nav.lua). <Space>cb rebuilds it after a big pull.
return {
  "dhananjaylatkar/cscope_maps.nvim",
  cond = function() return vim.fn.executable("cscope") == 1 end,
  dependencies = { "ibhagwan/fzf-lua" },
  event = "VeryLazy",
  opts = {
    prefix = "<leader>c",
    skip_input_prompt = true,                -- use the word under the cursor
    cscope = {
      db_file = ".git/cscope.out",
      picker = "fzf-lua",
      skip_picker_for_single_result = true,
    },
  },
}
