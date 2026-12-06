#!/usr/bin/env bash
# Local copy via xclip/wl-copy. Over SSH (no display) do nothing: tmux's set-clipboard
# already sends the text to your laptop's clipboard with OSC52.
if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
    wl-copy
elif [ -n "${DISPLAY:-}" ] && command -v xclip >/dev/null 2>&1; then
    xclip -in -selection clipboard
else
    cat >/dev/null
fi
