-- Dark/light follows ~/.local/state/theme (written by the `theme` command), and all colours
-- come from themes/<mode>.palette (copied to ~/.local/state/theme-palette). A file watcher
-- re-applies it in every running nvim, so no restart is needed.
local M = {}
local state = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/theme"

local function read(path)
  local f = io.open(path)
  if not f then return nil end
  local t = f:read("*a"); f:close(); return t
end

function M.mode() return (read(state) or ""):match("light") and "light" or "dark" end

function M.palette()
  local p = {}
  for k, v in (read(state .. "-palette") or ""):gmatch("([%w_]+)=(#%x%x%x%x%x%x)") do p[k] = v end
  return p
end

function M.apply()
  local mode, P = M.mode(), M.palette()
  local variant = mode == "light" and "light" or "default"
  vim.o.background = mode
  local colors = {}
  if P.bg then -- palette present: override cyberdream's colours with ours
    colors[variant] = { bg = P.bg, bg_alt = P.bg_alt, bg_highlight = P.overlay, fg = P.fg, grey = P.muted,
      blue = P.blue, green = P.green, cyan = P.cyan, red = P.red, yellow = P.yellow,
      magenta = P.magenta, pink = P.pink, orange = P.orange, purple = P.purple }
  end
  require("cyberdream").setup({ variant = variant, colors = colors })
  vim.cmd.colorscheme("cyberdream")
  if P.bg then -- the guides must stay subtle: only a shade off the background
    local set = function(g, o) vim.api.nvim_set_hl(0, g, o) end
    set("CursorLine",   { bg = P.cursor_bg })
    set("CursorColumn", { bg = P.cursor_bg })
    set("ColorColumn",  { bg = P.colorcol_bg })
    set("Visual",       { bg = P.selection })
    set("NormalFloat",  { bg = P.bg_alt })
  end
end

function M.setup()
  M.apply()
  vim.keymap.set("n", "<leader>T", function() vim.system({ "theme", "toggle" }) end, { desc = "Toggle dark/light theme" })

  -- watch the directory (the file is replaced by rename, which a file-level watch would lose)
  local dir, name = vim.fs.dirname(state), vim.fs.basename(state)
  vim.fn.mkdir(dir, "p")
  local w, timer = vim.uv.new_fs_event(), vim.uv.new_timer()
  w:start(dir, {}, function(_, fname)
    if fname ~= name then return end
    timer:stop()
    timer:start(80, 0, vim.schedule_wrap(M.apply)) -- debounce
  end)
end

return M
