<h1 align="center">
  <img align="top" width="44" src="https://raw.githubusercontent.com/TerminusDeus/amnezia-client-linux-release/refs/heads/main/assets/logo44.png">
  <span>AmneziaVPN AnyLinux AppImage</span>
</h1>


<p align="center">
  <a href="https://github.com/TerminusDeus/amnezia-client-linux-release/releases" target="_blank"><img alt="release" src="https://img.shields.io/github/v/tag/TerminusDeus/amnezia-client-linux-release?label=release&labelColor=%231e1e2e&color=%2300D4AA&link=https%3A%2F%2Fgithub.com%2FTerminusDeus%2Famnezia-client-linux-release%2Freleases"></a>
  <span> </span>
  <a href="https://github.com/TerminusDeus/amnezia-client-linux-release/actions/workflows/release.yml" target="_blank"><img alt="build" src="https://img.shields.io/github/actions/workflow/status/TerminusDeus/amnezia-client-linux-release/release.yml?branch=main&labelColor=%231e1e2e&color=%2300D4AA"></a>
  <span> </span>
  <a href="https://pkgforge-dev.github.io/Anylinux-AppImages/" target="_blank"><img alt="AnyLinux" src="https://img.shields.io/badge/AnyLinux-compatible-green?logo=linux&logoColor=white"></a>
</p>

## Overview

