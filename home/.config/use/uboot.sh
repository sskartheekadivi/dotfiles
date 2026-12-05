# TI U-Boot + TF-A (ATF) + OP-TEE: needs BOTH compilers.
# All the spellings the different build systems expect are set:
#   CROSS_COMPILE_64 / CROSS_COMPILE_32   TI docs, U-Boot       CROSS_COMPILE64 / CROSS_COMPILE32  OP-TEE
#   CROSS_COMPILE                          TF-A and U-Boot (the 64-bit one)
# ARCH is deliberately UNSET: U-Boot picks it from the defconfig (a leftover ARCH=arm64 from a
# kernel shell breaks U-Boot builds).
local tc64 tc32
tc64=$(use_tc aarch64-none-linux-gnu) || return 1
tc32=$(use_tc arm-none-linux-gnueabihf) || return 1
use_path "$tc32/bin"
use_path "$tc64/bin"
use_set CROSS_COMPILE_64 "$tc64/bin/aarch64-none-linux-gnu-"
use_set CROSS_COMPILE_32 "$tc32/bin/arm-none-linux-gnueabihf-"
use_set CROSS_COMPILE64  "$CROSS_COMPILE_64"
use_set CROSS_COMPILE32  "$CROSS_COMPILE_32"
use_set CROSS_COMPILE    "$CROSS_COMPILE_64"
use_unset ARCH
