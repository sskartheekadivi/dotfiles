-- Markdown: two previews.
--   <Space>mr  render in the buffer (works everywhere, incl. over ssh; raw text while you edit a line)
--   <Space>mp  live preview in the browser (over ssh: forward port 8686, open the printed URL)
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    keys = { { "<leader>mr", "<cmd>RenderMarkdown buf_toggle<CR>", ft = "markdown", desc = "Markdown: render in buffer" } },
    opts = {
      -- no Nerd Font required: plain unicode only
      heading  = { sign = false, icons = {} },
      code     = { sign = false, language_icon = false, border = "thin" },
      bullet   = { icons = { "●", "○", "◆", "◇" } },
      checkbox = { unchecked = { icon = "☐ " }, checked = { icon = "☑ " } },
      quote    = { icon = "▋" },
      link     = { image = "", email = "", hyperlink = "" },
    },
  },
  {
    "iamcco/markdown-preview.nvim",
    ft = "markdown",
    cmd = { "MarkdownPreview", "MarkdownPreviewToggle", "MarkdownPreviewStop" },
    keys = { { "<leader>mp", "<cmd>MarkdownPreviewToggle<CR>", ft = "markdown", desc = "Markdown: browser preview" } },
    build = function()
      -- prebuilt binary exists for x86_64 only; elsewhere build the node app
      if vim.uv.os_uname().machine == "x86_64" then
        require("lazy").load({ plugins = { "markdown-preview.nvim" } })   -- the installer is an autoload function
        vim.fn["mkdp#util#install_sync"]()
      elseif vim.fn.executable("npm") == 1 then
        vim.system({ "npm", "install" }, { cwd = vim.fn.stdpath("data") .. "/lazy/markdown-preview.nvim/app" }):wait()
      else
        vim.notify("markdown-preview: needs npm on this arch (in-buffer <Space>mr still works)", vim.log.levels.WARN)
      end
    end,
    init = function()
      vim.g.mkdp_auto_close = 0
      vim.g.mkdp_port = "8686"           -- fixed, so `ssh -L 8686:localhost:8686 host` works
      vim.g.mkdp_echo_preview_url = 1    -- print the URL (no browser over ssh)
    end,
  },
}
