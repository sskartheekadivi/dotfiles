return {
  "scottmckendry/cyberdream.nvim",
  lazy = false,
  priority = 1000,
  config = function()
    require("cyberdream").setup({})
    vim.cmd.colorscheme("cyberdream")

    local set = function(g, o) vim.api.nvim_set_hl(0, g, o) end
    set("Normal",       { bg = "#000000" }) -- absolute black, matches tmux
    set("NormalNC",     { bg = "#000000" })
    set("NormalFloat",  { bg = "#000000" })
    set("CursorLine",   { bg = "#141414" })
    set("CursorColumn", { bg = "#141414" })
    set("ColorColumn",  { bg = "#0f0f0f" })
  end,
}
