# Linux kernel for 32-bit ARM (rare).
local tc; tc=$(use_tc arm-none-linux-gnueabihf) || return 1
use_path "$tc/bin"
use_set ARCH arm
use_set CROSS_COMPILE "$tc/bin/arm-none-linux-gnueabihf-"
