-- Dark/light follows ~/.local/state/theme (written by the `theme` command).
-- A file watcher re-applies it in every running nvim, so no restart is needed.
local M = {}
local state = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/theme"

function M.mode()
  local f = io.open(state)
  if not f then return "dark" end
  local m = f:read("*l"); f:close()
  return m == "light" and "light" or "dark"
end

function M.apply()
  local mode = M.mode()
  vim.o.background = mode
  require("cyberdream").setup({ variant = mode == "light" and "light" or "default" })
  vim.cmd.colorscheme("cyberdream")
  if mode == "dark" then -- pure black, to match kitty + tmux
    local set = function(g, o) vim.api.nvim_set_hl(0, g, o) end
    set("Normal",       { bg = "#000000" })
    set("NormalNC",     { bg = "#000000" })
    set("NormalFloat",  { bg = "#000000" })
    set("CursorLine",   { bg = "#141414" })
    set("CursorColumn", { bg = "#141414" })
    set("ColorColumn",  { bg = "#0f0f0f" })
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
