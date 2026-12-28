#!/bin/bash
# early-screen.sh loader.Image seconds: slows the machine down and samples the framebuffer through the early
# kernel boot, to check the squares and the kernel's own log. Keeps the first frame of every square count
set -eu
img=$1; secs=$2; out=${OUT:-/tmp}; mkdir -p "$out"; t=$(mktemp -d); cd "$t"
M=virt,gic-version=2,highmem=off
qemu-system-aarch64 -M $M,dumpdtb=v.dtb -cpu cortex-a35 -m 3G -nic none -display none
fdtput -t s v.dtb / compatible rockchip,rk3326 linux,dummy-virt
V=$((0xff460000)); L=""
w() { L="$L -device loader,addr=$((V + $1)),data=$2,data-len=4"; }
w 0x104 $(((240 << 16) | 880)); w 0x10c $(((18 << 16) | 498))
(for i in $(seq 1000 $((1000 + secs * 4))); do echo "pmemsave 0xfee00000 0x12c000 f$i.bin"; sleep 0.25; done; echo quit) |
  timeout $((secs + 60)) qemu-system-aarch64 -M $M -cpu cortex-a35 -m 3G -nic none -display none -icount shift=4 \
    -action reboot=shutdown,shutdown=pause $L -kernel "$img" -dtb v.dtb -serial "file:$out/loader.txt" -monitor stdio > /dev/null || true
OUT=$out python3 - <<'P'
import glob,os
o=os.environ['OUT']; seen={}; last=None; prev=None
def save(n,b): open(f'{o}/{n}.ppm','wb').write(b'P6 640 480 255\n'+b''.join(bytes((b[i+2],b[i+1],b[i])) for i in range(0,len(b),4)))
for f in sorted(glob.glob('f*.bin')):
    b=open(f,'rb').read()
    if len(b)!=640*480*4 or b==prev: continue
    # the green byte: the last square, drawn by the kernel itself, is yellow
    prev=b; sq=[b[(470*640+n*16+4)*4+1]>200 and b[(478*640+n*16+4)*4+1]>200 for n in range(12)]; k=sum(sq)
    if k not in seen: seen[k]=f; save(f'squares-{k:02}',b); print(f,'squares',''.join('#' if s else '.' for s in sq))
    if k==12: last=b
if last: save('last-with-squares',last)
raise SystemExit(0 if 12 in seen else 1)
P
