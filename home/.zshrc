# ~/.zshrc — plain zsh, no framework. Per-machine stuff goes in ~/.zshrc.local.
# Cheatsheet: run `keys shell`

# ── options ───────────────────────────────────────────────────────────────────
setopt autocd interactive_comments prompt_subst no_beep
setopt hist_ignore_all_dups hist_ignore_space share_history extended_history
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000

# ── completion ────────────────────────────────────────────────────────────────
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}

# ── keys ──────────────────────────────────────────────────────────────────────
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
# Inside tmux, arrows/Home/End send different escape codes (application mode) than
# outside it, so bind both forms.
for k in '^[[A' '^[OA'; do bindkey $k up-line-or-beginning-search; done     # ↑ : history matching what you typed
for k in '^[[B' '^[OB'; do bindkey $k down-line-or-beginning-search; done
for k in '^[[H' '^[OH' '^[[1~'; do bindkey $k beginning-of-line; done
for k in '^[[F' '^[OF' '^[[4~'; do bindkey $k end-of-line; done
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word '^[[1;5D' backward-word                     # Ctrl-← / Ctrl-→

# ── prompt: dir, git branch (no dirty check: too slow on the kernel tree), ❯ ──
autoload -Uz vcs_info
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' formats ' %F{magenta}%b%f'
_host=''; [[ -n $SSH_CONNECTION ]] && _host='%F{yellow}%n@%m%f '
PROMPT='${_host}${_use_p}%F{blue}%~%f${vcs_info_msg_0_} %(?.%F{green}.%F{red})❯%f '

# right side: how long the last command took (only if ≥ 2s) and when the prompt was drawn
[[ $COLORTERM == (truecolor|24bit) ]] || zmodload zsh/nearcolor 2>/dev/null   # hex colours on non-truecolor terms
zmodload zsh/datetime
autoload -Uz add-zsh-hook
_m=$(sed -n 's/^muted=//p' ~/.local/state/theme-palette 2>/dev/null)
_cmd_start() { _cmd_t0=$EPOCHREALTIME }
_cmd_done() {
  _cmd_took=''
  [[ -n $_cmd_t0 ]] || return
  local -i s=$(( EPOCHREALTIME - _cmd_t0 )); _cmd_t0=''
  (( s >= 2 )) || return
  (( s >= 3600 )) && _cmd_took+="$((s/3600))h "
  (( s >= 60 ))   && _cmd_took+="$((s%3600/60))m "
  _cmd_took+="$((s%60))s"
}
add-zsh-hook preexec _cmd_start
add-zsh-hook precmd  _cmd_done
add-zsh-hook precmd  vcs_info
_use_prompt() { _use_p=${_use_name:+"%F{cyan}[$_use_name]%f "}; }   # (a `}` inside %F{..} would end a ${..:+..} early)
add-zsh-hook precmd  _use_prompt
RPROMPT='%F{${_m:-#7b8496}}${_cmd_took:+took $_cmd_took · }%*%f'

# ── fzf: Ctrl-R history, Ctrl-T files, Alt-C cd ───────────────────────────────
if (( $+commands[fzf] )); then
  if fzf --zsh >/dev/null 2>&1; then
    source <(fzf --zsh)                                   # fzf >= 0.48 (Debian 13)
  else
    for d in /usr/share/doc/fzf/examples /usr/share/fzf; do   # older (Ubuntu 22.04)
      [[ -r $d/key-bindings.zsh ]] && source $d/key-bindings.zsh
      [[ -r $d/completion.zsh   ]] && source $d/completion.zsh
    done
  fi
  # Alt-c is taken by tmux (new window) → fuzzy-cd on Ctrl-g instead
  (( $+widgets[fzf-cd-widget] )) && bindkey '^g' fzf-cd-widget
  # light terminal? tell fzf (read at shell start; `theme` flips it for new shells)
  [[ $(<~/.local/state/theme 2>/dev/null) == light ]] && _fzfc='--color=light' || _fzfc='--color=dark'
  export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border $_fzfc"
  (( $+commands[fd] )) && export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git' \
                          FZF_CTRL_T_COMMAND='fd --hidden --exclude .git'
fi

# ── zoxide: `z foo` jumps to the dir you use most matching foo ────────────────
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# ── aliases & functions ───────────────────────────────────────────────────────
alias ls='ls --color=auto' ll='ls -lh' la='ls -lAh'
alias grep='grep --color=auto'
(( $+commands[bat] )) && alias cat=bat   # pages long files like less; `cat -p` = plain, no pager/decorations; `\cat` = the real cat
alias ..='cd ..' ...='cd ../..'
alias v=nvim g=git
alias nvimdiff='nvim -d'
alias myip='curl -s https://ipecho.net/plain; echo'

t()     { tmux new-session -A -s "${1:-main}"; }   # attach-or-create session
mkcd()  { mkdir -p -- "$1" && cd -- "$1"; }
fe()    { local f; f=$(fzf --preview 'bat --color=always --line-range :200 {} 2>/dev/null || head -200 {}') && ${EDITOR:-nvim} "$f"; }   # fuzzy-open file
fcd()   { local d; d=$(fd --type d 2>/dev/null | fzf) && cd "$d"; }   # fuzzy cd

# ── build environments: `use kernel|uboot|zephyr|off` ───────────────────────────
[[ -r ~/.config/zsh/use.zsh ]] && source ~/.config/zsh/use.zsh

# ── plugins (installed by apt; paths are the same on Debian & Ubuntu) ─────────
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=${_m:-#7b8496}"   # the palette's muted colour (new shells)
export BAT_THEME=ansi                          # bat uses the terminal palette → follows the theme
for f in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh; do
  [[ -r $f ]] && source $f
done
# must be last
for f in /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  [[ -r $f ]] && source $f
done

# ── machine-specific (toolchains, work paths, nvm …) — not in git ─────────────
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
