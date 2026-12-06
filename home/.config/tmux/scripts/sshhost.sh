#!/bin/sh
# status bar: "user@host" if the attached tmux client came in over ssh (so you know which box you're on). $1 = client pid.
[ -r "/proc/$1/environ" ] || exit 0
tr '\0' '\n' < "/proc/$1/environ" 2>/dev/null | grep -q '^SSH_CONNECTION=' && printf ' %s@%s ' "$(id -un)" "$(hostname -s)"
exit 0
