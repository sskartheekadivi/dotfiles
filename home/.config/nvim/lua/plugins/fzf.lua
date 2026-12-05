-- Fuzzy everything. Root-aware: cwd follows the git repo of the file you're in (see config/nav.lua),
-- so "find"/"grep" always search the repo you're looking at, even after jumping across repos.
return {
  "ibhagwan/fzf-lua",
  config = function()
    local fzf, nav = require("fzf-lua"), require("config.nav")
    fzf.setup({ "default-title", defaults = { file_icons = false, git_icons = false } })

    local map = vim.keymap.set
    map("n", "<leader>f", fzf.files,            { desc = "Find file (this repo)" })
    map("n", "<leader>/", fzf.live_grep,        { desc = "Grep (this repo)" })
    map("n", "<leader>*", fzf.grep_cword,       { desc = "Grep word under cursor" })
    map("n", "<leader>b", fzf.buffers,          { desc = "Buffers" })
    map("n", "<leader>r", fzf.oldfiles,         { desc = "Recent files (all repos)" })
    map("n", "<leader>s", fzf.lsp_document_symbols,       { desc = "Symbols in file" })
    map("n", "<leader>S", fzf.lsp_live_workspace_symbols, { desc = "Symbols in repo" })
    map("n", "<leader>t", fzf.tags,             { desc = "Tags (ctags)" })
    map("n", "<leader>p", function() nav.pick_project(fzf.files) end,     { desc = "Switch project → find file" })
    map("n", "<leader>P", function() nav.pick_project(fzf.live_grep) end, { desc = "Switch project → grep" })
    map("n", "<leader>?", fzf.keymaps,          { desc = "Search all keymaps" })
  end,
}
