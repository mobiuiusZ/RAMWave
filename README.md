<p align="center"><img src="Screenshots/icon.png" width="96" alt=""></p>
<h1 align="center">RAMWave</h1>
<p align="center">See what’s using RAM and whether your Mac is under pressure, right in the menu bar.</p>
<p align="center"><strong>English</strong> · <a href="README_CN.md">简体中文</a> · <a href="CHANGELOG.md">What’s new</a></p>
<p align="center">
<img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-222831">
<img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-e6572e">
<img alt="Universal" src="https://img.shields.io/badge/Apple_Silicon_%2B_Intel-4456bc">
<a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-198267"></a>
</p>

<p align="center">
  <a href="https://github.com/mobiuiusZ/RAMWave/releases/download/v2.1.0/RAMWave-2.1.0-universal.zip"><img src="Screenshots/download-en.svg" width="302" alt="Download for macOS · RAMWave v2.1.0 (ZIP)"></a>
  <br>
  ZIP · 2.00 MB · <a href="https://github.com/mobiuiusZ/RAMWave/releases/tag/v2.1.0">Release notes &amp; checksum</a>
</p>

<p align="center">
<img src="Screenshots/english-dark-usage.png" width="310" alt="Memory breakdown and a five-minute trend in dark mode">
&nbsp;
<img src="Screenshots/english-light-processes.png" width="310" alt="Five largest processes in light mode">
</p>
<p align="center">Native views with example data · <a href="Screenshots/english.gif">6-second demo</a> · <a href="Screenshots/english-light-settings.png">Settings</a></p>

## Get started

**Upgrading from MemoryBar?** Quit it, move MemoryBar.app out of Applications, then install RAMWave.app. Both versions share preferences. Check Launch at Login after the upgrade.

Run on **macOS 13 or later**. To build locally, install a Swift 6 toolchain with the macOS SDK (Xcode 16 or newer). In the downloaded source directory run

```sh
./build-app.sh
open dist/RAMWave.app
```

For everyday use, quit RAMWave, move the app to **Applications**, and open that copy. The panel opens on first use. Click the number in the menu bar or reopen the app to see it again. Select the gear for settings. To update, quit and replace the existing copy in the same folder.

For a release ZIP, check the release notes for its signing status and verify it with the matching checksum before extracting it. Local and CI builds use ad hoc signatures by default. macOS may block an unnotarized download. Building from reviewed source is an alternative.

```sh
shasum -a 256 -c RAMWave-2.1.0-universal.zip.sha256
```

## What you can see

- **Menu bar** — Choose `63%`, `Mem 63%`, `RAM 63%`, `10.0 GB`, `10.0/16 GB` or a mini graph with a percentage. Set a 2, 5, 10 or 30 second interval.
- **Pressure** — Read the system’s current pressure level alongside estimated usage. Two Macs at 75% can be under different pressure. Optional color follows pressure.
- **Trend** — Inspect up to five minutes of samples. The chart fills as readings arrive and has a labeled, variable scale.
- **Top processes** — See up to five readable processes belonging to the current user, ranked by physical footprint. Each helper is listed separately. Open Activity Monitor for a wider view.
- **Preferences** — Follow the system language or select English or Simplified Chinese. Choose whether to show the trend and launch at login. Approve the login item in System Settings if requested.

## Privacy and performance

The app runs locally, without an account, analytics, network calls or third-party packages. Preferences persist locally. Trend data lives in memory. The process list is requested only on its tab and discarded when leaving it.

On an 8 GB Apple Silicon Mac with macOS 15.8.3, a 60-second run with the panel closed at the default 5-second interval measured **23.07 MiB mean RSS** and **0.10 s CPU time**. The physical footprint reported by `vmmap` at the end was about 9.9 MiB. Results vary by workload and whether the panel has been opened. [Method and calculations](docs/MEASUREMENTS.md)

## Development

```sh
swift test
./scripts/package.sh
./scripts/verify.sh
```

[Contributing](CONTRIBUTING.md) · [Release guide](docs/RELEASING.md) · [MIT license](LICENSE)
