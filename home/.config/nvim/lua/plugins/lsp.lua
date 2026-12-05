-- Language servers are enabled only if installed, so this file works on any machine.
-- clangd is named clangd-14 on Ubuntu 22.04, plain clangd on Debian 13.
local function exe(...)
  for _, n in ipairs({ ... }) do if vim.fn.executable(n) == 1 then return n end end
end

return {
  "neovim/nvim-lspconfig",
  lazy = false,
  config = function()
    vim.diagnostic.config({ virtual_text = false, signs = false, underline = false, update_in_insert = false })

    local clangd = exe("clangd", "clangd-19", "clangd-18", "clangd-17", "clangd-16", "clangd-15", "clangd-14")
    if clangd then
      vim.lsp.config("clangd", { cmd = { clangd, "--background-index", "--query-driver=**/*gcc*",
        "--header-insertion=never", "--completion-style=detailed" } })
      vim.lsp.enable("clangd")
    end
    if exe("ruff") then vim.lsp.enable("ruff") end                    -- python lint/format
    if exe("rust-analyzer") then vim.lsp.enable("rust_analyzer") end  -- rustup component add rust-analyzer

    vim.api.nvim_create_autocmd("LspAttach", {
      group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
      callback = function(ev)
        local function map(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc }) end
        map("gD", vim.lsp.buf.declaration, "Declaration")
        map("gi", vim.lsp.buf.implementation, "Implementation")
        map("gr", "<cmd>FzfLua lsp_references<CR>", "References")
        map("K", vim.lsp.buf.hover, "Hover docs")
        map("<leader>rn", vim.lsp.buf.rename, "Rename")
        map("<leader>ca", vim.lsp.buf.code_action, "Code action")
        map("<leader>e", vim.diagnostic.open_float, "Line diagnostics")
        map("]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
        map("[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Prev diagnostic")
      end,
    })
  end,
}
