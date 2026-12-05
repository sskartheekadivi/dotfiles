# Linux kernel for ARM64 (your default). `make` now cross-compiles without any extra arguments.
local tc; tc=$(use_tc aarch64-none-linux-gnu) || return 1
use_path "$tc/bin"
use_set ARCH arm64
use_set CROSS_COMPILE "$tc/bin/aarch64-none-linux-gnu-"
