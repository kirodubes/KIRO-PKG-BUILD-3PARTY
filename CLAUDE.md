# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Purpose

Third-party / AUR package builds for the `nemesis_repo` (Kiro Arch Linux distro). Each subdirectory is one package with its own `PKGBUILD` and `build.sh`. Built `.pkg.tar.zst` files land in `~/EDU/nemesis_repo/x86_64/`.

## Key scripts

| Script                         | Role                                                                                              |
|--------------------------------|---------------------------------------------------------------------------------------------------|
| `build.sh`                     | Shared per-package build template — copied into every package dir                                 |
| `1-build-all-packages.sh`      | Iterates all package dirs, runs each `build.sh`, then calls `~/EDU/nemesis_repo/up.sh` to publish |
| `copy-files-to-all-folders.sh` | Propagates the root `build.sh` to every package subdir (excludes `patches/`)                      |
| `packages.conf`                | Classifies every package `aur-fixed` / `aur-vcs` / `local` — data, sourced by the other scripts    |
| `aur-sync.sh`                  | Syncs each AUR package dir from its AUR git tree; re-applies Kiro patches from `patches/<pkg>/`    |
| `seed-build-state.sh`          | One-time bootstrap of `.build-state` from artifacts already in `nemesis_repo/x86_64/`             |
| `up.sh`                        | Git pull → optional `chaotic.sh`/`repo.sh` → commit + push                                        |
| `setup.sh`                     | One-time git remote configuration (`git@github.com-edu:erikdubois/<project>`)                     |

## Package classes (`packages.conf`)

Every package dir must be classified, or the sync aborts. The class decides what "needs a rebuild" means:

| Class | Rebuild signal |
|-------|----------------|
| `aur-fixed` | AUR `pkgver`/`pkgrel`/`epoch` changed |
| `aur-vcs`   | **upstream git HEAD moved** (`git ls-remote`) — the AUR pkgver is frozen for VCS packages and tells you nothing |
| `local`     | local `pkgver`/`pkgrel` changed (not on the AUR) |

A `git+` source pinned to `#commit=$_commit` is `aur-fixed`, not `aur-vcs` (gnome-bluetooth was the example until it left for chaotic-aur, 2026-11-27).

## Per-package build flow (`build.sh`)

1. `bump_version` — only for `local` date-versioned packages (`pkgver` matches `^[0-9]{2}\.[0-9]{2}$`). AUR-backed packages have their version owned by the AUR and are never auto-bumped. Skipped entirely under `--check`.
2. `check_version` — compares against `.build-state` using the class signal above.
3. `build_package` — copies the package dir to `/tmp/tempbuild/`, builds with `makechrootpkg -c -r ~/Documents/chroot-archlinux`, then **overwrites** any same-named artifact in `~/EDU/nemesis_repo/x86_64/` (a VCS package can rebuild to an identical filename; refusing the copy would ship a stale binary while state recorded success).
4. `.build-state` is written **only after a successful build**, so a failure retries on the next run.

Flags: `--check` (report only, never mutates), `--no-chroot-update` (the full run updates the chroot once centrally).

## Kiro local deltas

Downstream patches are **explicit** `-p1` patches under `patches/<pkg>/`, re-applied after each sync. They are never inferred by diffing against the AUR: for a package that is merely stale, that diff *is* the staleness, and replaying it would revert the update just pulled in. Today: `wlroots0.18` (`werror=false`) and `caelestia-shell` (`quickshell` from extra instead of `quickshell-git`). A patch that changes metadata but not the version needs the package's `.build-state` deleted, or `build.sh` sees no version change and skips the rebuild.

## Recipe review (`aur-sync.sh`)

A changed AUR recipe is shown (diff + `kiro-aur-check`) and needs a `y` on the terminal. No yes or no terminal = the old recipe
stays, the package is listed under "New recipe not used", and the run goes on. So a run without a terminal never brings in a
new AUR version: use a real terminal window for that, and never pipe a `y` into it.

## Hyprland plugins (rebuild on every Hyprland update)

`hyprglass` and `hypr-dynamic-cursors` are compiled against the exact Hyprland they load into. On every Hyprland
update, run `flow-hyprland-plugins` (`~/.bin`, hand-written; `--check` only reports). It takes the pin each upstream
`hyprpm.toml` lists for the Hyprland in Arch's extra, sets `_commit`, `pkgver` and `pkgrel`, builds what changed, checks
the result was built with Arch's current versions, then pushes this repo and nemesis_repo once. With no pin yet it keeps
the current commit. It stops for a hand-set version when a pin has no release tag (hyprglass) or is older than the
published build. Until then Hyprland refuses the old `.so` and
kiro-hyprland-impasto runs without glass and shake-to-find (no crash, but two black error bars at login).
Hyprland also refuses a plugin built against another **major.minor of its libraries** (aquamarine, hyprutils,
hyprgraphics, hyprcursor, hyprlang: `PluginAPI.hpp` builds `<commit>_aq_<x.y>_hu_..._hg_..._hc_..._hlg_...`),
with the same Hyprland: hyprgraphics 0.6 → 0.7 did this on 2026-11-28. The same
flow then raises `pkgrel` (the `_commit` stays); `tools/rebuild-triggers.conf` watches those five too.