GitHub Action to fetch the latest **AmneziaVPN** release from [`amnezia-vpn/amnezia-client`](https://github.com/amnezia-vpn/amnezia-client) (pre-releases included), extract the embedded payload from the official Linux `x86_64` `.run` installer, and package it as an **AnyLinux AppImage** with [`quick-sharun`](https://github.com/pkgforge-dev/Anylinux-AppImages) and `uruntime`.

## Why?

AmneziaVPN on Linux:
- ❌ Ships as a self-extracting `.run` installer instead of a portable AppImage
- ❌ Does not provide a fixed, predictable AppImage download URL
- ✅ Publishes signed releases (including pre-releases) with a Linux `x86_64` `.run` asset on `api.github.com`
- ✅ Has a downloadable AUR `amneziavpn-bin` package that documents the payload layout

This action solves that by:
- Detecting the latest version from `api.github.com/repos/amnezia-vpn/amnezia-client/releases` (the list endpoint, so pre-releases like `5.1.2.1` are included)
- Checking `gh release view "v<VERSION>"` and `gh release view "<VERSION>"` first so an existing release is never downloaded or rebuilt
- Carving the embedded 7z archives from the `.run` ELF and extracting the full payload (client, service daemon, VPN protocol helpers, Qt 6 libraries, and resources)
- Bundling Qt6, the `AmneziaVPN` UI, and the privileged `AmneziaVPN-service` daemon with `quick-sharun` (`DEPLOY_OPENGL=1`), including the Wayland platform plugin from the system `qt6-wayland` package
- Bundling the `AmneziaVPN.service` unit, the service helper script, and an AppRun hook so the first UI launch can install and enable the system service automatically
- Generating SHA256 checksums and publishing the AppImage and checksum in a GitHub release

## Available Downloads

Each release includes:
- **x86_64 AnyLinux AppImage**: `AmneziaVPN-<VERSION>-x86_64.AppImage`
- **AppImage SHA256 checksum**: `AmneziaVPN-<VERSION>-x86_64.AppImage.sha256`

> Only Linux `x86_64` is supported. ARM64 and 32-bit builds are not published.

Verify a download with:

```bash
sha256sum -c AmneziaVPN-<VERSION>-x86_64.AppImage.sha256
```

## Install and Update

The AppImage can be installed and kept up to date with several tools. Because this
repository publishes **pre-releases** (for example `5.1.2.1`), note which tools follow
pre-releases and which follow only stable releases.

### Pre-releases with `eget` and Gear Lever

[`eget`](https://github.com/inherelab/eget) downloads the newest release **including
pre-releases** (`-p`), and [Gear Lever](https://github.com/mijorus/gearlever) can track
this repository as a GitHub update source with pre-releases allowed — including one-click
desktop/system integration.

#### With `eget`

```bash
# Install eget
curl -fsSL https://raw.githubusercontent.com/inherelab/eget/master/.github/install.sh | sh

# Install the newest release, pre-releases included
eget install --asset "AppImage" TerminusDeus/amnezia-client-linux-release \
  --prerelease --name AmneziaClient.AppImage

# Later, update it (eget re-resolves the newest pre-release)
eget update AmneziaClient.AppImage
```

> `--asset "AppImage"` selects the AppImage asset, `--prerelease` makes `eget`
> consider pre-releases, and `--name AmneziaClient.AppImage` records the package
> under that name so `eget update AmneziaClient.AppImage` can update it later.

#### With Gear Lever (GUI + system integration)

Add the AppImage in [Gear Lever](https://github.com/mijorus/gearlever) and point it at this
repository as the update source. In the GitHub update settings use:

```text
Repo:                TerminusDeus/amnezia-client-linux-release
Release file name:   AmneziaVPN-*-x86_64.AppImage
Allow pre-releases:  ON
```

With **Allow pre-releases** enabled, Gear Lever resolves the newest GitHub release (including
pre-releases) and offers updates automatically. Integrating the AppImage adds it to your
application menu and keeps it organized; Gear Lever replaces old versions with the latest
release on update.

You can also set the update source from the command line (Gear Lever 4.2+):

```bash
alias gearlever='flatpak run it.mijorus.gearlever'

gearlever --set-update-source ./AmneziaVPN-*-x86_64.AppImage \
  --manager GithubUpdater \
  repo=TerminusDeus/amnezia-client-linux-release \
  repo_filename='AmneziaVPN-*-x86_64.AppImage' \
  allow_prereleases=1
```

### Stable releases with `bin`

[`bin`](https://github.com/marcosnils/bin) installs and updates the AppImage as a managed
binary. By default `bin` follows the **latest stable (non-prerelease)** release:

```bash
# Install bin
curl -fsSL https://marcosnils.github.io/bin/install.sh | sh

# Install AmneziaVPN (bin stores it as ~/.local/bin/amneziavpn.appimage)
bin install -a https://github.com/TerminusDeus/amnezia-client-linux-release

# Update AmneziaVPN
bin update amneziavpn.appimage
```

To install a specific **pre-release**, pass its release-page URL instead of the repo:

```bash
bin install -a https://github.com/TerminusDeus/amnezia-client-linux-release/releases/tag/v5.1.2.1
```

### Manual install

Download the latest AppImage from the [releases page](https://github.com/TerminusDeus/amnezia-client-linux-release/releases/latest), verify its checksum, make it executable, and run it:

```bash
chmod +x AmneziaVPN-<VERSION>-x86_64.AppImage
./AmneziaVPN-<VERSION>-x86_64.AppImage
```

## AmneziaVPN Service Notes

- The AppImage launches the **UI** (`AmneziaVPN`) in your user session. The privileged VPN component is `AmneziaVPN-service`, which is also bundled inside the AppImage together with the protocol helpers it needs (`amneziawg-go`, `openvpn`, `tun2socks`, `update-resolv-conf.sh`, `geoip.dat`, `geosite.dat`, `libcrypto.so.3`, `libssl.so.3`).
- `AmneziaVPN-service` requires **root**: it writes `/var/log/AmneziaVPN`, creates the `/var/run/amneziavpn` and `/var/run/amneziawg` runtime directories, and manages the VPN interfaces. The UI connects to its local IPC socket as your normal user.
- On the first UI launch, the AppImage installs and enables `AmneziaVPN.service` (using `pkexec`, `lxqt-sudo`, or `run0` for authorization) and then launches the UI. The service runs `/usr/lib/AmneziaVPN/AmneziaVPN-service`.
- The AppImage-managed installation owns:
  - `/usr/lib/AmneziaVPN/` — `AmneziaVPN-service` plus all protocol helpers and data files
  - `/usr/lib/systemd/system/AmneziaVPN.service`
  - `/var/lib/AmneziaVPN/.amneziavpn-appimage-version` — version marker for safe upgrades

  User configuration lives under `~/.local/share/AmneziaVPN.ORG/AmneziaVPN/` and is not overwritten or removed by the AppImage.
- If an existing AmneziaVPN service from a `.deb`/`.rpm`/AUR package (or a custom `/etc/systemd/system/AmneziaVPN.service`) is present, the AppImage refuses to install a second managed copy. Remove the distribution package first if you want the AppImage to manage the service.
- When the AppImage version changes, the next launch prompts for authorization again and synchronizes the bundled service files. A newer service already installed by AmneziaVPN itself is not downgraded by an older AppImage.
- Service management is also available explicitly:

  ```bash
  ./AmneziaVPN-<VERSION>-x86_64.AppImage --install-service
  ./AmneziaVPN-<VERSION>-x86_64.AppImage --service-status
  ./AmneziaVPN-<VERSION>-x86_64.AppImage --uninstall-service
  ./AmneziaVPN-<VERSION>-x86_64.AppImage --purge
  ```

  `--uninstall-service` removes the AppImage-managed binaries, unit file, and marker while keeping service data in `/var/lib/AmneziaVPN`.

  `--purge` removes the AppImage-managed service plus all AmneziaVPN leftovers: `/usr/lib/AmneziaVPN`, `/var/lib/AmneziaVPN`, the systemd unit, and the current user's AmneziaVPN config, cache, data, desktop entry, and icon under `~/.config`, `~/.cache`, and `~/.local/share`. It does not delete the AppImage file itself. It can be run instead of or after `--uninstall-service`.

  If your AppImage is saved as `amneziavpn.appimage`, run the purge command from the directory containing it as your normal user:

  ```bash
  ./amneziavpn.appimage --purge
  ```

  You can also use its full path, for example `/path/to/amneziavpn.appimage --purge`. The AppImage first prints a warning listing the existing system and user files that will be permanently deleted, then asks `Purge these AmneziaVPN leftovers? [y/N]`. Nothing is removed unless you answer `y` or `yes`. After confirmation it prompts for authorization (`pkexec`, `lxqt-sudo`, or `run0`) to remove the system files, then removes your user files. Make sure you are using the latest release, which includes the `--purge` option.
- To skip automatic service integration (for example in a container or CI), set `AMNEZIA_APPIMAGE_SKIP_INTEGRATION=1`.
- To run the bundled service manually with sufficient privileges (for debugging):

  ```bash
  sudo /tmp/.../usr/lib/AmneziaVPN/AmneziaVPN-service
  ```

## Linux Runtime Notes

- The AppImage is built with [`quick-sharun`](https://github.com/pkgforge-dev/Anylinux-AppImages) and uses the zero-dependency **`uruntime`** runtime.
- Required libraries (including Qt 6, OpenGL/Mesa, and the dependencies of both `AmneziaVPN` and `AmneziaVPN-service`) are bundled in the AppImage, so you do not need to install AmneziaVPN's dependencies on your distribution.
- The Wayland platform plugin is bundled from the build host's `qt6-wayland` package and linked against the AppImage's own Qt libraries, so Wayland sessions work without host Qt packages.
- `uruntime` supports both FUSE mounting and an extract-and-run fallback, so the AppImage works even in environments without FUSE.
- The AppImage is `x86_64` only; ARM64 and 32-bit builds are not supported.

## 📅 Release Status
- **⏳ Last Released On**: 2026-12-31 18:13:34 UTC
- **🔄 Last Run**: 2026-12-31 18:13:34 UTC
