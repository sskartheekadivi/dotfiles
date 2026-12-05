-- `main` branch API (the old `nvim-treesitter.configs` module no longer exists).
-- Compiling parsers needs the tree-sitter CLI + a C compiler; ./install provides both.
return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local langs = require("config.langs")
    local ok, ts = pcall(require, "nvim-treesitter")
    if ok and vim.fn.executable("tree-sitter") == 1 then
      ts.install(langs) -- async, skips parsers already installed
    end
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("ts_start", { clear = true }),
      callback = function(ev) pcall(vim.treesitter.start, ev.buf) end, -- no parser → no-op
    })
  end,
}
