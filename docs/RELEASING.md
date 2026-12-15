# Release checklist

## Before sharing the repository

1. Review the MIT license and the contributor credit. The app icon was generated for this project with OpenAI ImageGen. Keep private signing material outside the checkout.
2. Keep the existing bundle ID for in-place upgrades. A fork distributed separately should use a unique ID in Resources/Info.plist and verify login-item registration for that identity.
3. Check the version and increasing build number in Resources/Info.plist. Update the changelog and checksum examples. From a clean checkout run `swift test`, `./scripts/package.sh` and `./scripts/verify.sh`.
4. Inspect the [English](../README.md) and [Chinese](../README_CN.md) pages, links and screenshots. Sample data only. CI tests the two CPU families and uploads a local-signature build as a workflow artifact. See the [runner list](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job).
5. In a disposable user account check first launch, reopen, each display, preference persistence, wake, language, process tab, Activity Monitor and login on/off across a real logout. Check a clean Mac on the minimum OS and a physical Intel Mac when available. A translated test run covers only part of this matrix.

## Distribution choices

**Source release.** The repository is self-contained. Publish the reviewed main branch and matching version tag. GitHub generates source archives. Copy the relevant changelog entry into the release. A source-only release can ship without Apple credentials.

**Direct download.** The default build is ad hoc signed. For a public binary, use a Developer ID Application identity and a stored notarytool keychain profile on a trusted Mac. See [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). Set the environment variables locally. The following command submits the build to Apple when run with valid credentials.

```sh
DEVELOPER_ID_APPLICATION="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE="your-keychain-profile" ./scripts/package.sh
./scripts/verify.sh
```

The script enables Hardened Runtime, signs, submits a ZIP, staples the accepted ticket, checks Gatekeeper and creates the final archive and checksum in `dist/`. Only attach that final ZIP and matching .sha256 together. Verify a fresh download on another Mac. If sharing an ad hoc test build, label it clearly and include the source-build steps. CI does not submit to Apple or publish a release.

## First GitHub push

Create an empty repository under the chosen owner. From the local Git checkout inspect the author and tag, then substitute the actual remote URL. Run these commands only when ready to publish.

```sh
git status
git show --stat v2.0.0
git remote add origin https://github.com/OWNER/MemoryBar.git
git push -u origin main
git push origin v2.0.0
```

Suggested description: **Native macOS menu bar monitor for RAM usage, memory pressure and top processes. Swift, no third-party dependencies.**

Suggested topics: `macos`, `swift`, `swiftui`, `appkit`, `menu-bar`, `memory-monitor`, `system-monitor`.

Create the release from tag `v2.0.0` after checking the hosted workflow. For future versions create a new annotated tag matching the plist. Never reuse a checksum after re-signing.
