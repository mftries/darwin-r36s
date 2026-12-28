#!/bin/bash
# kernel-qemu.sh loader.Image seconds: boots a loader that carries the kernel collection on QEMU virt (GICv2,
# Cortex-A35), with the fake VOP of vop-qemu.sh. The loader must be built with ramlog=0x7f000000: the kernel
# has no PL011 driver, so its console is read back from RAM. MEM=1G is the console's size, with no VOP and no screen.
# EL2=on enters at EL2, as U-Boot does on the console. The machine stops at its first reset, so the log keeps the reason
set -eu
img=$1; secs=$2; mem=${MEM:-3G}; el2=${EL2:-off}; out=${OUT:-/tmp}; t=$(mktemp -d); cd "$t"
qemu-system-aarch64 -M virt,gic-version=2,highmem=off,virtualization=$el2,dumpdtb=v.dtb -cpu cortex-a35 -m $mem -nic none -display none
# only 3G of RAM reaches the VOP address, without it the read would abort
[ "$mem" != 3G ] || fdtput -t s v.dtb / compatible rockchip,rk3326 linux,dummy-virt
V=$((0xff460000)); L=""
w() { L="$L -device loader,addr=$((V + $1)),data=$2,data-len=4"; }
[ "$mem" != 3G ] || { w 0x104 $(((240 << 16) | 880)); w 0x10c $(((18 << 16) | 498)); }
(sleep "$secs"; echo "info registers"; echo "pmemsave 0x7f000000 0x88000 log.bin"; echo "pmemsave 0xfee00000 0x200000 fb.bin"; sleep 1; echo quit) |
  timeout $((secs + 40)) qemu-system-aarch64 -M virt,gic-version=2,highmem=off,virtualization=$el2 -cpu cortex-a35 -m $mem -nic none -display none -action reboot=shutdown,shutdown=pause \
    $L -kernel "$img" -dtb v.dtb -serial "file:$out/loader.txt" -monitor stdio > "$out/monitor.txt" || true
OUT=$out python3 - <<'P'
import os,struct
o=os.environ['OUT']; d=open('log.bin','rb').read(0x10000)
magic,head,size=struct.unpack_from('<III',d); ring=d[16:16+size] if 0<size<=len(d)-16 else b''
text=ring[:head] if head<=size else ring[head%size:]+ring[:head%size]
open(o+'/kernel.txt','wb').write(text)
fb=open('fb.bin','rb').read(640*480*4) if os.path.exists('fb.bin') else b''
if len(fb)==640*480*4: open(o+'/screen.ppm','wb').write(b'P6 640 480 255\n'+b''.join(bytes((fb[i+2],fb[i+1],fb[i])) for i in range(0,len(fb),4)))
t=text.decode('latin1'); print('ramlog magic',hex(magic),'bytes',head); print(t[-9000:])
raise SystemExit(0 if 'Darwin Kernel Version' in t else 1)
P
