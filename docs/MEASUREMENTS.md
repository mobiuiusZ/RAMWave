# What RAMWave measures

## Reading the percentage

RAMWave reads `HOST_VM_INFO64` and the host page size. It converts the following counters to bytes before displaying them. This is a documented estimate. Sampling time, accounting and rounding can differ from Activity Monitor.

| Label | Computation |
| --- | --- |
| App memory | Anonymous pages (`internal_page_count`) less purgeable pages, floored at zero |
| Wired | `wire_count` |
| Compressed | `compressor_page_count`, the physical pages holding compressed data |
| Used | App + wired + compressed, capped at physical RAM |
| Percentage | Used / physical RAM, rounded to the nearest integer |
| Cached files | File-backed pages + reclaimable anonymous pages, estimated |
| Free | `free_count` less speculative pages already included in it |
| Swap used | `vm.swapusage` → `xsu_used`, separate from RAM |

RAMWave uses binary units (1 GB on screen = 1,024³ bytes). Kernel bookkeeping and counter skew mean the categories may not sum to installed RAM. The chart uses the same unrounded ratio as the bar. It leaves gaps between readings more than 40 seconds apart.

Pressure uses the user-space mask returned by `kern.memorystatus_vm_pressure_level` (1 normal, 2 warning, 4 critical). The kernel interface can vary between systems. An unreadable or unfamiliar value displays “Unavailable”. An unreadable swap counter displays a dash. See [XNU VM counters](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/mach/vm_statistics.h), [pressure notifications](https://github.com/apple-oss-distributions/xnu/blob/main/doc/vm/memorystatus_notify.md) and [Apple’s Activity Monitor guide](https://support.apple.com/guide/activity-monitor/actmntr1004/mac).

The top list ranks readable processes of the current user by `ri_phys_footprint` from `proc_pid_rusage`. Processes can exit during sampling. Process footprints and system-wide used RAM cover different categories. RAMWave reads process names for the top results only.

## Reproduce the idle measurement

The benchmark below was recorded on MemoryBar 2.0.0 before the RAMWave rename.

Use a release build. Launch once, quit, reopen and keep the panel closed. Use the default labeled percentage, 5-second interval and pressure coloring off. With one RAMWave instance, run

```sh
./scripts/measure.sh
vmmap -summary "$(pgrep -x RAMWave)" | grep 'Physical footprint'
```

The script reads resident set size (RSS) and cumulative CPU time from `ps` every 5 seconds for 13 samples. It estimates percent of one CPU core over 60 seconds. RSS includes resident shared pages. The footprint is a separate, kernel-accounted measurement. Neither is an energy measurement.

| Local release run | Result |
| --- | --- |
| Hardware / OS | Apple Silicon, 8 GB, macOS 15.8.3 |
| RSS min / mean / max | 21.36 / 23.07 / 27.17 MiB |
| CPU time / approximate single-core average | 0.10 s / 0.17% |
| Physical footprint after sampling | about 9.9 MiB |

The open panel, process rankings, active workload and OS version affect results. Repeat on your hardware before making comparisons.

## 中文摘要

百分比取「估算的应用内存 + 锁定内存 + 压缩数据实际占用的物理内存」除以机器总内存，四舍五入。应用内存由匿名页扣除可回收页估算。文件缓存按文件支持页与可回收匿名页估算，空闲页扣除了已计入的推测读取页。界面中 1 GB 按 1,024³ 字节计算。取样时点、分类和舍入会让数值与活动监视器略有差别。

内存压力由系统单独提供，读取失败显示「未知」。进程排行只统计当前用户可读取的进程。用上面的命令可复测一分钟的常驻内存和 CPU 时间。常驻内存包含部分共享页，物理内存足迹采用另一套系统计量方式。
