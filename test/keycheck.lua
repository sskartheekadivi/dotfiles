-- Reports normal-mode mappings where one lhs is a strict prefix of another
-- (nvim then waits `timeoutlen` before firing the shorter one), after LSP attach.
local leader = vim.g.mapleader
local seen = {}
local function collect(maps) for _, m in ipairs(maps) do
  local lhs = m.lhs:gsub("^ ", "<leader>"):gsub("^<Space>", "<leader>")
  seen[lhs] = m.desc or m.rhs or "?" end end
collect(vim.api.nvim_get_keymap("n")); collect(vim.api.nvim_buf_get_keymap(0, "n"))
local keys = vim.tbl_keys(seen); table.sort(keys)
local bad = 0
for _, a in ipairs(keys) do for _, b in ipairs(keys) do
  if a ~= b and #a < #b and b:sub(1, #a) == a and not a:match("^<Plug>") and not b:match("^<Plug>") and a ~= "<leader>" then
    print(("PREFIX  %-14s (%s)  shadows  %-14s (%s)"):format(a, tostring(seen[a]):sub(1,28), b, tostring(seen[b]):sub(1,28))); bad = bad + 1
  end end end
print("collisions: " .. bad)
