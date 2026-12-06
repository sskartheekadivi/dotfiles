#!/usr/bin/env bash
# Assertions run inside the container after ./install.
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"
fail=0
check() { if ( eval "$2" ) >/tmp/out 2>&1; then printf 'PASS  %s\n' "$1"; else printf 'FAIL  %s\n' "$1"; sed 's/^/        /' /tmp/out | head -15; fail=1; fi; }

. /etc/os-release; echo "== $PRETTY_NAME  tmux=$(tmux -V)  zsh=$(zsh --version | cut -d' ' -f2)  fzf=$(fzf --version | cut -d' ' -f1)"

check "nvim >= 0.11"             'nvim --version | head -1 | grep -E "v0\.(1[1-9]|[2-9][0-9])"'
check "zsh starts clean"         'out=$(script -qec "zsh -ic exit" /dev/null 2>&1); [ -z "$out" ] || { echo "$out"; false; }'
check "zsh: fd/bat/zoxide/fzf"   'script -qec "zsh -ic \"command -v fd bat zoxide fzf\"" /dev/null | wc -l | grep -q 4'
check "zsh: fzf ctrl-r bound"    'script -qec "zsh -ic bindkey" /dev/null | grep -q fzf'
check "zsh: autosuggest+syntax"  'script -qec "zsh -ic \"(( \\$+functions[_zsh_autosuggest_start] )) && (( \\$+functions[_zsh_highlight] ))\"" /dev/null'
check "tmux conf loads"          'tmux -L t -f ~/.config/tmux/tmux.conf new-session -d && tmux -L t show -g prefix | grep -q C-a; r=$?; tmux -L t kill-server; exit $r'
check "git identity + aliases"   'git config user.email | grep -q example && git config alias.lg'
check "keys works"               'keys tmux | grep -q Alt-v'
check "nvim starts, no errors"   'out=$(nvim --headless +"lua print(vim.g.colors_name)" +qa 2>&1); echo "$out"; echo "$out" | grep -q cyberdream'
check "nvim: C parser installed" 'nvim --headless +"lua assert(#vim.api.nvim_get_runtime_file(\"parser/c.so\", true) > 0)" +qa'
check "nvim: cpp parser (built)" 'nvim --headless +"lua assert(#vim.api.nvim_get_runtime_file(\"parser/cpp.so\", true) > 0)" +qa'
check "nvim: treesitter active"  'printf "int main(void){return 0;}\n" > /tmp/t.c; nvim --headless /tmp/t.c +"lua vim.wait(500); assert(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()])" +qa'
check "nvim: clangd registered"  'nvim --headless /tmp/t.c +"lua vim.wait(1500); assert(#vim.lsp.get_clients()>0, \"no lsp client\")" +qa'
check "theme: tmux flips live"   'tmux new-session -d; theme dark >/dev/null; a=$(tmux show -g status-style); theme light >/dev/null; b=$(tmux show -g status-style); tmux kill-server; theme dark >/dev/null; [ "$a" != "$b" ] && echo "$b" | grep -q e3e0d9'
check "theme: nvim flips live"   'theme light >/dev/null; nvim --headless +"lua assert(vim.o.background==\"light\"); vim.system({\"theme\",\"dark\"}):wait(); vim.wait(2000, function() return vim.o.background==\"dark\" end); assert(vim.o.background==\"dark\")" +qa'
check "theme: zsh still clean"   'theme light >/dev/null; out=$(script -qec "zsh -ic exit" /dev/null 2>&1); theme dark >/dev/null; [ -z "$out" ]'
check "use: kernel/uboot/zephyr envs" 'zsh ~/dotfiles/test/use.zsh ~/dotfiles 2>&1 | tee /tmp/use.out | grep -q FAIL && { grep FAIL /tmp/use.out; false; } || [ "$(grep -c PASS /tmp/use.out)" -ge 15 ]'
check "kpv: cloned, linked, patchcheck runs" '[ -x ~/tools/kernel_patch_verify/kpv ] && command -v kpv kps kernel_patch_verify >/dev/null && patchcheck --help | grep -q "last commit"'
check "tools: tig cscope delta difft" 'command -v tig cscope delta difft >/dev/null'
check "git: delta pager, pd/ps/dft"   'd=$(mktemp -d); cd $d; git init -q; printf "int a;\n" > a.c; git add .; git -c user.email=a@b -c user.name=n commit -qm i; echo "int b;" >> a.c; git diff | grep -q "a.c"; git pd | grep -q "^+int b;"; git dft | grep -q "int b"; git ps | grep -q "^commit"'
check "tig config parses"             'script -qec "tig --version" /dev/null | grep -q tig; printf "q" | script -qec "TERM=xterm tig status" /dev/null 2>&1 | grep -qi "error in"; [ $? -ne 0 ]'
check "prompt: renders clean, shows [env]" 'zsh -ic "_use_prompt; a=\$(print -rP -- \"\$PROMPT\"); [[ \$a != *\"[]\"* && \$a != *\"}\"* ]] || exit 1; _use_name=kernel; _use_prompt; [[ \$(print -rP -- \"\$PROMPT\") == *\"[kernel]\"* ]]" 2>/dev/null'
check "prompt: command duration"      'zsh -ic "_cmd_start; sleep 2.2; _cmd_done; [[ \$_cmd_took == 2s ]]" 2>/dev/null'
check "ser: daemon, attach, unplug/replug" 'python3 ~/dotfiles/test/ser_test.py | tee /tmp/ser.out | grep -q "ALL PASSED" || { grep FAIL /tmp/ser.out; false; }'
check "tmux: sysstat (cpu/mem/net)"   'rm -f ${XDG_RUNTIME_DIR:-/tmp}/tmux-sysstat-$UID; ~/.config/tmux/scripts/sysstat.sh 160 m y r | grep -q "cpu .*mem " && [ -z "$(~/.config/tmux/scripts/sysstat.sh 80 m y r)" ]'
check "tmux: status bar scripts"      'cd ~/dotfiles && ~/.config/tmux/scripts/gitbranch.sh ~/dotfiles | grep -q . && [ -z "$(~/.config/tmux/scripts/gitbranch.sh /)" ]'
check "nvim: spell on in C files"  'printf "int main(void){return 0;}\n" > /tmp/s.c; nvim --headless /tmp/s.c +"lua assert(vim.wo.spell)" +qa'
check "nvim: markdown + cscope load"  'printf "# T\n" > /tmp/m.md; nvim --headless /tmp/m.md +"lua require(\"lazy\").load({plugins={\"render-markdown.nvim\",\"markdown-preview.nvim\",\"cscope_maps.nvim\"}}); assert(vim.fn.exists(\":RenderMarkdown\")==2 and vim.fn.exists(\":Cscope\")==2)" +qa'
if command -v kitty >/dev/null; then
  cat > /tmp/kchk.py <<'PY'
import sys
from kitty.config import load_config
o = load_config(sys.argv[1]); assert o.term == "xterm-256color" and o.scrollback_lines == 10000
PY
  check "kitty.conf parses"      'kitty +runpy "exec(open(\"/tmp/kchk.py\").read())" ~/.config/kitty/kitty.conf'
fi
exit $fail
