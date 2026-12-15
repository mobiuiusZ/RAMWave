<p align="center"><img src="Screenshots/icon.png" width="96" alt=""></p>
<h1 align="center">RAMWave</h1>
<p align="center">在 Mac 菜单栏查看内存占用、系统压力和最占内存的进程。</p>
<p align="center"><a href="README.md">English</a> · <strong>简体中文</strong> · <a href="CHANGELOG.md">更新记录</a></p>
<p align="center">macOS 13+ · Apple Silicon 与 Intel · Swift 6 · MIT</p>

<p align="center">
  <a href="https://github.com/mobiuiusZ/RAMWave/releases/download/v2.1.0/RAMWave-2.1.0-universal.zip"><img src="Screenshots/download-zh.svg" width="302" alt="下载 macOS 版 · RAMWave v2.1.0 (ZIP)"></a>
  <br>
  ZIP · 2.00 MB · <a href="https://github.com/mobiuiusZ/RAMWave/releases/tag/v2.1.0">发布说明与校验文件</a>
</p>

<p align="center">
<img src="Screenshots/chinese-dark-usage.png" width="310" alt="深色模式下的内存明细和五分钟趋势">
&nbsp;
<img src="Screenshots/chinese-light-processes.png" width="310" alt="浅色模式下的进程排行">
</p>
<p align="center">使用示例数据渲染的应用界面 · <a href="Screenshots/chinese.gif">6 秒演示</a> · <a href="Screenshots/chinese-light-settings.png">设置预览</a></p>

## 安装与升级

运行需要 **macOS 13 或以上版本**。从源码构建需要 Swift 6 工具链和 macOS SDK，推荐使用 Xcode 16 或更高版本。在解压后的源码目录运行

```sh
./build-app.sh
open dist/RAMWave.app
```

长期使用时，退出应用，将 `dist/RAMWave.app` 移到「应用程序」后再打开。首次启动会展开面板。点击菜单栏数字或重新打开应用即可查看详情。点击右上角的齿轮进入设置。

**从 MemoryBar 升级**时，请先退出 MemoryBar，将旧版移出「应用程序」，再安装 RAMWave.app。新版沿用原有偏好设置。升级后请检查「登录时启动」，若以前手动添加过登录项，请检查系统设置中是否存在重复条目。

下载发布包时，请阅读对应版本的签名说明。把 ZIP 和同名的 .sha256 文件放在同一目录，先运行下面的命令核验，再解压。本地和 CI 构建默认使用临时签名，macOS 可能拦截未经公证的下载包，也可以检查源码后自行编译。

```sh
shasum -a 256 -c RAMWave-2.1.0-universal.zip.sha256
```

## 日常使用

- **菜单栏格式**可选 `63%`、`内存 63%`、`RAM 63%`、`10.0 GB`、`10.0/16 GB` 或图形加百分比。刷新间隔可选 2、5、10、30 秒。
- **内存压力**直接读取系统报告的状态。即使占用率相同，压力也可能不同。开启「按内存压力着色」后，菜单栏会随状态变色。
- **趋势图**从启动后的第一次采样开始，保留最近 5 分钟。纵轴根据数据自动缩放，刻度显示在右侧。
- **占用前五**按物理内存足迹排列当前用户可读取的进程，辅助进程单独列出。需要查看全部进程时，可直接打开活动监视器。
- **设置**支持跟随系统、简体中文和英文。可以隐藏趋势图，或开启「登录时启动」。系统要求批准时，点击提示前往登录项设置。

## 隐私与性能

应用在本机运行，无需账号、联网或第三方依赖。偏好设置保存在本机，趋势数据只保留在内存中。仅在查看「占用前五」时读取进程列表，离开后清除。

在一台 8 GB 的 Apple Silicon Mac 上，系统版本为 macOS 15.8.3。面板关闭、默认 5 秒刷新，60 秒内平均常驻内存为 **23.07 MiB**，累计 CPU 时间为 **0.10 秒**。采样结束时，`vmmap` 报告的物理内存足迹约为 9.9 MiB。机器负载、是否打开过面板等都会影响测量值。[计算口径与复测方法](docs/MEASUREMENTS.md)

## 开发

```sh
swift test
./scripts/package.sh
./scripts/verify.sh
```

[参与贡献](CONTRIBUTING.md) · [发布指南](docs/RELEASING.md) · [MIT 许可证](LICENSE)
