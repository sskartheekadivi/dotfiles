# Zephyr: the west virtualenv + ZEPHYR_BASE. The Zephyr SDK itself is found by CMake in
# ~/zephyr-sdk-*, ~/.local/zephyr-sdk-* or /opt; set it explicitly only if you keep it in $SDK.
local ws=${ZEPHYR_WS:-~/code/zephyrproject}   # override in ~/.zshrc.local if elsewhere
[[ -r $ws/.venv/bin/activate ]] || { print -u2 "use: no west venv at $ws/.venv"; return 1 }
use_path "$ws/.venv/bin"
use_set VIRTUAL_ENV "$ws/.venv"
use_set ZEPHYR_BASE "$ws/zephyr"
local -a sdk=( $SDK/zephyr-sdk*(N/) )
(( $#sdk )) && use_set ZEPHYR_SDK_INSTALL_DIR ${${(On)sdk}[1]}
use_set ZEPHYR_TOOLCHAIN_VARIANT zephyr
