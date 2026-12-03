-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

local opt = vim.opt
local g = vim.g

opt.colorcolumn = "80"
opt.completeopt = "menuone,noselect"
opt.conceallevel = 2
opt.cursorcolumn = true
opt.formatoptions:remove("t")
opt.isfname:append("@-@")
opt.laststatus = 3
opt.list = true
opt.listchars = "tab:»\\ ,extends:›,precedes:‹,nbsp:·,trail:·"
opt.number = true -- absolute number on the cursor line
opt.relativenumber = true -- relative distances on the other lines
opt.scrolloff = 7
opt.shiftwidth = 0
opt.softtabstop = 2
opt.spelllang = { "en,es" }
opt.swapfile = false
opt.tabstop = 2
opt.textwidth = 100
opt.undodir = os.getenv("HOME") .. "/.nvim/undodir"

-- folding
opt.foldenable = true
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.require'lazyvim.util'.treesitter.foldexpr()"

-- browser
-- g.mkdp_browser = "safari"
-- g.mkdp_browser = "google-chrome"
g.mkdp_browser = "firefox"

-- python: use basedpyright (stricter checks, inlay hints) instead of pyright
-- https://www.lazyvim.org/extras/lang/python
g.lazyvim_python_lsp = "basedpyright"
