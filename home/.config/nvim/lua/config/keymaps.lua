local map = vim.keymap.set

map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Save" })
map("n", "<leader>q", "<cmd>quit<CR>", { desc = "Quit window" })

-- keep the cursor centred while paging / searching
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")

-- window movement (tmux owns Alt-hjkl, so Ctrl is free here)
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })

-- re-indent selection without losing it
map("v", "<", "<gv")
map("v", ">", ">gv")

-- spell: <Space>z toggles it · ]s [s next/prev misspelling · z= suggestions · zg add word · zw mark wrong
map("n", "<leader>z", function()
  vim.wo.spell = not vim.wo.spell
  vim.notify("spell " .. (vim.wo.spell and "on" or "off"))
end, { desc = "Toggle spell check" })
