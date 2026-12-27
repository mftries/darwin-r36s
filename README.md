# darwin-r36s

Experimental: Darwin (the open source core of macOS) running natively on the R36S handheld
(Rockchip RK3326, Cortex-A35, Mali-G31, 1 GB RAM).

**Status: nothing boots on the console yet.** This repository only holds the build recipe.

## Where the work comes from

The kernel, drivers, loader and userland are [PureDarwin](https://github.com/PureDarwin/PureDarwin) and
[xnu-loader](https://github.com/PureDarwin/xnu-loader), built from their sources at pinned revisions,
starting from their Orange Pi Zero 3 (sun50i) target. What is new here is the RK3326 / R36S board support.
XNU is Apple's open source kernel, under the APSL.

This is not macOS, contains no Apple binaries, and is not affiliated with Apple or PureDarwin.
