# test/use.zsh <repo> [real]   — logic test for `use`. Default: fake toolchains in a temp SDK.
repo=$1
unset ${(k)parameters[(I)CROSS_COMPILE*]} ARCH 2>/dev/null   # start from a clean environment
if [[ $2 != real ]]; then
  SDK=$(mktemp -d)
  for t in aarch64-none-linux-gnu arm-none-linux-gnueabihf; do
    d=$SDK/arm-gnu-toolchain-15.2.rel1-x86_64-$t/bin; mkdir -p $d
    printf '#!/bin/sh\necho stub-gcc\n' > $d/$t-gcc; chmod +x $d/$t-gcc
  done
else SDK=$HOME/tools; fi
SDKBAK=$SDK
source $repo/home/.config/zsh/use.zsh
tmpcfg=$(mktemp -d); mkdir -p $tmpcfg/.config; ln -s $repo/home/.config/use $tmpcfg/.config/use; HOME=$tmpcfg
fail=0; t() { if eval "$2"; then print "PASS  $1"; else print "FAIL  $1  [$2]"; fail=1; fi }
export ARCH=riscv CROSS_COMPILE=old-; p0=$PATH
t "kernel: arm64 + abs prefix"  'use kernel >/dev/null; [[ $ARCH == arm64 && $CROSS_COMPILE == */aarch64-none-linux-gnu- ]]'
t "kernel: compiler runs"       '${CROSS_COMPILE}gcc --version >/dev/null 2>&1'
t "kernel: prompt name set"     '[[ $_use_name == kernel ]]'
t "uboot: both toolchains"      'use uboot >/dev/null; [[ $CROSS_COMPILE_64 == */aarch64-none-linux-gnu- && $CROSS_COMPILE_32 == */arm-none-linux-gnueabihf- ]]'
t "uboot: OP-TEE spellings"     '[[ $CROSS_COMPILE64 == $CROSS_COMPILE_64 && $CROSS_COMPILE32 == $CROSS_COMPILE_32 && $CROSS_COMPILE == $CROSS_COMPILE_64 ]]'
t "uboot: ARCH is UNSET"        '[[ -z ${ARCH+x} ]]'
t "uboot: both gccs runnable"   '${CROSS_COMPILE_64}gcc --version >/dev/null 2>&1 && ${CROSS_COMPILE_32}gcc --version >/dev/null 2>&1'
t "switch kernel→uboot leaves no stale state"  'use kernel >/dev/null; use uboot >/dev/null; [[ -z ${ARCH+x} && $_use_name == uboot ]]'
t "off: restores ARCH/CROSS_COMPILE"  'use off; [[ $ARCH == riscv && $CROSS_COMPILE == old- ]]'
t "off: unsets what was unset"  '[[ -z ${CROSS_COMPILE_64+x} && -z ${CROSS_COMPILE32+x} ]]'
t "off: PATH identical"         '[[ $PATH == $p0 ]]'
t "off: name cleared"           '[[ -z $_use_name ]]'
t "unknown env: error, clean"   '! use bogus 2>/dev/null; [[ -z $_use_name && $PATH == $p0 ]]'
SDK=/nonexistent
t "missing toolchain: error, nothing leaks" '! use kernel 2>/dev/null; [[ $ARCH == riscv && $PATH == $p0 && -z $_use_name ]]'
t "no stacking on repeat"       'SDK=$SDKBAK; use kernel >/dev/null; use kernel >/dev/null; use off; [[ $PATH == $p0 ]]'
exit $fail
