---
description: Audit the forked release repo and convert all files for Pale Moon Linux x86_64 GTK3 releases
---

Audit this cloned fork and convert all workflows, scripts, assets, and documentation to automate Linux `x86_64` GTK3 `.tar.gz` releases for **Pale Moon** (`https://palemoon.org`).

1. List and read all files in `.github/workflows/`, `assets/`, and the repository root (`README.md`, `.gitignore`, etc.).
2. Load and follow the `palemoon-release-pipeline` skill to replace upstream workflow logic with Pale Moon's version check, `.tar.xz` to `.tar.gz` conversion, SHA256 generation, and GitHub Release publisher.
3. Rewrite `README.md` for **Pale Moon** (`x86_64` GTK3 `.tar.gz` archive only), updating all GitHub badges to match the repository's `owner/repo` from `git remote get-url origin` and adding the `bin` CLI install section (`bin install -a https://github.com/<OWNER>/<REPO>` linking to `https://github.com/marcosnils/bin`).
4. Verify the live `palemoon.org/download.php` redirect and `formulae.brew.sh/api/cask/pale-moon.json` endpoints in the terminal, validate `.github/workflows/release.yml`, and summarize the changes with `git` push commands.