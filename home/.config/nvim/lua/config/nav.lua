-- Code navigation glue. Goal: never have to remember a setup step.
--   * cwd follows the git repo of the current file
--   * C files in a built kernel tree get compile_commands.json automatically (for clangd)
--   * every repo gets a ctags file in the background (for when clangd can't help)
--   * gd = clangd if attached, else ctags
local M = {}
local uv = vim.uv

local function notify(msg) vim.notify(msg, vim.log.levels.INFO, { title = "nav" }) end
local function exists(p) return uv.fs_stat(p) ~= nil end

-- ── projects ──────────────────────────────────────────────────────────────────
function M.pick_project(then_fn)
  local roots = vim.env.PJ_ROOTS or vim.fn.expand("~/code")
  local cmd = ("find %s -maxdepth 3 -name .git -prune -printf '%%h\\n' 2>/dev/null | sort"):format(roots)
  require("fzf-lua").fzf_exec(cmd, {
    prompt = "project> ",
    actions = { default = function(sel)
      if not sel[1] then return end
      vim.cmd.tcd(vim.fn.fnameescape(sel[1]))
      then_fn({ cwd = sel[1] })
    end },
  })
end

-- ── cwd follows the repo ──────────────────────────────────────────────────────
vim.api.nvim_create_autocmd("BufEnter", {
  group = vim.api.nvim_create_augroup("nav_root", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" or vim.api.nvim_buf_get_name(ev.buf) == "" then return end
    local root = vim.fs.root(ev.buf, { ".git" })
    if root and root ~= vim.fn.getcwd() then pcall(vim.cmd.tcd, vim.fn.fnameescape(root)) end
  end,
})

-- ── background jobs (async, never block the UI) ───────────────────────────────
local started = {} -- once per repo per session
local function run(cmd, cwd, done)
  vim.system(cmd, { cwd = cwd }, vim.schedule_wrap(function(r) done(r.code == 0) end))
end

function M.build_cscope(root, quiet)
  local cmd = "git ls-files -- '*.[chS]' > .git/cscope.files"
    .. " && nice cscope -bqk -i .git/cscope.files -f .git/cscope.out"
  if not quiet then notify("cscope index building in the background …") end
  run({ "sh", "-c", cmd }, root, function(ok)
    if ok then notify("cscope ready for " .. vim.fs.basename(root)) else notify("cscope build failed") end
  end)
end

local function setup_repo(root)
  if started[root] then return end
  started[root] = true

  -- 1. ctags → <root>/.git/tags  (works on any tree, even unbuilt)
  if vim.fn.executable("ctags") == 1 and not exists(root .. "/.git/tags") then
    run({ "ctags", "-R", "--exclude=.git", "--exclude=Documentation", "--exclude=*.dts*",
          "--languages=C,C++,Python,Rust,Sh,Make", "-f", ".git/tags", "." }, root, function(ok)
      if ok then notify("tags ready for " .. vim.fs.basename(root)) end
    end)
  end

  -- 1b. cscope index → <root>/.git/cscope.out (callers/callees/includers; also fine on an unbuilt tree)
  if vim.fn.executable("cscope") == 1 and not exists(root .. "/.git/cscope.out") then M.build_cscope(root) end

  -- 2. kernel tree that has been built, but no compile_commands.json → generate it
  local gen = root .. "/scripts/clang-tools/gen_compile_commands.py"
  if exists(gen) and not exists(root .. "/compile_commands.json") then
    if vim.fn.glob(root .. "/vmlinux.o") ~= "" or vim.fn.glob(root .. "/.config") ~= "" then
      notify("generating compile_commands.json …")
      run({ "python3", gen }, root, function(ok)
        if ok then notify("compile_commands.json ready — :LspRestart") end
      end)
    end
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("nav_setup", { clear = true }),
  pattern = { "c", "cpp" },
  callback = function(ev)
    local root = vim.fs.root(ev.buf, { ".git" })
    if root then setup_repo(root) end
  end,
})

-- ── tags file location (inside .git so it never shows in git status) ──────────
vim.opt.tags = "./.git/tags;,.git/tags,./tags;,tags"

-- ── gd: LSP first, tags second ────────────────────────────────────────────────
vim.keymap.set("n", "gd", function()
  if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/definition" }) > 0 then
    vim.lsp.buf.definition()
  else
    local ok, err = pcall(vim.cmd, "tjump " .. vim.fn.expand("<cword>"))
    if not ok then vim.notify(err:gsub("^Vim.-:", ""), vim.log.levels.WARN) end
  end
end, { desc = "Go to definition (LSP → tags)" })

-- <Space>cb: rebuild cscope + ctags for this repo (after a big pull / rebase)
vim.keymap.set("n", "<leader>cb", function()
  local root = vim.fs.root(0, { ".git" })
  if not root then return notify("not in a git repo") end
  if vim.fn.executable("ctags") == 1 then
    run({ "ctags", "-R", "--exclude=.git", "--exclude=Documentation", "--exclude=*.dts*",
          "--languages=C,C++,Python,Rust,Sh,Make", "-f", ".git/tags", "." }, root, function() notify("tags rebuilt") end)
  end
  if vim.fn.executable("cscope") == 1 then M.build_cscope(root) end
end, { desc = "Rebuild cscope + ctags index" })

return M
