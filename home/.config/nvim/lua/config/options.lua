local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"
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
