<h1 align="center">
  <img align="top" width="44" src="https://raw.githubusercontent.com/TerminusDeus/pale-moon-linux-release/refs/heads/main/assets/logo44.png">
  <span>Pale Moon Linux Releases</span>
</h1>


<p align="center">
  <a href="https://github.com/TerminusDeus/pale-moon-linux-release/releases/latest" target="_blank"><img alt="release" src="https://img.shields.io/github/v/release/TerminusDeus/pale-moon-linux-release?label=release&labelColor=%231e1e2e&color=%2300D4AA"></a>
  <span> </span>
  <a href="https://github.com/TerminusDeus/pale-moon-linux-release/actions/workflows/release.yml" target="_blank"><img alt="downloads" src="https://img.shields.io/github/actions/workflow/status/TerminusDeus/pale-moon-linux-release/release.yml?branch=main&labelColor=%231e1e2e&color=%2300D4AA"></a>
  <span> </span>
</p>

## Overview

GitHub Action to fetch the latest **Pale Moon** Linux `x86_64` GTK3 build, repackage the upstream `.tar.xz` archive as `.tar.gz`, and create a release.

## Why?

Pale Moon on Linux:
- ❌ Doesn't auto-update
- ❌ Ships Linux builds as `.tar.xz` instead of `.tar.gz`
- ❌ Doesn't provide a fixed, predictable `.tar.gz` download URL
- ✅ Has a direct download link for each Linux `x86_64` GTK3 release

This makes it awkward for Linux users to keep Pale Moon up to date, so this action solves that by:
- Detecting the latest version from the `palemoon.org/download.php` redirect with the Homebrew `pale-moon` Cask JSON API as a fallback
- Checking if that version already exists as a GitHub release
- If not, validating the download endpoint, downloading the `.tar.xz`, converting it to `.tar.gz` without altering internal permissions or symlinks, generating a SHA256 checksum, and publishing a release

Linux users can then install and update via GitHub releases, scripts, or [`eget`](https://github.com/inherelab/eget) using a consistent URL.

## Available Downloads

Each release includes:
- **x86_64 (GTK3 tarball)**: `palemoon-<VERSION>.linux-x86_64-gtk3.tar.gz` (contains the `palemoon/palemoon` binary)
- **SHA256 checksum**: `palemoon-<VERSION>.linux-x86_64-gtk3.tar.gz.sha256`

> Only the Linux `x86_64` GTK3 tarball is published. ARM64 and 32-bit builds are not supported.
>
> These releases are `.tar.gz` archives, **not AppImages**, so Gear Lever is not applicable.

## Install with `eget`

Install the latest Pale Moon release into `~/Applications` with the [`eget`](https://github.com/inherelab/eget) CLI:

```bash
# Install eget
curl -fsSL https://raw.githubusercontent.com/inherelab/eget/master/.github/install.sh | sh

# Install Pale Moon
eget install --asset "tar.gz" --name pale-moon-browser --extract-all --to ~/Applications TerminusDeus/pale-moon-linux-release

# Update Pale Moon
eget update pale-moon-browser
```

## Linux Runtime Notes

- The archive is `x86_64` only and linked against GTK3.
- Extract it and run the binary inside:
  ```bash
  tar -xzf palemoon-<VERSION>.linux-x86_64-gtk3.tar.gz
  ./palemoon/palemoon
  ```
- Ensure GTK3 and the usual desktop libraries (e.g. `libgtk-3-0`, `libdbus-glib-1-2`) are installed on your distribution.
- Verify the download before running:
  ```bash
  sha256sum -c palemoon-<VERSION>.linux-x86_64-gtk3.tar.gz.sha256
  ```

## 📅 Release Status
- **⏳ Last Released On**: 2026-12-28 09:23:12 UTC
- **🔄 Last Run**: 2026-12-28 09:23:12 UTC
