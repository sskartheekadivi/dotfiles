#!/bin/sh
# status bar: git branch of the active pane's directory (nothing outside a repo). No dirty check: too slow on the kernel tree.
b=$(git -C "$1" symbolic-ref --short -q HEAD 2>/dev/null || git -C "$1" rev-parse --short HEAD 2>/dev/null) || exit 0
[ -n "$b" ] && printf ' %s ' "$b"
