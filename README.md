# dotfiles

Debian 13 + Ubuntu 22.04. zsh · tmux · neovim. Tested from a clean box on both (`./test/run`).

```sh
git clone git@github.com:sskartheekadivi/dotfiles.git ~/dotfiles && ~/dotfiles/install
```

Re-run `./install` any time; it is idempotent. Steps: `packages` · `tools` · `link` · `nvim` · `kpv` (clones kernel_patch_verify into `~/tools`, pulls its docker image; run `patchcheck` in a kernel tree before sending patches).
On a desktop also run `./install gui` (kitty terminal; skipped by default so servers stay clean).
Existing files are moved to `~/.dotfiles-backup/<time>/`, never deleted.

## Forgot something?

| | |
|---|---|
| `keys` | fuzzy-search every keybinding I own |
| `keys nvim` / `tmux` / `shell` / `git` / `kernel` / `serial` | one sheet |
| nvim: `<Space>` + wait | which-key menu · `<Space>?` searches all keymaps |
| tmux: `prefix ?` | the cheatsheet in a popup (prefix = `Ctrl-a`) |

## Layout

Everything under `home/` is symlinked to the same path under `$HOME`. To add a dotfile, put it in `home/` and run `./install link`.

```
home/.zshrc .zshenv .gitconfig       shell, git
home/.config/{nvim,tmux,kitty,clangd,git}  editor, multiplexer, terminal
home/.local/bin/{keys,pj,theme,patchcheck,ser,gitpager,git-pd,git-ps,git-dft}   my commands
themes/*.palette                     all colours, one file per mode (edit + `theme apply`)
home/.config/use/*.sh                build environments for `use kernel|uboot|zephyr` (toolchains are looked up under $SDK = ~/sdk)
cheat/*.txt                          what `keys` shows — edit when you change a binding
templates/zshrc.local                → ~/.zshrc.local (per-machine: toolchains, nvm). Not in git.
```

Per-machine, untracked: `~/.zshrc.local`, `~/.gitconfig.local` (name/email; also `sendemail.*` for `git send-email`).

## How code navigation works

- nvim's cwd follows the git repo of the file you're in, so `<Space>f` / `<Space>/` always search *that* repo.
- `<Space>p` / `<Space>P` switch to any repo under `~/code` (set `PJ_ROOTS` to change), then find / grep.
- `gd` uses clangd; if it can't, it falls back to ctags. Tags are built in the background the first time you open a C file in a repo.
- In a built kernel tree, `compile_commands.json` is generated automatically. Other trees (U-Boot, Zephyr) rely on ctags, or put a `compile_commands.json` in the root.
- cscope (`<Space>c…`) answers "who calls this"; its index is built in the background into `.git/cscope.out`.
- tmux: `prefix f` / `pj` → one session per repo.

## Versions

nvim, tree-sitter CLI, zoxide, kitty, delta, difftastic are pinned at the top of `install` (apt is too old on 22.04). `b4` and `ruff` come from pipx. Plugin versions are locked in `lazy-lock.json`.
