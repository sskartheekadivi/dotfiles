# Read by every zsh (interactive or not). Keep it tiny: PATH + EDITOR only.
typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/.cargo/bin" $path)
export EDITOR=nvim VISUAL=nvim
export LESS='-FRX'