**On-box rebuild hook (since pkgrel 4, 2026-11-11).** Each plugin package also ships its source in
`/usr/src/<pkgname>/`, a pacman hook (`90-<pkgname>-rebuild.hook`, fires on install/upgrade of `hyprland`, its five
libraries above, or the plugin) and `/usr/share/libalpm/scripts/<pkgname>-rebuild`. When the installed `.so` does not
hold the commit from `/usr/include/hyprland/src/version.h`, or `/usr/src/<pkgname>/.built-against` (the libraries'
major.minor, written by `package()` and after each on-box rebuild; since hyprglass 1.2.0-2 / hypr-dynamic-cursors
pkgrel 5) differs from what is installed, the script compiles the shipped source as `nobody` in a temp dir and installs
the result (stripped) over the `.so`; log in `/var/log/kiro-hyprland-plugins/`. It always exits 0. This only covers
the days between an Arch Hyprland update and our rebuild, and only while the pinned `_commit` still compiles
against the new Hyprland. **Our rebuild stays mandatory**: for the ISO, and for a bump that needs a new `_commit`.
Running a `*-rebuild.sh` by hand on a test box with an older package writes an unowned `.built-against`: remove
it before installing the new package, or pacman stops with "exists in filesystem" (riker, 2026-11-28).
After an on-box rebuild `pacman -Qkk` reports the `.so` as modified until the next package update; that is expected.
Editing a `*-rebuild.sh` or `.hook` means updating its `sha256sums` line in the PKGBUILD. The two scripts are the
same body with different variables at the top: change both.

## Rebuild watch (`tools/`)

`tools/rebuild-watch.sh` (user timer `kiro-rebuild-watch.timer`, units in `tools/systemd/`, symlinked into
`~/.config/systemd/user/`) emails Erik and shows a notification with a **Seen** button when Arch updates a
package that breaks one we built. It nags 1 min after login and every hour until Seen. Triggers are data in
`tools/rebuild-triggers.conf` (`trigger | version|build|minor|soname|removed | rebuild | what to do`): when a new package links
against an Arch library that bumps sonames (or is a Hyprland plugin), add its trigger line there. A trigger seen
before that disappears from core and extra (Arch dropped it, like wlroots0.18) raises one `removed` alert. State:
`~/.local/state/kiro-rebuild-watch/`; mail settings: `~/.config/kiro-rebuild-watch/mail.conf` (local only).
It also checks `tools/upstream-watch.conf` (`name | kind | source | rebuild | what to do`): kind `release` alerts
when a vendored project's latest GitHub release differs from the `tag:` in that repo's `UPSTREAM` file (impasto);
kind `pins` alerts when a Hyprland plugin adds a pin to its upstream `hyprpm.toml` (hyprglass, hypr-dynamic-cursors);
kinds `branch` and `pull` alert on a new commit, and on a merge, close or comment (fastcompmgr: our patch is pull request
57). A package that carries a patch we sent upstream gets both lines. Last seen values: `tracked/` in the state folder.
`--status` lists pending alerts, `--ack <id>` clears one by hand, `--test` sends a fake one. `tools/` is not a
package dir: the build scripts skip it like `patches/`.

## Auto build (`tools/auto-build.sh`)

The only unattended build + publish (Erik, 2026-12-24): `flameshot-git` and `sparklines-git`, by user timer
`kiro-auto-build.timer` (15 min after login, then every 6 hours). Add a package in `PACKAGES` + `MIN_DAYS` (fewest days
between builds) **and** give it a case in `smoke_test`: a package without a test is never published. Failures go to the
rebuild watch's `pending/` folder (mail + Seen). It waits on Saturday (nemesis_repo's `up.sh` force-pushes then), while
another build or publish runs, and while nemesis_repo holds somebody else's uncommitted files. `--check` only reports.
Log: `journalctl _SYSTEMD_USER_UNIT=kiro-auto-build.service` (`journalctl --user` finds nothing on this machine).

## Version schemes

- **Date-versioned** (`pkgver=YY.MM`, e.g. `26.05`): auto-bumped on each run, but **only for `local`-class packages**. Used for in-house or static packages where the upstream version is irrelevant.
- **AUR-backed** (`aur-fixed` / `aur-vcs`): never auto-bumped and never hand-edited — `aur-sync.sh` pulls whatever the AUR currently ships. Edit these only via a patch in `patches/<pkg>/`, or the next sync silently reverts you.
- **Upstream-versioned `local`** (any other format): bump is skipped; pkgver/pkgrel are updated by hand when upstream releases.

## Adding a new package

1. Create a subdirectory named after the package.
2. Add its `PKGBUILD` (or let `aur-sync.sh` pull the whole tree from the AUR).
3. **Classify it in `packages.conf`** — an unclassified dir is a hard error, so this is not optional.
4. Run `./copy-files-to-all-folders.sh` to drop `build.sh` in.
5. Leave `.build-state` absent; the first run builds it and records state.

## Chroot location

`~/Documents/chroot-archlinux` — must be pre-created with `mkarchroot`. A full run updates it **once** via `arch-nspawn ... pacman -Syu` in `1-build-all-packages.sh`; a single-package `build.sh` run updates it itself unless given `--no-chroot-update`.

## Running builds

```bash
# Report what would rebuild and why — no builds, no push
bash 1-build-all-packages.sh --check

# Build a single package
cd <package-dir> && bash build.sh

# Build all packages and publish repo
bash 1-build-all-packages.sh

# Propagate shared build.sh to all package dirs
bash copy-files-to-all-folders.sh
```

- An AUR `.gitignore` of `*` (e.g. `ttf-rubik-vf`) hides `build.sh` and `.build-state` from `git add`: after adding such a package, check `git ls-files <pkg>` lists `build.sh`, and stage both with `git add -f`.
