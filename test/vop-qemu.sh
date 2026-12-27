#!/bin/bash
# vop-qemu.sh loader.Image: runs the loader on QEMU virt with RAM where the RK3326 has its VOP, the
# registers preloaded with a 640x480 mode, then checks what the loader programmed and drew
set -eu
img=$1; t=$(mktemp -d); cd "$t"
M="-M virt,gic-version=2,highmem=off -cpu cortex-a35 -m 3G -display none"
qemu-system-aarch64 -M virt,gic-version=2,highmem=off,dumpdtb=v.dtb -cpu cortex-a35 -m 3G -display none
fdtput -t s v.dtb / compatible rockchip,rk3326 linux,dummy-virt
fdtput -t x v.dtb /memory@40000000 reg 0 40000000 0 40000000   # keep the fake VOP out of the loader's RAM
V=$((0xff460000)); L=""
w() { L="$L -device loader,addr=$((V + $1)),data=$2,data-len=4"; }
w 0x104 $(((240 << 16) | 880)); w 0x10c $(((18 << 16) | 498)); w 0x50 0x1; w 0x190 0x11
(sleep 15; echo "pmemsave $V 512 vop.bin"; echo "pmemsave 0x7fe00000 0x200000 fb.bin"; sleep 1; echo quit) |
  timeout 60 qemu-system-aarch64 $M $L -kernel "$img" -dtb v.dtb -serial file:uart.txt -monitor stdio >/dev/null || true
echo "--- uart"; head -40 uart.txt
python3 - <<'P'
import struct
v=open('vop.bin','rb').read(); r=lambda o: struct.unpack_from('<I',v,o)[0]
want={0x90:1,0x98:640,0xa0:0x7fe00000,0xa4:(479<<16)|639,0xa8:(18<<16)|240,0xbc:0,0x50:0,0x190:0x10,0:1}
bad=[(hex(k),hex(r(k)),hex(x)) for k,x in want.items() if r(k)!=x]
fb=open('fb.bin','rb').read(640*480*4); lit=sum(1 for i in range(0,len(fb),4) if fb[i:i+3]!=b'\0\0\0')
open('fb.ppm','wb').write(b'P6 640 480 255\n'+b''.join(bytes((fb[i+2],fb[i+1],fb[i])) for i in range(0,len(fb),4)))
print('vop mismatches:',bad,'lit pixels:',lit); assert not bad and lit>500
P
cp fb.ppm uart.txt "${OUT:-/tmp}/"
echo PASS
