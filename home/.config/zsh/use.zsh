# `use <env>` — set up one build environment in THIS shell only; `use off` undoes it completely.
#   use            pick one with fzf          use kernel   ARM64 kernel builds
#   use uboot      TI u-boot + ATF + OP-TEE   use zephyr   west / Zephyr
#   use show       what's active              use off      back to a clean shell
# Env files live in ~/.config/use/<name>.sh (dotfiles: home/.config/use/). They call:
#   use_set VAR value    export a variable (old value is remembered)
#   use_unset VAR        make sure a variable is NOT set
#   use_path DIR         put DIR first on PATH
#   use_tc <triple>      newest Arm GNU toolchain dir for that triple, searched under $SDK
# Nothing here persists: a new shell/tmux pane starts clean.

# Where downloaded toolchains/SDKs live. Override in ~/.zshrc.local if you like.
: ${SDK:=~/sdk}

typeset -gA _use_saved          # VAR -> value before `use` touched it (or the marker)
typeset -g  _use_name _use_path0
typeset -gr _use_unset_marker=$'\001unset\001'

_use_remember() {   # save VAR's current value (or "was unset") once, before the first change
  local k=$1
  [[ -n ${_use_saved[$k]+x} ]] && return
  if (( ${+parameters[$k]} )); then _use_saved[$k]=${(P)k}; else _use_saved[$k]=$_use_unset_marker; fi
}
use_set()   { _use_remember $1; export "$1=$2"; }
use_unset() { _use_remember $1; unset $1; }
use_path()  { [[ -n $_use_path0 ]] || _use_path0=$PATH; path=("$1" $path); }
use_tc() {
  local -a m=( $SDK/arm-gnu-toolchain-*-$1(N/) $SDK/arm-gnu/*/$1(N/) )
  (( $#m )) || { print -u2 "use: no $1 toolchain under $SDK (download Arm GNU toolchain there)"; return 1 }
  print -r -- ${${(On)m}[1]}
}

_use_sync() {   # tell the tmux status bar which env this pane has
  [[ -n $TMUX && -n $TMUX_PANE ]] && command tmux set -pq -t "$TMUX_PANE" @use "$_use_name" \; refresh-client -S 2>/dev/null
  return 0
}

_use_reset() {
  local k
  for k in ${(k)_use_saved}; do
    if [[ ${_use_saved[$k]} == $_use_unset_marker ]]; then unset $k; else export "$k=${_use_saved[$k]}"; fi
  done
  _use_saved=()
  [[ -n $_use_path0 ]] && PATH=$_use_path0
  _use_path0='' _use_name=''
  _use_sync
}

_use_show() {
  if [[ -z $_use_name ]]; then print "use: nothing active"; return; fi
  local k; print -P "%F{cyan}use: $_use_name%f"
  for k in ${(ko)_use_saved}; do print "  $k=${(P)k:-<unset>}"; done
  [[ -n $_use_path0 ]] && print "  PATH += ${path[1]}${path[2]:+ …}"
}

use() {
  local dir=${USE_DIR:-~/.config/use} name=${1:-}
  local -a envs=( $dir/*.sh(N:t:r) )
  if [[ -z $name ]]; then
    (( $+commands[fzf] )) || { print "envs: off ${envs}"; return 1 }
    name=$(print -l off show $envs | fzf --prompt='use> ' --height 30% --reverse) || return
  fi
  case $name in
    show) _use_show; return ;;
    off)  _use_reset; return ;;
  esac
  [[ -r $dir/$name.sh ]] || { print -u2 "use: no env '$name'. have: off show ${envs}"; return 1 }
  _use_reset                    # never stack two environments
  _use_name=$name
  if ! source $dir/$name.sh; then _use_reset; return 1; fi
  _use_sync
  _use_show
}

_use() { local -a e=( off show ${USE_DIR:-~/.config/use}/*.sh(N:t:r) ); _describe env e }
(( $+functions[compdef] )) && compdef _use use
