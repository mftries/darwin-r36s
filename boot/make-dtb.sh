#!/bin/sh
# make-dtb.sh in.dtb out.dtb: name the debug UART as the console the loader and XNU use
set -eu
cp "$1" "$2"; chmod u+w "$2"
fdtput -t s "$2" /chosen stdout-path serial2:1500000n8
fdtput -t s "$2" /serial@ff160000 status okay
fdtput -t u "$2" /serial@ff160000 clock-frequency 24000000
fdtput -t u "$2" /serial@ff160000 current-speed 1500000
