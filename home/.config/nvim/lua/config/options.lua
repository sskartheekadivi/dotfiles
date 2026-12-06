local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"
-- over ssh with no display: yank to the laptop's clipboard via OSC52 (paste stays in-nvim)
if (vim.env.SSH_TTY or vim.env.SSH_CONNECTION) and not (vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY) then
  local osc = require("vim.ui.clipboard.osc52")
  local function paste() return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") } end
  vim.g.clipboard = {
    name = "osc52",
    copy = { ["+"] = osc.copy("+"), ["*"] = osc.copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end
opt.termguicolors = true
opt.undofile = true
opt.updatetime = 250

-- Linux kernel style: hard tabs, width 8
opt.tabstop = 8
opt.shiftwidth = 8
opt.softtabstop = 8
opt.expandtab = false
opt.smartindent = true

-- Visual guides
opt.cursorline = true
opt.cursorcolumn = true
opt.colorcolumn = "80,100"

opt.splitbelow = true
opt.splitright = true
opt.scrolloff = 8
opt.signcolumn = "yes"

opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true

-- spell checking: on for prose and for comments/strings in code (treesitter marks those); <Space>z toggles it
opt.spelllang = "en_us"
opt.spelloptions = "camel"
opt.spellfile = vim.fn.stdpath("config") .. "/spell/en.utf-8.add"   -- zg adds a word here (tracked in git)
