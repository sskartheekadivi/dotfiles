local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

autocmd("TextYankPost", {
  group = augroup("highlight_yank", { clear = true }),
  callback = function() vim.hl.on_yank({ timeout = 200 }) end,
})

-- kernel mailing-list style: 75 columns, spellcheck
autocmd("FileType", {
  group = augroup("kernel_mail_settings", { clear = true }),
  pattern = { "mail", "gitcommit", "text" },
  callback = function()
    vim.opt_local.colorcolumn = "75"
    vim.opt_local.textwidth = 75
    vim.opt_local.spell = true
  end,
})

-- reopen files where you left off
autocmd("BufReadPost", {
  group = augroup("restore_cursor", { clear = true }),
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- spell on by default where it makes sense (code: only comments/strings are checked)
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("spell_on", { clear = true }),
  pattern = { "markdown", "text", "gitcommit", "mail", "rst", "c", "cpp", "python", "rust", "lua", "sh", "bash",
              "devicetree", "kconfig", "make", "yaml", "javascript", "html", "css" },
  callback = function() vim.wo.spell = true end,
})
