# Changelog

## 2027.01.01

### What Changed
- **The rebuild watch follows fastcompmgr:** a mail and a notification when upstream's `dev` branch has a new commit, and when our pull request 57 is merged,
  closed or gets a comment. So we know when to rebuild, and when our own package can go.
- The rebuild watch runs once an hour instead of every 30 minutes, reminders included.
- **New: `fastcompmgr-git` with one repair of our own.** A window whose border changed while its size stayed the same kept showing an old picture: every window in
  Ohmychadwm after Super+Shift+R, and full-screen games. It replaces the chaotic-aur package by itself and goes out again when upstream has the repair
  ([pull request 57](https://github.com/tycho-kirchner/fastcompmgr/pull/57)).
- **No AUR recipe comes in unseen any more.** When a recipe changed on the AUR, `aur-sync.sh` shows the changed lines and the `kiro-aur-check` findings, and asks
  before using it. Without a yes, or without a terminal, the package keeps the recipe it had and the rest of the run goes on.
- Reason: we sign and ship what comes in here. The Debian anacron backdoor (CVE-2026-159651) was an ordinary-looking packaging patch nobody questioned for a year.

### Technical Details
- Two new kinds in `tools/upstream-watch.conf`: `branch` (`owner/repo#branch`) and `pull` (`owner/repo#number`). The first run only records; no answer from GitHub
  changes nothing. Tested with a simulated GitHub: same, new commit, comment, merged, offline.
- `fastcompmgr-git` is `aur-vcs`: the AUR recipe follows the `dev` branch without a pin. Our patch is `patches/fastcompmgr-git/0001-kiro-border-pixmap.patch`; the
  build stops when it no longer fits.
- Its version gets `.kiro1` at the end, which is newer than the same chaotic-aur build. Raising `pkgrel` does not work: makepkg sets it back to 1 when `pkgver()` changes.
- Tested on picard with both packages: chaotic-aur's froze after Super+Shift+R and when going full screen (border 2 to 0, size equal), ours stayed live.
- The new recipe is put together in a temporary folder, Kiro patches included, and compared with the package dir. Our own patches never show up as changes, and the
  package dir is only written after the yes. A Kiro patch that no longer fits now leaves the package dir untouched.
- Control characters in a recipe are shown as `?`, so terminal codes cannot hide a line. A change in `.SRCINFO` alone does not ask.
- `--check` shows the changed lines too, without asking, and now notices changes in companion files, not only in the PKGBUILD.
- Limit: it shows the recipe, not the upstream source code the recipe downloads.
- Tested: `--check` against the real AUR (10 packages, no differences), and unchanged, no terminal, no, scanner stop, yes and broken patch on a small test package.

### Files Modified
- `tools/rebuild-watch.sh`, `tools/upstream-watch.conf`, `tools/systemd/kiro-rebuild-watch.timer`, `CLAUDE.md`
- `packages.conf`, `fastcompmgr-git/` (new), `patches/fastcompmgr-git/` (new)
- `aur-sync.sh`, `CLAUDE.md`

## 2026.12.31

### What Changed
- **`python-xcffib-kiro` 1.14.0-2 is an empty package that brings users back to Arch's `python-xcffib`.** Arch has 1.14.0 since today, so Qtile switches
  workspaces again without our copy. Just deleting ours would leave users on a copy without updates, which breaks Qtile at the next Python version.
- The rebuild watch no longer follows `python-xcffib` and `python` for this package.

### Technical Details
- Only `depends=('python-xcffib>=1.14.0')`, no `provides` or `conflicts`: a plain `pacman -Syu` installs Arch's package and hands it the files (tried in a
  throwaway pacman root).
- Arch's 1.14.0-1 tested with Qtile 0.37.1 and 0.38.0: windows hide and come back on a switch. With 1.11.0 they never hide.
- Remove the package around April 2027.

### Files Modified
- `python-xcffib-kiro/PKGBUILD`, `packages.conf`, `tools/rebuild-triggers.conf`

## 2026.12.29

### What Changed
- **The rebuild watch now follows `xorg-server`.** Version 26.1 crashes to a black screen on laptops with a second graphics chip without screen outputs. Every new
  Arch build raises an alert, so we see at once whether the repair is in and our workaround in `kiro-system-files` can go.

### Technical Details
- Mode `build`, because Arch adds patches by raising only the `pkgrel`: 26.1.0-5 did that for another bug (upstream 2497). The repair we wait for is upstream issue
  1967, merge request 2494, still open today.

### Files Modified
- `tools/rebuild-triggers.conf`

## 2026.12.28

### What Changed
- **Pamac 12.0.1** (`pamac-aur`, `libpamac-aur`): the new release from the AUR. Tested on riker: opens, shows the catalogue, search works.
- **caelestia-cli 2.0.0.1.1.4 (upstream 1.1.4): repairs KiroTux Hyprland Caelestia.** chaotic-aur's 2.0.0 of this afternoon renamed its commands, so after an
  update the shell did not start: a black screen with a mouse pointer. This is the version caelestia-shell 2.5.0 was made for. Normal update, nothing to do by hand.
- **flameshot-git r2436: screenshots can be edited better.** Drawn lines, arrows and shapes can be resized by dragging their handles, plus many upstream fixes for
  several screens and Wayland. With more than one screen flameshot keeps asking which one to capture, as before.
- **hyprglass and hypr-dynamic-cursors rebuilt for Hyprland 0.57.2-6** and hyprgraphics 0.9, both new in Arch today. Same plugin versions, `pkgrel` raised.

### Technical Details
- **caelestia-shell: patch redone for 2.7.0, package held at 2.5.0.** The old patch no longer applied, which stopped `aur-sync.sh` and
  `1-build-all-packages.sh --check` for every package; both run to the end again. 2.7.0 with our patch builds, but crashes at login with Arch's quickshell 0.3.2
  (tested in a VM), so its class is `local`: no AUR sync until extra has a newer quickshell. The gcc-libs patch is gone, the AUR recipe has that change itself.
- **flameshot-git: Kiro patch, asks which screen.** Upstream's new default "capture the display under the cursor" opens one window per screen. On awesome all of them
  land on the active screen, and the wrong screen is captured (three-screen VM). The patch sets the default back to the picker, and on X11 the "under the cursor"
  choice uses the older single window. The build stops when upstream moves that code.

### Files Modified
- `flameshot-git/`: `PKGBUILD`, `.build-state`; `patches/flameshot-git/` (new)
- `libpamac-aur/`, `pamac-aur/`: `PKGBUILD`, `.SRCINFO`, `.build-state`
- `caelestia-cli/` (new), `packages.conf`, `patches/caelestia-shell/`
- `hyprglass/PKGBUILD`, `hypr-dynamic-cursors/PKGBUILD` (by `flow-hyprland-plugins`)

## 2026.12.25

### What Changed
- **hypr-dynamic-cursors 0.r20261218.244cf68-1: two cursor fixes.** The enlarged pointer now points at the right spot, and the
  cursor manager is created on the main thread. This is the version upstream lists for Hyprland 0.57.2, the one Arch ships.
- **`flow-hyprland-plugins` now updates the plugins by itself.** It sets the upstream pin, version and pkgrel for the Hyprland
  Arch ships, builds only what changed, and says so when there is nothing to build. Before, the pins had to be set by hand
  first; forgetting that made the flow skip both builds and still report "done". The alerts now just say to run it.

### Technical Details
- The flow (outside this repo) reads the versions from Arch's extra, the Hyprland commit from its release tag, and the pin from
  each upstream `hyprpm.toml`. It compares them with the `.BUILDINFO` of the published package, libraries included, and prints
  the upstream commits before building. A build made with other versions than Arch ships is taken out and nothing is published.
- Tested on copies with a fake build: new pin, Arch rebuild, library update, no pin yet, unfinished earlier run, wrong build,
  failed build, nothing to do. A real build through the new version has not run yet.
- `_commit` goes from 2a8d0b7 (main on 2026-10-05, when upstream had no 0.57 pin) to the `hyprpm.toml` pin 244cf68. Test-compiled
  against Hyprland 0.57.2-5: the plugin holds the same Hyprland commit as the installed headers.
- hyprglass already uses its 0.57.2 pin, so it stays as it is.

### Files Modified
- hypr-dynamic-cursors/PKGBUILD
- tools/upstream-watch.conf, tools/rebuild-triggers.conf
- CLAUDE.md

## 2026.12.24

### What Changed
- **sparklines-git v1.0.2: security fix.** Input that is not a number could make it run commands; it now refuses it.
- **flameshot-git and sparklines-git rebuild themselves.** `tools/auto-build.sh` checks their upstream every 6 hours, builds,
  tests and publishes. Neither is in chaotic-aur, so users only got fixes when somebody built them by hand.
- **New `python-xcffib-kiro` (1.14.0-1): Qtile switches workspaces again.** Arch's python-xcffib 1.11.0 lacks a function Qtile
  calls to hide a window, so windows stayed on screen. On an installed Qtile system: `sudo pacman -S python-xcffib-kiro`.

- **The rebuild watch also alerts when Arch rebuilds Hyprland without a new version.** Arch went from 0.57.2-4 to 0.57.2-5 on 2026-12-16; our two plugins
  stopped matching and nothing warned, so a KiroTux ISO build failed on 2026-12-24.
- **caelestia-shell 2.5.0-2 and cachyos-pi-scan 2.0.1-2: ready for Arch dropping `gcc-libs`.** Arch removes that package with the next gcc
  release; after that, a package that depends on it can't be installed. Both now depend on `libgcc` and `libstdc++`.
- **The rebuild watch alerts when Arch really removes `gcc-libs`.** Three chaotic-aur packages we use still depend on it:
  python-materialyoucolor (Caelestia needs it), fastfetch-git and sddm-git.

### Technical Details
- `tools/rebuild-watch.sh`: new mode `build` = `version` with the pkgrel; the hyprland line uses it. Tested on a copy: 0.57.2-4 → -5 alerts, -5 → -5 is quiet,
  0.57.1-3 → 0.57.2-5 alerts.
- `tools/auto-build.sh`, user timer `kiro-auto-build.timer` (15 min after login, then every 6 hours). sparklines builds at every
  new commit, flameshot at most once in 7 days (10 to 20 commits a month).
- Before publishing: the version must be newer than the published one, and the new program must run in the chroot it was built
  in. A bad build is taken out of nemesis_repo again and alerts through the rebuild watch (mail + Seen).
- It waits when another build or publish runs, when nemesis_repo holds unpublished work, and on Saturday (the weekly history
  squash). It alerts after two days of waiting.
- Two desktop notifications: when a build starts, and when the new package is live on GitHub Pages (not just pushed).
  Each has its own sound (`sound-file` hint, ocean sound theme).
- The alert of `tools/rebuild-watch.sh` plays a sound too, each time it comes back until Seen.
- The missing call is `UnmapWindowUnchecked` (qtile issue 6159); xcffib 1.14.0 has it again. Compared on one VM: 1.11.0 does not
  switch and logs the AttributeError, 1.14.0 switches and hides the window.
- Own name, because `extra` comes before `nemesis_repo` in pacman.conf: a package with Arch's name would never be installed.
- Source is the PyPI release, whose bindings are already generated, so Arch's older haskell-xcffib generator is not involved.
- `tools/rebuild-triggers.conf`: a new Arch python-xcffib (drop ours at 1.14.0 or newer) and a new Python minor version.
- gcc-libs: both programs link only `libgcc_s.so.1` and `libstdc++.so.6` from the old package. These two were the only packages in our
  three repos that named it. For caelestia-shell it is a patch, because its recipe comes from the AUR.
- `tools/rebuild-watch.sh`: new mode `removed`, which ignores updates and alerts once when the package leaves core and extra.
  Tested on a copy: update is quiet, removal alerts once, the next run stays quiet.

### Files Modified
- `tools/auto-build.sh`, `tools/rebuild-watch.sh`, `tools/systemd/kiro-auto-build.{service,timer}`, `{flameshot-git,sparklines-git}/.build-state`, `CLAUDE.md`
- `patches/caelestia-shell/0002-kiro-libgcc-libstdcxx-instead-of-gcc-libs.patch` (new), `{caelestia-shell,cachyos-pi-scan}/PKGBUILD`, `{caelestia-shell,cachyos-pi-scan}/.build-state`
- `python-xcffib-kiro/PKGBUILD`, `python-xcffib-kiro/build.sh`, `packages.conf`, `tools/rebuild-triggers.conf`, `CHANGELOG.md`

## 2026.12.23

### What Changed
- **`snixembed-kiro` and `volctl-kiro` are gone.** pasystray (Arch extra) is the volume icon of every Kiro X11 tiling WM
  now. It needs no bridge, and snixembed crashed after some hours.

### Technical Details
- Removed from `packages.conf` and from nemesis_repo. Installed copies stay on existing systems and keep working.

### Files Modified
- `packages.conf`, `snixembed-kiro/`, `volctl-kiro/` (removed)

## 2026.12.20

### What Changed
- `wlroots0.18` 0.18.3-2: rebuilt against libdisplay-info 0.4 (soname 3 -> 4). 0.18.3-1 could no longer be
  installed, so kiro-dwl failed with "Could not resolve all dependencies" in the chroot.
- `velocitty-kiro` 1.1.3-1: on Velocitty 1.1.3, with the patch ready to offer upstream.
- New `velocitty-kiro` (1.1.2-1): Mint's terminal Velocitty with a "Background Opacity" setting, so the
  terminal of KiroTux Cinnamon can be see-through (Erik). The text stays solid.

### Technical Details
- wlroots0.18 is `aur-fixed`, so the pkgrel bump is a Kiro patch, `patches/wlroots0.18/0002-kiro-rebuild-libdisplay-info-0.4.patch`,
  re-applied on every sync. A rebuild at 0.18.3-1 kept the filename: installed systems and the chroot (which pulls
  wlroots0.18 from the published nemesis_repo) never saw it. The rebuild-watch text for libdisplay-info and libliftoff
  now says to raise pkgrel and publish nemesis_repo before flow-kiro-dwl.
- Arch extra/velocitty 1.1.2 PKGBUILD + `background-opacity.patch` (5 files, ~25 lines): gsettings key
  `org.x.velocitty background-opacity` (0.3-1.0, default 1.0) and a row in Preferences > Appearance > Palette.
  Below 1.0 only the VTE terminal draws its background, with alpha; the window, scroller, toolbarview and tabview
  go clear (with all of them at the alpha, the layers stacked and looked solid). At 1.0 nothing changes.
- `local` class in `packages.conf`; `provides`/`conflicts`/`replaces` velocitty, asked for by name (extra sits
  above nemesis_repo). Tested on a Cinnamon 6.8.5 VM: see-through at 0.85, live change to 1.0, the setting row.
- 1.1.2-2: one layer paints the see-through background, the window (with the opacity, the terminal's padding
  included); the terminal and the layers between draw none. 1.1.2-1 left the padding fully clear: a bright frame
  of wallpaper between the title bar and the text (Erik on picard, real hardware, X11).
- 1.1.3-1: rebased on Velocitty 1.1.3 (upstream only added translations; Arch extra is at 1.1.3 too, so 1.1.2
  was behind it). The patch is now the commit prepared as an upstream pull request to xapp-project/velocitty
  (`git format-patch`, code comments reworded for upstream); no behaviour change from 1.1.2-2.

### Files Modified
- `velocitty-kiro/{PKGBUILD,build.sh,background-opacity.patch,.build-state}`, `packages.conf`
- `wlroots0.18/{PKGBUILD,.build-state}`, `patches/wlroots0.18/0002-kiro-rebuild-libdisplay-info-0.4.patch`, `tools/rebuild-triggers.conf`

## 2026.12.14

### What Changed

- **hyprglass 1.3.0-1: upstream v1.3.0.** Adds adaptive contrast, which keeps text readable over the glass. It is
  off by default (`adaptive_contrast = 0.0`), so kiro-hyprland-impasto looks the same until a config turns it on.

### Technical Details

- `_commit` moves to `11c0dd6`, the commit upstream's `hyprpm.toml` now pins to Hyprland 0.57.2 (v1.3.0).
  The Makefile adds two new sources (`SurfaceContrast.cpp`, `ContrastMeter.cpp`) and needs no new dependencies.
  hypr-dynamic-cursors is unchanged, so `flow-hyprland-plugins` skips it.

### Files Modified

- `hyprglass/PKGBUILD`
- `CHANGELOG.md`

## 2026.12.07

### What Changed

- **hyprglass 1.2.0-3 and hypr-dynamic-cursors pkgrel 6: rebuilt for hyprgraphics 0.8.** Arch moved hyprgraphics
  0.7 → 0.8 and rebuilt Hyprland 0.57.2 against it (0.57.2-3). Hyprland refuses a plugin built against another
  major.minor of its libraries, so both plugins need a rebuild.

### Technical Details

- Only `pkgrel` is bumped. Hyprland is still 0.57.2, so both `_commit` pins stay. Flagged by `tools/rebuild-watch.sh`.

### Files Modified

- `hyprglass/PKGBUILD`
- `hypr-dynamic-cursors/PKGBUILD`
- `CHANGELOG.md`

## 2026.12.06

### What Changed

- **snixembed-kiro 0.3.3-2: the volume icon shows in awesome's tray.** volctl sends a `-symbolic` icon; GTK colours
  those with the tray's `_NET_SYSTEM_TRAY_COLORS` and falls back to black when the tray sets none. awesome's systray
  sets none, so the speaker was black on the black bar (riker test, 2026-12-06). snixembed now draws a symbolic icon
  white itself when the tray sets no colours; trays that set colours keep theirs.

### Technical Details

- New `symbolic-icons-white-without-tray-colors.patch` (proxyicon.vala + makefile): reads the tray manager's
  `_NET_SYSTEM_TRAY_COLORS` (owner of `_NET_SYSTEM_TRAY_S<n>`) with Xlib; if empty, `Gtk.IconInfo.load_symbolic` in
  white and `set_from_pixbuf`, redone on `size_changed` so a re-dock after an awesome restart stays white. Adds
  `gdk-x11-3.0` + `x11` to the Vala/C packages and `libx11` to depends.
- Tested live on riker before packaging: awesome tray white at login and after `awesome.restart()`.

### Files Modified

- `snixembed-kiro/PKGBUILD`, `snixembed-kiro/symbolic-icons-white-without-tray-colors.patch`, `packages.conf`

## 2026.12.05

### What Changed

- **New package `volctl-kiro`: volctl no longer crashes and drops its tray icon.** volctl 1.0.1 (chaotic-aur) died
  every day or so on the main dev machine, which emptied the volume icon from the bar. A gdb run caught the crash:
  SIGSEGV in libpulse's `pa_command_stream_suspended`, jumping into freed memory. Same bug as upstream
  [buzz/volctl#98](https://github.com/buzz/volctl/issues/98) ("volctl dies when the display is powered off": HDMI
  audio gets suspended). The patched build fixes it.

### Technical Details

- Cause: `Pulse::remove_stream` (`src/pulse/mod.rs`) cleared only the read callback of a peak-monitor stream, released
  the threaded-mainloop lock and only then dropped the stream. libpulse-binding's `Stream::drop` frees the callback
  closures without unsetting them in C, while the C `pa_stream` stays alive until the server confirms the
  disconnect, so a SUSPENDED event in that window called a freed closure. Dropping outside the lock also raced the
  pulse thread (second crash form: `Assertion 'e->mainloop->n_enabled_defer_events > 0' failed`).
- Fix (`fix-stream-removal-use-after-free.patch`): take the lock first, remove the entry, clear both the read and the
  suspended callback, disconnect, drop the stream, then unlock.
- Test: six loops of `paplay --volume=0` with random timeouts (sink inputs come and go) plus `pactl suspend-sink`
  toggles on the default sink. Stock 1.0.1 died in 1 s, 15 s and 8 s; the patched build survived 3 × 180 s.
- `local` class: hand-authored PKGBUILD from the AUR one plus the patch; pkgver bumped by hand. provides/conflicts
  `volctl`; `replaces=(volctl)` fires because nemesis_repo sits above chaotic-aur (unlike `snixembed-kiro` behind
  extra). No orphan artifact: volctl left nemesis_repo on 2026-11-27.
- Built (`volctl-kiro-1.0.1-1-x86_64.pkg.tar.zst` in nemesis_repo), `.build-state` committed, installed on the
  main dev machine, where it replaced chaotic-aur volctl.

### Files Modified

- `volctl-kiro/PKGBUILD`, `volctl-kiro/build.sh`, `volctl-kiro/fix-stream-removal-use-after-free.patch` (new)
- `packages.conf`
- `CHANGELOG.md`

## 2026.11.28

### What Changed
- **Hyprland plugins rebuilt for hyprgraphics 0.7** (hyprglass 1.2.0-2, hypr-dynamic-cursors pkgrel 5). After
  Arch's hyprgraphics 0.6 → 0.7 update, kiro-hyprland-impasto showed two black error bars at login: dynamic-cursors
  "version mismatch", hyprglass "libhyprgraphics.so.5: cannot open shared object file". Seen on riker.
- **The on-box rebuild hook now also catches library updates.** It fired only on `hyprland` and only checked the
  Hyprland commit, so a library bump with the same Hyprland slipped past it. It now also fires on aquamarine,
  hyprutils, hyprgraphics, hyprcursor and hyprlang, and rebuilds when their major.minor differs from the build.
- **rebuild-watch** alerts on those five libraries too.
- **rebuild-watch: three more triggers and a "removed" alert.** An audit of which compiled nemesis_repo packages link
  unwatched Arch libraries added `fcft` and `libinput` (kiro-dwl) and `hunspell` (qt5-virtualkeyboard). A trigger
  that Arch drops from core and extra now raises one alert instead of a log line nobody reads.
- **wlroots0.18 restored.** dc4c505 (2026-11-17) removed it as "only used by sway-scroll", but kiro-dwl depends on it
  (dwl 0.7 pins wlroots-0.18) and Arch dropped it in September, so kiro-dwl could not be installed. Recipe, werror
  patch, `packages.conf` class/note and its `libdisplay-info` / `libliftoff` triggers are back; `.build-state` left
  out so the next `build.sh` builds it.

### Technical Details
- The removed alert records `removed` as the trigger's fingerprint in `seen`, so it fires once; tested on a scratch
  copy of the state (first run: one alert, second run: none).
- Hyprland's `PluginAPI.hpp` checks `<commit>_aq_<x.y>_hu_<x.y>_hg_<x.y>_hc_<x.y>_hlg_<x.y>`, computed at runtime, so the
  string cannot be grepped from the `.so`. `package()` writes the libraries' major.minor (from `pacman -Q`) to
  `/usr/src/<pkgname>/.built-against`; the rebuild script compares that with the installed ones and rewrites it
  after a successful rebuild. A package without the file (older pkgrel) gets rebuilt once.
- Tested on riker (Impasto SSD): both scripts rebuilt the plugins, a second run was silent, and `hyprctl plugin load`
  loaded both into the running Hyprland 0.57.2.
- `_commit` unchanged (same Hyprland 0.57.2); hook/script `sha256sums` updated.

### Files Modified
- `hyprglass/PKGBUILD`, `hyprglass/90-hyprglass-rebuild.hook`, `hyprglass/hyprglass-rebuild.sh`
- `hypr-dynamic-cursors/PKGBUILD`, `hypr-dynamic-cursors/90-hypr-dynamic-cursors-rebuild.hook`,
  `hypr-dynamic-cursors/hypr-dynamic-cursors-rebuild.sh`
- `tools/rebuild-triggers.conf`, `tools/rebuild-watch.sh`
- `wlroots0.18/`, `patches/wlroots0.18/` (restored), `packages.conf`
- `CLAUDE.md`

## 2026.11.27

### What Changed
- **blueberry and gnome-bluetooth removed:** chaotic-aur accepted #4638 and builds both, at the same versions as ours
  (1.4.8-2 and 3.34.5+r16+g61cfff1c-3). Kiro ships chaotic-aur enabled, so users get them from there and we no longer
  rebuild them.

### Technical Details
- gnome-bluetooth was only vendored because blueberry's `depends=(gnome-bluetooth)` had no other provider; chaotic-aur
  now ships both, so the pair leaves together. The blueberry/gnome-bluetooth notes in `packages.conf` (build order,
  chroot resolution) went with them; the `#commit=` → `aur-fixed` rule stays in `CLAUDE.md` as a generic line.
- nemesis_repo dropped the built packages the same day (482 → 480).

### Files Modified
- `blueberry/`, `gnome-bluetooth/` (removed)
- `packages.conf`
- `README.md`
- `CLAUDE.md`

## 2026.11.26

### What Changed
- **New package `cachyos-pi-scan`** (class `local`): the scan command of CachyOS's Package Installer, on its own. It
  reads an AUR PKGBUILD and its scripts (never runs them) and lists the lines worth a look: download-and-run, reading
  `~/.ssh` or browser data, unverified sources, `systemctl enable` in an install script, and more. Kiro's coming
  `kiro-aur-check` (kiro-system-files) runs it from paru's `PreBuildCommand`, so paru shows these lines before it
  builds an AUR package. The rules are CachyOS's work (GPL-3); we only package the command.

### Technical Details
- **Why `local`:** not on the AUR, built from upstream source (`github.com/CachyOS/packageinstaller`) pinned to the
  v2.0.1 tag commit `c372755`; upstream-versioned, so pkgver + `_commit` are bumped by hand on a new tag.
- Upstream's CMake configures the whole GUI app, so `makedepends` carries qt6-declarative, qt6-tools, appstream-qt
  and pacman, and CPM downloads fmt/spdlog/rapidyaml/backward-cpp during the build. Only
  `cmake --build --target cachyos-pi-scan` is built; the package installs `/usr/bin/cachyos-pi-scan` + LICENSE.
  Runtime: qt6-base + elfutils (900 KB binary, `ldd`: Qt6Core, libdw/libelf).
- `conflicts=cachyos-packageinstaller` — CachyOS's GUI package ships the same `/usr/bin` path.
- Licences: the scanner is GPL-3.0-or-later; backward-cpp, fmt and spdlog (MIT) are compiled in, so the package
  also installs upstream's `THIRD-PARTY.md` (their notices) next to the GPL text, and `license=` lists both.
- Trial-built outside the chroot (24 s) and run on three fixture PKGBUILDs: clean → exit 0, unverified source +
  `systemctl enable` → exit 1 (warnings), `curl | bash` + `~/.ssh` → exit 2 (danger).
- `bash 1-build-all-packages.sh --check`: `REBUILD NEEDED (<none>-<none> → 2.0.1-1)`. **Not built yet**
  (makechrootpkg needs interactive sudo); `.build-state` to be committed with that build. No older artifact in
  nemesis_repo.

### Files Modified
- `cachyos-pi-scan/PKGBUILD`, `cachyos-pi-scan/build.sh` (new), `packages.conf`

## 2026.11.21

### What Changed
- **New package `snixembed-kiro`: the scroll wheel works on the volctl tray icon again.** volctl 1.x (rebuilt
  2026-11-20) only offers an SNI icon, so on dwm-style XEmbed trays it goes through snixembed. Stock snixembed 0.3.3
  forwards `Scroll(0)` for every wheel click, so volctl never changes the volume. The patched build sends one notch
  per click and adds up smooth-scroll deltas for touchpads.
- **chwd retired.** The Kiro ISO stopped shipping it on 2026-11-03, when `kiro-hwd` (Kiro's own NVIDIA picker, which
  mirrors only chwd's PCI ID lists) replaced it in the installer. The patched 1.23.0 build had no users left, and it
  could never move up: upstream 1.24.0 through 1.25.0 still link `chwd-kernel` against
  `alpm_pkg_get_installed_db()`, which Arch's libalpm doesn't have. Both Kiro patches (nvidia-open via DKMS, the
  convertible chassis type 31) went with it; the second is upstream since 86a0dbd anyway.

### Technical Details
- `snixembed-kiro/` is Arch's `extra/snixembed` 0.3.3-2 recipe (tag 0.3.3, the two upstream cherry-picks and the
  overlinking patch) plus `scroll-forward-notch.patch` for `src/proxyicon.vala` `on_scroll()`. GDK only fills
  `delta_x`/`delta_y` for SMOOTH events, so UP/DOWN/LEFT/RIGHT now send -1/+1 (GDK sign: up and left negative), and
  SMOOTH deltas are summed until a whole notch. Measured before the fix: 606 Scroll calls over the bus, all delta 0.
- Renamed with `provides`/`conflicts`/`replaces=(snixembed)` because `[extra]` sits above `[nemesis_repo]` in
  pacman.conf and would shadow a same-named package. `replaces=` does NOT migrate installed systems either: pacman
  stops at the first repo with the same name (`extra/snixembed`) and never sees it (checked on hq). Users get it by
  name: ATT and the kiro-iso-next edition blocks now ask for `snixembed-kiro`. Classified `local`.
  Drop it once a fixed upstream release reaches extra (upstream ticket: https://todo.sr.ht/~steef/snixembed/19).
- Recipe dir `chwd/` removed, its `local` class and pin note dropped from `packages.conf`, and `chwd` taken out of
  the `pacman` soname trigger in `tools/rebuild-triggers.conf` (`libpamac-aur` and `pamac-aur` stay).
- `chwd-1.23.0-2` removed from nemesis_repo the same day. Installed systems that have it keep it; the `[cachyos]`
  repo still carries upstream chwd for anyone who wants it.

### Files Modified
- `snixembed-kiro/` (new: `PKGBUILD`, `build.sh`, `avoid-massive-overlinking-by-using-gcc.patch`,
  `scroll-forward-notch.patch`)
- `chwd/` (removed)
- `packages.conf`
- `tools/rebuild-triggers.conf`
- `CHANGELOG.md`

## 2026.11.20

### What Changed
- python-pywal16 removed: chaotic-aur builds the same version (1:3.8.15-1), and since nemesis_repo is listed first in
  pacman.conf our copy was shadowing it. Users now get pywal16 updates from chaotic-aur.

### Technical Details
- Package dir and the Kiro local delta `patches/python-pywal16/0001-kiro-replaces-python-pywal.patch` deleted, its
  `packages.conf` class and note dropped, and the `python` minor trigger removed from `tools/rebuild-triggers.conf`
  (pywal16 was its only rebuild). chaotic-aur's build has no `replaces=('python-pywal')`, so the old pywal is no
  longer auto-swapped on -Syu. CLAUDE.md now lists caelestia-shell as the only local delta.

### Files Modified
- `python-pywal16/`, `patches/python-pywal16/` (removed)
- `packages.conf`
- `tools/rebuild-triggers.conf`, `tools/rebuild-watch.sh`
- `CLAUDE.md`

## 2026.11.18

### What Changed
- Six packages removed because chaotic-aur builds them now: caelestia-cli (#4443), cpuid (#4622),
  ttf-material-design-iconic-font (#4627), ttf-rubik-vf (#4631), volctl (#4621) and wvkbd (#4616). Kiro ships
  chaotic-aur enabled, so users get them from there, and we no longer rebuild them.
- ckb-next-git removed for the same reason (#4597); chaotic-aur ships the same build (1:0.6.2.r164.ge22eaf2f-1).
- pacman-hook-kernel-install removed for the same reason (#4626); chaotic-aur ships the same build (0.16.0-1).

### Technical Details
- Chaotic-aur ships the same versions as ours, except wvkbd (0.21-1, ours 0.20-1) and volctl (1.0.1-1). Package dirs
  deleted and their `packages.conf` classes dropped, along with the volctl stale-artifact note. caelestia-shell still
  depends on caelestia-cli and ttf-rubik-vf; the build chroot has chaotic-aur enabled, so they resolve from there
  (note in `packages.conf` updated). None of them had rebuild-watch triggers; ckb-next-git is dropped from the qt6-base
  trigger in `tools/rebuild-triggers.conf`.

### Files Modified
- `caelestia-cli/`, `cpuid/`, `ttf-material-design-iconic-font/`, `ttf-rubik-vf/`, `volctl/`, `wvkbd/`, `ckb-next-git/`,
  `pacman-hook-kernel-install/` (removed)
- `packages.conf`
- `README.md`
- `tools/rebuild-triggers.conf`, `tools/rebuild-watch.sh`

## 2026.11.17

### What Changed
- hyprglass 1.2.0 for Hyprland 0.57.2 (what Arch ships now). The rebuild watch flagged the new upstream pin;
  without this rebuild the glass effect in kiro-hyprland-impasto depends on the on-box hook.
- sway-scroll removed: chaotic-aur builds it now (request #4009), so Kiro users get it from there and we no
  longer rebuild it on every libdisplay-info / libliftoff soname bump.
- wlroots0.18 removed too: sway-scroll was its only user, and EOL wlroots 0.18 needed a Kiro patch to build at all.

### Technical Details
- `_commit` set to `56714382` (tag v1.2.0), the `hyprpm.toml` pin for Hyprland commit `11cbc6c5` (v0.57.2);
  `pkgrel` reset to 1 for the new pkgver. hypr-dynamic-cursors is unchanged: its `hyprpm.toml` still has no
  0.57.x pin.
- sway-scroll: package dir deleted, its `packages.conf` class dropped, and the two rebuild-watch triggers
  (libdisplay-info, libliftoff) now name only wlroots0.18. chaotic-aur's sway-scroll (1.12.21-1, same version
  as ours) vendors its own wlroots, so nothing we ship needs wlroots0.18 for it any more.
- wlroots0.18: package dir, `patches/wlroots0.18/` (`-D werror=false`), its `packages.conf` class and note, both
  rebuild-watch trigger lines and the CLAUDE.md local-delta mention all removed.

### Files Modified
- `hyprglass/PKGBUILD`
- `sway-scroll/` (removed)
- `packages.conf`
- `tools/rebuild-triggers.conf`, `tools/rebuild-watch.sh`
- `wlroots0.18/`, `patches/wlroots0.18/` (removed)
- `CLAUDE.md`

## 2026.11.13

### What Changed
- The rebuild watch also tells Erik when a project we vendor into a package releases a new version. impasto v0.6.1
  came out unnoticed (found by chance in a video); a new impasto release now sends the same mail and Seen
  notification as an Arch update, with a link to the release notes.
- It also watches the two Hyprland plugins upstream: when hyprglass or hypr-dynamic-cursors adds a pin to its
  `hyprpm.toml` (a plugin commit for a new Hyprland), Erik gets the same mail + Seen alert naming the new pin.
  The existing `hyprland` trigger covers the Arch side; this covers "the plugin can now be rebuilt".

### Technical Details
- New data file `tools/upstream-watch.conf` (`name | kind | source | rebuild | what to do`). Kind `release`
  (impasto → kiro-hyprland-impasto): `check_release()` reads the GitHub URL and `tag:` line from the vendoring
  repo's `UPSTREAM` file and compares with `releases/latest` (unauthenticated API; a failed call only warns).
  Kind `pins` (hyprglass, hypr-dynamic-cursors): `check_pins()` fetches `hyprpm.toml` from the default branch,
  keeps its `commit_pins` in file order in `~/.local/state/kiro-rebuild-watch/pins/<name>` (first run records
  silently), compares on the two commits only (a reworded comment is no change) and alerts on added pins, labelled
  with the previous and new newest pin comments.
- One alert per release: the id is `<name>-<tag>`, skipped when already in `pending/` or `acked/`. The bump itself
  ends it, since `UPSTREAM` then names the new tag. Pins alert once per change (the saved list is updated).
- Checked HQ first: no existing upstream watch for the plugins (only the Arch `hyprland` trigger and the on-box
  rebuild hook), so nothing is doubled.
- Alerts carry `source=arch|upstream` (old pending files default to arch); mail and notification open with
  "Upstream released" and give the release-notes URL instead of a library change.
- Tested in an isolated copy (own state dir, no mail, no notification): real impasto "up to date", a fake v0.6.0
  entry alerted once and was skipped on the second run; pins recorded 14 + 40, a removed hyprglass pin came back
  as one alert ("hyprland 0.56.2 -> hyprglass v0.11.0" -> "hyprland 0.57.0 -> hyprglass v1.1.1"), then quiet.
  `bash -n` + `shellcheck -S warning` clean.

### Files Modified
- `tools/rebuild-watch.sh`, `tools/upstream-watch.conf` (new), `CLAUDE.md`, `CHANGELOG.md`

## 2026.11.11

### What Changed
- `hyprglass` and `hypr-dynamic-cursors` (pkgrel 4) now rebuild themselves on the user's system. When Arch updates
  Hyprland before our rebuilt plugins are out, a pacman hook compiles the plugin against the new Hyprland during
  the same update, so the glass effect and shake-to-find keep working after the next login instead of staying off
  until our packages arrive.
- Both packages now depend on `gcc`, `make` and `pkgconf` (already on the impasto ISO).
- Our own rebuild on every Hyprland update stays as it was: the ISO needs it, and so does any Hyprland release the
  pinned plugin source no longer compiles against.

### Technical Details
- Each package ships its source at `_commit` in `/usr/src/<pkgname>/` (`git archive HEAD`, no `.git`), a hook
  `90-<pkgname>-rebuild.hook` (`Type = Package`, Install + Upgrade, targets `hyprland` and the plugin itself,
  `PostTransaction`) and `/usr/share/libalpm/scripts/<pkgname>-rebuild`.
- Stale test: the `.so` holds the Hyprland commit as plain text, so the script greps it for `GIT_COMMIT_HASH` from
  `/usr/include/hyprland/src/version.h` (shipped by the `hyprland` package). Match: silent exit, which is the case
  whenever the rebuilt package comes in the same transaction, and during ISO builds.
- Mismatch: copy the source to a `mktemp -d`, `make` as `nobody` through `runuser`, check the new `.so` holds the
  commit, `install -s -m755` over the packaged file (new inode, so a running session keeps its loaded copy). Output
  goes to `/var/log/kiro-hyprland-plugins/<pkgname>.log`. Missing compiler or failed build: one or two plain lines,
  old `.so` untouched. The script has no `set -e` and always exits 0, so it cannot fail a pacman transaction.
- hyprglass's script gets `HYPRGLASS_VERSION` from `pkgver` (substituted in `package()`), so `hyprctl plugin list`
  shows the same version as the packaged build and the Makefile never looks for `.git`.
- Tested with real pacman transactions as root in a libvirt VM (KiroTux install, Hyprland 0.57.2): install with
  matching plugins (hook silent), commit blanked in both `.so` then `pacman -S hyprland` (both rebuilt, 41 s for the
  whole transaction on 5 cores, commit back in both files, no temp dir left), broken source (warning, transaction
  rc 0, old `.so` byte-identical), package reinstall restores it.
- Tested on picard (Hyprland Impasto session running, 8 cores): upgrade 3 → 4 with the hook silent, commit blanked
  then `pacman -S hyprland` rebuilt both in 37 s, and `hyprctl plugin unload` + `load` of both on-box builds answered
  `ok` in the running session, which kept running.
- Known and accepted: after an on-box rebuild `pacman -Qkk` reports the `.so` as modified until the next package
  update.

### Files Modified
- `hyprglass/PKGBUILD`, `hypr-dynamic-cursors/PKGBUILD`
- `hyprglass/90-hyprglass-rebuild.hook`, `hyprglass/hyprglass-rebuild.sh` (new)
- `hypr-dynamic-cursors/90-hypr-dynamic-cursors-rebuild.hook`, `hypr-dynamic-cursors/hypr-dynamic-cursors-rebuild.sh` (new)
- `CLAUDE.md`, `CHANGELOG.md`

## 2026.11.09

### What Changed
- Four AUR packages for the coming KiroTux Hyprland Caelestia edition: `caelestia-shell` 2.5.0 (the desktop shell),
  `caelestia-cli` 1.1.3 (its control CLI), `qt6-m3shapes-git` (Material 3 shapes library the shell links) and
  `ttf-rubik-vf` (its UI font). None is in extra, chaotic-aur or cachyos (checked 2026-11-09).
- `caelestia-shell` carries a Kiro patch: it depends on `quickshell>=0.3.2` from extra instead of `quickshell-git`.
- Rebuild watch: a Qt minor bump now also asks for `qt6-m3shapes-git` + `caelestia-shell`; a libqalculate soname bump
  asks for `caelestia-shell`.
- Not built yet (needs the gpg passphrase and sudo). The build chroot reads nemesis_repo from GitHub Pages and
  `build.sh` doesn't refresh the repo db, so they build in two layers with a publish in between: (1) qt6-m3shapes-git,
  ttf-rubik-vf, caelestia-cli, then `~/EDU/nemesis_repo/up.sh` and wait for Pages; (2) caelestia-shell (needs all three
  as depends), then publish again. `1-build-all-packages.sh` publishes only at the end, so one run can't do it.

### Technical Details
- Classes: `caelestia-cli` and `caelestia-shell` are release tarballs with sha256 pins, `ttf-rubik-vf` pins a
  `_commit` for raw font files: all `aur-fixed`. `qt6-m3shapes-git` is a rolling `git+` source: `aur-vcs`, upstream
  `https://github.com/soramanew/m3shapes.git` (HEAD).
- Why the quickshell patch is safe: v2.5.0's `flake.lock` pins quickshell `2d3b3e9` (2026-08-29), and
  `git merge-base --is-ancestor 2d3b3e9 v0.3.2` is true (v0.3.2 tagged 2026-10-08, the version extra ships). The
  `-git` dependency would have conflicted with `quickshell` on the DMS/impasto editions. Recheck on every bump.
- `--check` reports `caelestia-shell: AUR tree differs — would sync`, as it does for python-pywal16 and wlroots0.18:
  it diffs the raw AUR PKGBUILD against the patched one. A real sync replays the patch and ends in the same file.
- No `.build-state` seeded; no older artifacts in nemesis_repo.
- `hyprglass` and `hypr-dynamic-cursors` pkgrel 2 → 3: the 13:57 rebuild against Hyprland 0.57.2 (commit `11cbc6c`)
  kept the old version, so installed systems never saw it and kept the 0.57.1 `.so` (picard: dynamic-cursors off).
  Neither upstream `hyprpm.toml` has a 0.57.2 pin yet; the current `_commit`s build clean against it.
- New hand-written flow `~/.bin/flow-hyprland-plugins`: builds both plugins (one chroot update), then runs this
  repo's `up.sh` and nemesis_repo's `up.sh` once. CLAUDE.md's Hyprland plugins section now names it.

### Files Modified
- `hyprglass/PKGBUILD`, `hypr-dynamic-cursors/PKGBUILD` (pkgrel 3), `CLAUDE.md`
- `caelestia-cli/`, `caelestia-shell/`, `qt6-m3shapes-git/`, `ttf-rubik-vf/` (new: PKGBUILD, .SRCINFO, build.sh, AUR extras)
- `patches/caelestia-shell/0001-kiro-quickshell-from-extra.patch` (new)
- `packages.conf`, `tools/rebuild-triggers.conf`, `CHANGELOG.md`

## 2026.11.05

### What Changed
- New **rebuild watch** (`tools/rebuild-watch.sh`, user timer `kiro-rebuild-watch.timer`). Some of our packages are
  compiled against Arch libraries and break when Arch updates them: the two Hyprland plugins on every Hyprland
  release, pamac and chwd on a libalpm bump, calamares on Qt, kpmcore, boost, icu or yaml-cpp, sway-scroll and
  wlroots0.18 on libdisplay-info or libliftoff, python-pywal16 on a new Python. Users waited for these rebuilds
  until someone noticed. The watch notices for us: an email plus a desktop notification "Time to build: …" with a
  **Seen** button, shown again 1 min after login and every 30 min until Seen is clicked. Notify only; the rebuild
  stays manual.

### Technical Details
- Arch versions come from a private copy of the pacman databases (`fakeroot pacman -Sy --dbpath`, the
  `checkupdates` trick) in `~/.cache/kiro-rebuild-watch/db`: no root, the system database is never touched. Each
  trigger is looked up in `core/` then `extra/`, so a Kiro or third-party repo never shadows Arch's version.
- `tools/rebuild-triggers.conf` holds the triggers (`trigger | mode | rebuild | what to do`). Modes: `version`
  (pkgver), `minor` (major.minor) and `soname` (the `lib*.so=` entries in Provides; falls back to `minor` when a
  package provides no sonames, like kpmcore and qt6-base). A soname alert also records the library change itself
  (`libalpm.so=15-64 -> libalpm.so=16-64`), because a soname bump can come without a visible version change.
- State lives in `~/.local/state/kiro-rebuild-watch/` (`seen`, `pending/`, `acked/`). The first run only records the
  current versions. An alert is mailed once (retried while mail fails) and stays pending until Seen.
- Each notification runs in its own transient unit (`systemd-run --user --unit=kiro-rebuild-ack-<id>`): the oneshot
  service would kill a waiting `notify-send --wait` on exit, and the fixed unit name keeps a notification that is
  still on screen from being shown twice. xfce4-notifyd closes a notification on a click on its body or X without an
  action, so only the Seen button counts as confirmation. Text is XML-escaped for the notification markup.
- Mail goes out through `curl` over smtps to Gmail with an app password from
  `~/.config/kiro-rebuild-watch/mail.conf` (0600, never in the repo). The password reaches curl through a config on
  a pipe (`-K <(printf …)`), so it never shows in `ps`. A missing or incomplete mail.conf means notification only.
- `1-build-all-packages.sh` and `copy-files-to-all-folders.sh` skip `tools/`, like `patches/`: it is not a package.
- Tested in throwaway state folders with a stubbed `systemd-run`: seeding, a faked older Hyprland and libalpm,
  mail skipped without config, `--ack`, `--status`; then enabled for real and seeded.

### Files Modified
- tools/rebuild-watch.sh (new)
- tools/rebuild-triggers.conf (new)
- tools/systemd/kiro-rebuild-watch.service (new)
- tools/systemd/kiro-rebuild-watch.timer (new)
- 1-build-all-packages.sh
- copy-files-to-all-folders.sh
- CLAUDE.md

## 2026.11.04

### What Changed
- `hyprglass` and `hypr-dynamic-cursors` rebuilt for Hyprland 0.57.1 (pkgrel 2, same source commits). After the
  Hyprland update, dynamic-cursors refused to load: "version mismatch", built against 0.57.0's commit.

### Technical Details
- A Hyprland plugin embeds the exact Hyprland commit hash and is refused on any other build, patch releases
  included. Neither upstream lists a 0.57.1 pin in `hyprpm.toml` yet, so the commits stay; only the rebuild changes.

### Files Modified
- hyprglass/PKGBUILD
- hypr-dynamic-cursors/PKGBUILD

## 2026.11.03

### What Changed
- Two Hyprland plugins for the Kiro Hyprland Impasto edition, built here because neither is on the AUR:
  `hyprglass` (liquid-glass windows) and `hypr-dynamic-cursors` (shake the pointer to find it). They replace the
  per-user `hyprpm` build that upstream impasto uses.

### Technical Details
- Both are `local` class with hand-set versions, pinned to an exact upstream commit: hyprglass v1.1.1 (its
  `hyprpm.toml` pin for Hyprland 0.57.0) and dynamic-cursors main HEAD 2a8d0b7 (no 0.57.0 pin upstream yet, so its
  first chroot build is also the check that it compiles against 0.57.0).
- The `.so` goes to `/usr/lib/hyprland-plugins/`, where kiro-hyprland-impasto's `hyprland.lua` loads it with
  `hl.plugin.load()` when installed. The hyprglass item helper is embedded in `hyprglass.so`, so one file ships.
- `build.sh` is copied from the root template into the two dirs only (not `copy-files-to-all-folders.sh`).

### Files Modified
- hyprglass/PKGBUILD, hyprglass/build.sh (new)
- hypr-dynamic-cursors/PKGBUILD, hypr-dynamic-cursors/build.sh (new)
- packages.conf, CLAUDE.md

## 2026.10.25

### What Changed
- **Retired `noctalia-git`.** Nothing used it. The two KiroTux Noctalia editions and their packages
  (`kiro-noctalia`, `kiro-hyprland-noctalia`, `kiro-niri-noctalia`, `kiro-hyprland-noctura`) depend on `noctalia`,
  which pacman takes from [extra] (5.3.0) ahead of nemesis_repo. The package in nemesis_repo was also broken: its
  published version `.r5623.gf7f767034-1` lost the `5.x` prefix. chaotic-aur still carries a `noctalia-git` for
  anyone who wants a bleeding-edge build.
- **`python-pywal16` now replaces `python-pywal`.** The AUR package only provides and conflicts with `python-pywal`,
  and pacman never swaps an installed package for that alone. Installed Kiro systems stayed on the archived pywal 3.3
  after `-Syu`. With `replaces`, pacman offers the swap on the next update.

### Technical Details
- `noctalia-git/` removed, along with its three `packages.conf` entries (class, upstream URL, upstream ref).
  `PKG_UPSTREAM_REF` is now empty; `build.sh` falls back to `HEAD`. The package and its signature were deleted from
  `nemesis_repo` and the database was rebuilt.
- New Kiro local delta `patches/python-pywal16/0001-kiro-replaces-python-pywal.patch`, applied by `aur-sync.sh` after
  each sync, so the AUR tree stays untouched. It is applied to `python-pywal16/PKGBUILD` now.
- The version stays `1:3.8.15-1`, so `python-pywal16/.build-state` was deleted: without it `build.sh` reports
  `REBUILD NEEDED` and rebuilds the package. The rebuilt package keeps the same filename and overwrites the old one in
  `nemesis_repo`. `repo-add` writes the new `replaces` into the database, and that is what `-Syu` reads.
- Editions that depend on `python-pywal` (kiro-sway, scroll, river, labwc, mango) are still satisfied through
  `provides`.

### Files Modified
- `patches/python-pywal16/0001-kiro-replaces-python-pywal.patch` (new)
- `python-pywal16/PKGBUILD`, `python-pywal16/.build-state` (removed)
- `packages.conf`, `CLAUDE.md`
- `noctalia-git/` (removed)

## 2026.10.22

### What Changed
- **Added `python-pywal16` 3.8.15, the maintained fork of pywal.** The original pywal was archived on 2024-04-26;
  its last release (3.3.0, in `nemesis_repo` as `python-pywal`) fails on flat wallpapers ("Imagemagick couldn't
  generate a suitable palette"), so a Variety recolour did nothing for about 1 in 25 wallpapers. pywal16 keeps the
  same `wal` command and `~/.cache/wal/colors.sh`, and recoloured every test wallpaper on two bare-metal wayfire
  installs, the failing one included. First user: `kiro-wayfire`; the other pywal editions follow later.

### Technical Details
- Class **`aur-fixed`**: the AUR `source=` is the GitHub release tarball (`archive/refs/tags/$pkgver.tar.gz`) pinned
  by `sha256sums`, so the AUR `pkgver` is an honest rebuild signal. No `PKG_UPSTREAM` entry.
- `epoch=1`, `provides`/`conflicts` `python-pywal`: installing it replaces the old package on user systems.
- Tree landed through `~/.cache/kiro-aur/python-pywal16` (`PKGBUILD`, `.SRCINFO`, `.gitignore`), no local delta;
  `build.sh` copied verbatim. `--check`: `REBUILD NEEDED (version <none>-<none> → 3.8.15-1)`.
- Built the same day (Erik): `python-pywal16-1:3.8.15-1-any.pkg.tar.zst` in `nemesis_repo`, `.build-state` committed.
- `python-pywal` 3.3.0 stays in `nemesis_repo` (not built from this repo, still needed by kiro-sway, scroll, river,
  labwc and mango): no orphan.

### Files Modified
- `python-pywal16/PKGBUILD`, `python-pywal16/.SRCINFO`, `python-pywal16/.gitignore`, `python-pywal16/build.sh` (new)
- `packages.conf`: `[python-pywal16]="aur-fixed"`

## 2026.10.04

### What Changed
- **Added `wvkbd` 0.20, an on-screen keyboard for wlroots compositors.** The KIROTUX Wayland ISOs dropped
  `onboard`, which is X11-only and never appears on Hyprland/niri/wayfire. `wvkbd` is the Wayland
  replacement for the desktop session. The login screen keeps its own keyboard (`qt5-virtualkeyboard`).
  `wvkbd` is AUR-only and isn't in Arch, chaotic-aur or cachyos, so it has to be built here for the ISOs
  to install it from `nemesis_repo`.

### Technical Details
- Class **`aur-fixed`**: the AUR `source=` is a release tarball from sr.ht
  (`archive/v$pkgver.tar.gz`) pinned by `sha512sums`, so the AUR `pkgver` is an honest rebuild signal.
  No `PKG_UPSTREAM` entry is needed.
- The tree was landed through the `~/.cache/kiro-aur/wvkbd` clone as `aur-sync.sh` does it: `PKGBUILD` +
  `.SRCINFO`, no local delta. `build.sh` was copied verbatim.
- `--check` reports `wvkbd: REBUILD NEEDED (version <none>-<none> → 0.20-1)`.
- **Build pending:** `makechrootpkg` needs interactive sudo, so the build wasn't run in this session.
  `wvkbd/.build-state` is absent on purpose and gets committed with the first green build.
- There was no earlier artifact in `nemesis_repo`, so there is no orphan to clean up.

### Files Modified
- `wvkbd/PKGBUILD`, `wvkbd/.SRCINFO`, `wvkbd/build.sh` (new)
- `packages.conf`: `[wvkbd]="aur-fixed"`

## 2026.09.28

### What Changed
- **Dropped Miracle from Kiro entirely: `mir`, `miracle-wm-git` and `wasmedge` are gone from this
  repo.** The `miracle-wm-git` build failed at link time: the `mir-2.28.0-1` in `nemesis_repo` was
  built against boost 1.91 and the chroot now has `boost-libs 1.92.0`, so `libmirserver.so` /
  `libmirplatform.so` could not resolve `libboost_program_options.so.1.91.0`. The forced `mir`
  rebuild then failed before compiling anything: its `makedepends` lists `wlcs`, which is AUR-only
  and no longer resolves in any repo the chroot uses. Rather than patch around a vendored display
  server that silently breaks on every boost soname bump, Miracle was removed from ATT, the repo and
  all public copy.
- `wasmedge` existed here only to satisfy miracle-wm's `depends=(wasmedge)`; no other PKGBUILD in
  any build repo uses it, so it went with it.

### Technical Details
- `mir` is `aur-fixed` and its AUR version never moved, so `check_version` would never have rebuilt
  it on its own — the boost breakage was invisible until a dependent failed. `build.sh` has no
  `--force`; the rebuild was forced by deleting `mir/.build-state`.
- `packages.conf`: `mir`, `wasmedge` (aur-fixed) and `miracle-wm-git` (aur-vcs + its
  `PKG_UPSTREAM`) removed, along with the `mir` and `miracle-wm-git` notes. The `blueberry` note
  pointed at the mir note for its build-ordering explanation; it now states the reason itself.
- Artifacts removed from `nemesis_repo` separately (`mir`, `miracle-wm-git`, `kiro-miracle`,
  `wasmedge`, and the older `wasmedge-bin` stand-in).

### Files Modified
- `mir/`, `miracle-wm-git/`, `wasmedge/` — deleted
- `packages.conf`
- `CHANGELOG.md`

## 2026.09.18

### What Changed

- **Added `cpuid` to this repo.** Todd Allen's x86 CPUID dumper. An artifact
  (`cpuid-20260220-1`) was already sitting in `nemesis_repo/x86_64/`, but no source directory
  for it existed anywhere on the box — it had been built outside this flow and was four months
  stale against the AUR's `20260503-1`. It is now a first-class package dir here, so the normal
  sync/check/rebuild cycle keeps it current.
- **Added `volctl` to this repo.** Per-application volume control and OSD. Same story as cpuid:
  `volctl-0.9.5-1-any` was already in `nemesis_repo/x86_64/` with no source directory anywhere on
  the box, stale against the AUR's `1.0.0-2`. Arch itself does not ship it (`core`/`extra`/
  `multilib` all clean), so this repo is the right home for it.
- **Added `blueberry` to this repo.** Linux Mint's Bluetooth configuration tool, and the reason
  `gnome-bluetooth` is vendored here at all. Third package in a row found with an artifact already
  in `nemesis_repo/x86_64/` and no source directory anywhere on the box.

### Technical Details
- Class `aur-fixed`: `source=` is a plain `http://www.etallen.com/...src.tar.gz` tarball with a
  `sha256sums` pin — no `git+` line, so the AUR `pkgver` is the honest rebuild signal and no
  `PKG_UPSTREAM` entry is needed.
- The tree was pulled into `~/.cache/kiro-aur/cpuid` and rsynced in exactly as `aur-sync.sh`
  does it, so the cache is already warm and consistent for the next sync.
- `.build-state` deliberately left absent rather than seeded to the stale `20260220-1`: this repo
  has never built cpuid, and a plausible-but-false state file is worse than none — absent means
  "needs build", which is exactly true. `1-build-all-packages.sh --check` confirms:
  `cpuid: REBUILD NEEDED (version <none>-<none> -> 20260503-1)`.
- The new build will land as `cpuid-20260503-1-x86_64.pkg.tar.zst`, a **different filename** from
  the stale `20260220-1` artifact, so `build_package`'s overwrite does not replace it.
  `repo.sh` re-adds every file in `x86_64/`, leaving the superseded package orphaned in the repo
  and in git. It needs removing by hand, but only **after** a green build — deleting first would
  leave the repo with no cpuid at all if the build fails.
- **Built by Erik outside the agent session.** `build.sh` run from the agent stops at the chroot
  update — `arch-nspawn`/`makechrootpkg` need interactive sudo, which a non-interactive run cannot
  answer. Run with a real terminal it went green: `cpuid-20260503-1-x86_64.pkg.tar.zst` landed and
  was signed, `cpuid/.build-state` records `20260503-1 built=2026-09-18`, and the superseded
  `20260220-1` artifact has been removed from `nemesis_repo/x86_64/`.
- `volctl` is class `aur-fixed`: `source=` is a plain GitHub release tarball pinned with `b2sums`,
  no `git+` line, so no `PKG_UPSTREAM` entry is needed. Tree cloned to `~/.cache/kiro-aur/volctl`
  and rsynced in with `aur-sync.sh`'s excludes; `LICENSE`, `LICENSES/` and `REUSE.toml` ride along
  from the AUR as shipped. `build.sh` was dropped in with a surgical `cp` rather than
  `copy-files-to-all-folders.sh`, which would have rewritten all 22 package dirs.
- **volctl changed language and architecture upstream.** 0.9.5 was Python (`arch=any`); 1.0.0 is a
  Rust rewrite (`arch=(x86_64 aarch64)`, `makedepends=cargo`, `gtk4` + `gtk4-layer-shell`). So the
  new build lands as `volctl-1.0.0-2-x86_64.pkg.tar.zst` — a different filename *and* a different
  arch from the `0.9.5-1-any` artifact, which therefore is not overwritten. That stale pair
  (`.pkg.tar.zst` **and** its `.sig`) needs removing by hand after a green build, same ordering
  caveat as cpuid. Recorded in the `packages.conf` notes block.
- All five build deps resolve in `extra`/`core` today (gtk4 1:4.22.5, gtk4-layer-shell 1.3.0,
  glib2 2.88.3, cairo 1.18.4, libpulse 17.0), so nothing blocks the build but sudo.
- **Built by Erik outside the agent session**, for the same sudo reason as cpuid — `sudo -n true`
  fails on this box, and the agent's own `bash build.sh` stopped at
  `sudo: a terminal is required to read the password` having written nothing, which is the correct
  failure path. Run with a real terminal it went green: `volctl-1.0.0-2-x86_64.pkg.tar.zst` landed
  and was signed, and `volctl/.build-state` records `1.0.0-2 built=2026-09-18`.
- **The volctl orphan is cleared.** `volctl-0.9.5-1-any.pkg.tar.zst` and its `.sig` were removed
  from `nemesis_repo/x86_64/` after the green build, in that order — nothing outstanding.
- `volctl` was added with [/kiro-add-3party-package](/home/erik/.claude/commands/kiro-add-3party-package.md),
  the new command written the same day to codify the cpuid flow — this was its first real run.
- `blueberry` is class `aur-fixed`: plain GitHub tarball pinned with `sha256sums`, no `git+` line,
  so no `PKG_UPSTREAM` entry. **Unlike cpuid and volctl it is not stale** — the AUR is at `1.4.8-2`
  and so is the artifact already in the repo. The rebuild therefore lands under the *same*
  filename (`blueberry-1.4.8-2-any.pkg.tar.zst`) and `build_package` overwrites it in place, so
  there is no orphan to clean up. It still shows as `REBUILD NEEDED (<none>-<none> → 1.4.8-2)`,
  which is correct: this repo has never built it and needs one build to take ownership.
- **`blueberry` is why `gnome-bluetooth` must stay vendored.** Its `depends=(gnome-bluetooth)` can
  only be satisfied from `nemesis_repo`: Arch ships no package named `gnome-bluetooth` at all, only
  `gnome-bluetooth-3.0` (47.2), which does **not** `provides` it. Checked rather than assumed.
- `find | sort` builds `blueberry` (b) before `gnome-bluetooth` (g), so on a from-scratch repo the
  first blueberry build fails for want of it and succeeds on the next run — the same ordering
  hazard already documented for `mir` / `miracle-wm-git`. Noted in `packages.conf`.
- Its `depends=` also lists `rfkill` and `xapps`, neither of which is a real package name on Arch
  today. Both resolve through `provides` — `util-linux` provides `rfkill`, `xapp` provides
  `xapps` — so the PKGBUILD is **not** broken and must not be "fixed" with a local delta. Recorded
  in the notes block so the next reader does not re-investigate it.
- **All three dependency claims were verified against the build chroot's databases, not the
  host's** — `makechrootpkg` resolves inside `~/Documents/chroot-archlinux`, so a host-only check
  would have proved nothing. The chroot has `nemesis_repo` configured alongside
  `core`/`extra`/`chaotic-aur`/`cachyos`, and `gnome-bluetooth` resolves there from `nemesis_repo`
  specifically, not from chaotic-aur or cachyos.
- **Not built in this session**, same sudo wall as cpuid and volctl: `build.sh` reaches the chroot
  update and stops at `sudo: a terminal is required to read the password`. `.build-state` stays
  absent, which is the correct retry-next-run state.

### Files Modified
- `packages.conf` — classified `cpuid` as `aur-fixed`, classified `volctl` as `aur-fixed`, and
  added a notes-block entry for the volctl arch change
- `cpuid/PKGBUILD`, `cpuid/.SRCINFO` — new, synced from the AUR
- `cpuid/build.sh` — dropped in by `copy-files-to-all-folders.sh`
- `volctl/PKGBUILD`, `volctl/.SRCINFO`, `volctl/LICENSE`, `volctl/LICENSES/`, `volctl/REUSE.toml`,
  `volctl/.gitignore` — new, synced from the AUR
- `volctl/build.sh` — copied from the repo root
- `blueberry/PKGBUILD`, `blueberry/.SRCINFO`, `blueberry/LICENSE`, `blueberry/LICENSES/`,
  `blueberry/REUSE.toml`, `blueberry/.nvchecker.toml` — new, synced from the AUR
- `blueberry/build.sh` — copied from the repo root
- `CHANGELOG.md`

## 2026.09.17

### What Changed

- **Rebuild detection now reads upstream instead of the local PKGBUILD.** The old flow compared
  the PKGBUILD literals against `.previous-version` — a local file-vs-file diff that only ever
  detects edits made by hand. Consequences: `lastpass` sat four releases behind (4.147.2 vs
  4.151.5), `pamac-aur` one (11.7.4-3 vs 11.7.5-1), `sway-scroll` six (1.12.15 vs 1.12.21), and
  **no `-git` package had rebuilt on an upstream push, ever**.
- **The `-git` packages were the real hole.** `makepkg`'s `pkgver()` rewrites the version in the
  `/tmp/tempbuild` copy, never in the source dir, so the literal being compared is frozen
  permanently. Evidence: `noctalia-git`'s PKGBUILD says `r1191` while the shipped artifact is
  `r4258` — that build only happened via an accidental manual `pkgrel` bump. The AUR's own
  `pkgver` is no help either, because it is frozen for VCS packages too; **the upstream git push
  is the only honest signal**, read live with `git ls-remote`.
- **New AUR sync.** `aur-sync.sh` clones each AUR repo into `~/.cache/kiro-aur/<pkg>` and rsyncs
  the whole tree into the package dir, so companion files (`.install` scripts, pacman hooks,
  `.json`, patches) travel with the PKGBUILD instead of drifting.
- **Chroot updated once per run, not once per package** — was eighteen `arch-nspawn pacman -Syu`
  calls per full run.
- **`--check` mode** on `1-build-all-packages.sh`: sync, report what would rebuild and why, then
  stop without building and **without calling `up.sh`**, which commits and pushes the live repo.

- **Adopted `mir`, `miracle-wm-git` and `wasmedge` from KIRO-PKG-BUILD-APPS.** All three are AUR
  clones and had no business in the APPS repo: they carry upstream versions rather than its `YY.MM`
  scheme, each held its own nested `.git` pointing at `aur.archlinux.org`, and they were the only
  three dirs there without a `build.sh` — so every APPS batch run listed them in its failure summary
  as `(no build script)`. This repo already models exactly what they need.

### Technical Details
- `packages.conf` classifies every package as `aur-fixed`, `aur-vcs` or `local`; a directory on
  disk that is absent from it is a **hard error**, so a new folder cannot slip through unnoticed.
  `gnome-bluetooth` is `aur-fixed` despite its `git+` source because it pins `#commit=$_commit`.
- **Kiro deltas are declared, never inferred.** An earlier draft auto-detected the local delta by
  diffing the package dir against the AUR tree; that is wrong, because for a package that is
  merely *stale* the diff **is** the staleness, and replaying it would revert the update that was
  just pulled in. Deltas now live as explicit `-p1` patches under `patches/<pkg>/`, re-applied
  after each rsync. Only `wlroots0.18` has one (`-D werror=false`). Verified: after a full sync
  its PKGBUILD is byte-identical to before, so the delta round-trips cleanly.
- `.previous-version`/`.current-version` are replaced by one `.build-state` per package holding
  `pkgver`/`pkgrel`/`epoch`/`upstream_commit`. It is written **only after a successful build**, so
  a failed build retries next run rather than being recorded as done. The old files were also
  quietly broken: `chwd`'s had captured a comment line (`pkgrel=# pkgrel: bump on every…`),
  `flameshot-git`'s had an empty `pkgrel=`, and `sway-scroll`/`tinty-git` had none — all four
  forced a needless rebuild on every single run.
- `seed-build-state.sh` bootstraps the state from the artifacts already in `nemesis_repo/x86_64/`,
  matching a `-git` package's `.g<sha>` suffix against upstream HEAD. Without it the first run had
  nothing to compare against and would have rebuilt all eighteen packages — the exact blind
  rebuilding this change exists to stop. Artifacts are matched on the trailing `-pkgrel-arch`
  shape rather than on the version, whose first character varies (`1.2`, `r2230`, `v1.0.1`, `1:140`).
- **Five orphaned gitlinks removed.** `noctalia-git`, `sway-scroll`, `tinty-git`, `wlroots0.18` and
  `dracula-colors-xfce4-terminal` were recorded as mode `160000` with **no `.gitmodules`**, so a
  fresh clone of this repo produced empty directories. All are now plain tracked files;
  `dracula-colors-xfce4-terminal` was a gitlink to a package that does not exist and is gone.
- A committed `makepkg` srcdir checkout (a bare clone under `gnome-bluetooth/gnome-bluetooth/`,
  24 files) is removed — it is regenerated at build time.
- `sway-scroll` had no `build.sh` at all, so it was skipped every run and logged to `/tmp/failed`.
  `copy-files-to-all-folders.sh` already copied to every subdirectory, so it simply had never been
  re-run since that package was added; it now also excludes `patches/`.
- `.nvchecker.toml` dropped from `arc-gtk-theme`, `gnome-bluetooth` and `sway-scroll` — redundant
  once versions come from the AUR, and no `local`-class package had one, so nvchecker leaves the repo.
- `--check` does not run `bump_version`, so a report-only run can never mutate a PKGBUILD.
- The artifact copy **overwrites** instead of `cp -n`. A VCS package can legitimately rebuild to
  the same filename (`hardcode-fixer-git` carries a static `pkgver=2.0` placeholder), and refusing
  the copy there would leave the stale binary in `nemesis_repo` while `.build-state` recorded a
  successful build. A replacement is logged rather than silent.
- Dropped `.aur-commit`: it was written by the sync and read by nothing.
- **Failed builds now keep their logs.** `makepkg` writes logs into the build dir (`/tmp/tempbuild`),
  which the next package in a full run wipes — so a mid-run failure left nothing to diagnose, as
  happened with `opera-ffmpeg-codecs-bin`. The failure path now copies them to
  `/tmp/kiro-build-logs/<pkg>/` and `/tmp/failed` names that directory. The whole `makechrootpkg`
  session is tee'd as well, not just makepkg's own logs, because the failure can occur *before*
  makepkg starts (a sudo prompt with no tty, a chroot that will not sync) — in which case there is
  no makepkg log to preserve at all. Verified against a deliberately failing PKGBUILD: exit 1, logs
  kept, reason captured, and no `.build-state` written.

### Build run results (first real exercise of the new flow)

- **9 of 10 flagged packages built and published.** Each VCS artifact matched the commit the new
  check predicted: `ckb-next-git` r161.g833ab509, `flameshot-git` r2369.3458585e, `noctalia-git`
  r5554.g8c52cb71b, `tinty-git` r326.475079f. Fixed-version: `lastpass` 4.151.5, `pamac-aur`
  11.7.5, `sway-scroll` 1.12.21.
- `flameshot-git` was rebuilt again the same day to `r2370.89861c4a` after upstream pushed past
  the morning's `3458585e` — the drift rate that keeps `aur-vcs` advisory rather than a release gate.
- **`hardcode-fixer-git` rebuilt to the identical filename** `2.0-1` — its `pkgver()` fell back to
  the static placeholder rather than a commit-embedded version. This is the exact case the `cp -n`
  → overwrite change was made for: the old behaviour would have kept the stale binary in
  `nemesis_repo` while `.build-state` recorded a successful build.
- **`opera-ffmpeg-codecs-bin` failed and correctly wrote no `.build-state`**, so it stayed flagged
  for retry instead of being recorded as done — the failure guard working as designed. The package
  has since been removed from the repo entirely and dropped from `packages.conf` (17 packages now).
  Its build log was lost: on failure the log lives in `/tmp/tempbuild`, which the next package
  overwrites.

  `2.28.0` pinned via `#tag=v${pkgver}`, and a `0.17.0` release tarball), `miracle-wm-git` as
  `aur-vcs` with `PKG_UPSTREAM` pointing at `github.com/miracle-wm-org/miracle-wm.git`. Its
  `source=` pins no branch, so it takes the default `HEAD` and gets no `PKG_UPSTREAM_REF` entry.
- The nested `.git` in each was deleted: `aur-sync.sh` owns syncing from here on, cloning to
  `~/.cache/kiro-aur/<pkg>` and rsyncing in with `--delete`.
- `wasmedge` arrived with `pkg/` (mode `d--x--x--x`, unreadable), `src/` and a stale
  `wasmedge-0.17.0.tar.gz` left over from an old local `makepkg` — 21M of debris that would have
  broken `build.sh`'s `cp -r "${SCRIPT_DIR}/"*` on the unreadable directory. Removed; the dir is
  now 224K.
- `build.sh` distributed via `copy-files-to-all-folders.sh`; all 21 copies verified byte-identical
  to the root template.
- `seed-build-state.sh` seeded `mir` as already built (`2.28.0-1` is in `nemesis_repo`) and left
  `miracle-wm-git` and `wasmedge` unseeded, so both rebuild on the next run.
- A note was added recording that `mir` is a build dependency of `miracle-wm-git`. `find | sort`
  orders them correctly, but `up.sh` regenerates the repo DB only at the *end* of a run, so a run
  that rebuilds both from scratch needs a second pass. Not an issue today — `mir 2.28.0-1` is
  already published.
- `--check` verified: 20 packages, none unclassified, `miracle-wm-git` (upstream `..8629b1a`) and
  `wasmedge` flagged for rebuild.
- **The first `aur-sync.sh` pass silently dropped a Kiro local delta from `miracle-wm-git`.** Its
  `build()` had symlinked a private `wasmedge/` include dir and passed `-DWASMEDGE_INCLUDE_DIR`,
  because `wasmedge-bin` ships headers flat in `/usr/include` with no `wasmedge/` subdir while
  miracle-wm does `#include <wasmedge/wasmedge.h>`. The rsync runs with `--delete`, so it went —
  the exact failure `packages.conf` already guards against for `wlroots0.18`, which `miracle-wm-git`
  had no note for. Keeping it dropped is correct now that this repo builds `wasmedge` from source
  (the AUR recipe's `depends=(wasmedge)` is then satisfied by a package with a normal header
  layout), so the note added to `packages.conf` records that the delta must **not** be re-added, and
  what to do if `wasmedge-bin` ever comes back. Recoverable from commit `a870254` either way.
- The same sync added `gtk4` and `gtk4-layer-shell` to miracle's `depends` — a genuine upstream
  change, not a local edit.

### Files Modified
- `packages.conf` (new), `aur-sync.sh` (new), `seed-build-state.sh` (new)
- `patches/wlroots0.18/0001-kiro-werror-false.patch` (new)
- `build.sh`, `1-build-all-packages.sh`, `copy-files-to-all-folders.sh`
- `build.sh` re-propagated to all 20 package dirs
- Removed: all `.current-version`/`.previous-version`, three `.nvchecker.toml`,
  `gnome-bluetooth/gnome-bluetooth/`, `dracula-colors-xfce4-terminal`
- Adopted: `mir/`, `miracle-wm-git/`, `wasmedge/`

## 2026.09.14

### What Changed
- **Back-ported upstream chwd `86a0dbd` into the pinned 1.23.0 build** (`chwd/PKGBUILD`,
  `pkgrel` 1 → 2). Upstream's "profiles: match NVIDIA PRIME profiles on convertibles" adds
  chassis type **31** to the laptop allowlist of the three NVIDIA PRIME profiles (open, 580xx,
  470xx). Without it a hybrid 2-in-1 matches the *desktop* profile and boots to a blank
  Plymouth/LUKS screen — Kiro ships both Plymouth and LUKS, so the failure mode is ours. It is
  latent rather than universal: Kiro only runs chwd on the `driver=nonfreechwd` boot-menu path.
- Taken as a **patch, not a pin bump.** `86a0dbd` sits past `1.24.0`, which is knowingly skipped
  because its `chwd-kernel` port hand-declares an FFI on `alpm_pkg_get_installed_db()` that does
  not exist in Arch's `libalpm.so.16`. Nothing in the eleven commits between `1.23.0` and master
  fixes that, so the pin stays.
- **Deliberately not back-ported: `6270759`** ("gracefully handle missing board_name DMI file",
  which prevents a fatal panic in QEMU/Proxmox VMs). The `.expect()` it repairs was introduced by
  `197a679`, which is itself inside `1.23.0..master` — 1.23.0 predates the bug, so this is a fix
  for a regression we do not carry.

### Technical Details
- The back-port is a third assert-sed-assert block in `prepare()`, after the existing nvidia-open
  DKMS rewrite. It anchors on `chassis_types = "8 9 10 11"` (three occurrences at 1.23.0, lines
  61/133/179) and asserts exactly 3 replacements afterwards, so a stale anchor fails the build
  rather than silently shipping an unpatched profile — same guard style as the nvidia-open patch.
  The two patches use disjoint anchors (the nvidia one rewrites the `modules=""` … `echo
  "$modules"` range), verified to coexist on the real 1.23.0 file.
- Kept **byte-identical to upstream** (`31` appended, nothing else) so the divergence stays
  trivial to re-check on the next pin bump; the resulting `chassis_types` lines diff clean against
  `86a0dbd`.
- `pkgrel` bump is load-bearing, not cosmetic: same `pkgver`+`pkgrel` with different binary content
  makes pacman clients reuse the stale `.pkg.tar.zst` by filename and report
  "invalid or corrupted package (checksum)".
- Verify after building by **extraction, not version**:
  `bsdtar -xOf chwd-1.23.0-2-x86_64.pkg.tar.zst profiles/pci/graphic_drivers/profiles.toml | grep -c 'chassis_types = "8 9 10 11 31"'` must return `3`.

### Files Modified
- `chwd/PKGBUILD`

## 2026.09.05

### What Changed
- **Added `wlroots0.18` (0.18.3-1), packaged from the AUR.** `kiro-dwl` stopped building:
  Arch dropped **both** `wlroots0.18` and `wlroots0.19` from `[extra]`, which now ships only
  `wlroots0.20`. dwl's `config.mk` resolves wlroots through pkg-config with the version in the
  *module name* (`wlroots-0.18.pc`), so a newer wlroots can never satisfy it — and upstream dwl,
  including the `main` branch, still pins `wlroots-0.19`. There is therefore no dwl release that
  builds against anything Arch currently ships.
- Chose to keep `kiro-dwl` on dwl 0.7 + `wlroots0.18` rather than follow the AUR `dwl` package to
  0.8 + `wlroots0.19`: 0.8 would need `wlroots0.19` packaged here anyway *and* both vendored
  patches rebased (dry-run against a clean 0.8 tarball: `ipc` fails 1/12 hunks, `vanitygaps` fails
  1/13 plus all of `config.def.h`; even the official `vanitygaps-0.8.patch` failed a hunk). Keeping
  0.7 needs no patch work and restores a known-good combination.

### Technical Details
- `wlroots0.18/` — straight AUR checkout (`https://aur.archlinux.org/wlroots0.18.git`), tracked as
  a gitlink like `sway-scroll` and `tinty-git`, plus a copy of the shared `build.sh`. Same pattern
  already used for `scenefx0.5`, another versioned wlroots-ecosystem library Arch does not ship.
- Its `source=` is a **signed git tag** (`#tag=${pkgver}?signed`), and the first build failed with
  `unknown public key 0FDE7BE0E88F5E48`. The checkout ships the three `validpgpkeys` (Simon Ser,
  Drew DeVault, the Sway signing key) under `keys/pgp/`, but **makepkg does not import them** —
  its only `keys/pgp/` handling (makepkg line ~836) copies keys *into a source package* when
  building one, never into a keyring for verification. And `makechrootpkg` verifies sources on the
  **host as the calling user** (`sudo -u "$makepkg_user" --preserve-env=GNUPGHOME`), not inside the
  chroot, so the chroot's keyring is irrelevant. Fix: `gpg --import keys/pgp/*.asc` once, into
  Erik's own keyring. Verified by re-running the exact step that failed —
  `makepkg --verifysource` now reports `wlroots0.18 git repo ... Passed`.
- That Passed line carries `WARNING: the key has expired`. Expired is a *warning* in makepkg, not
  an error, so the build proceeds — do not chase it.
- First build is not skipped: the shared `build.sh` compares against `.previous-version`, which
  does not exist yet, so `BUILD_NEEDED` becomes true.
- `kiro-dwl`'s PKGBUILD needs no dependency change — it already pins `wlroots0.18` in both
  `depends` and `makedepends`. Only its FIRST-BUILD ALIGNMENT GATE comment was corrected, which
  still claimed the wlroots comes from `[extra]`.

- **Second build failure: `-Werror` vs a newer libinput.** `LIBINPUT_SWITCH_KEYPAD_SLIDE` has been
  added to libinput since wlroots 0.18, and 0.18's `backend/libinput/switch.c` does not handle it;
  the project sets `werror=true` in its `default_options`, so `-Werror=switch` aborted the build at
  file 228 of 368. Fixed with a local delta: `arch-meson … -D werror=false`.
  Chosen over patching the single case because ~140 files were still unbuilt and any of them could
  trip the same class of new-header warning; one option covers them all. 0.18 is EOL (Arch dropped
  it, 0.18.3-1 is final) so upstream will never fix this.
  Runtime impact is nil: `wlr_event` is a designated initialiser, so an unmatched switch type reads
  as zero (LID) rather than uninitialised, and keypad-slide hardware does not exist on a Kiro desktop.
- The delta is **committed inside the AUR checkout** (and the parent gitlink bumped), not left as an
  uncommitted edit — `build.sh` runs `git pull` in the package dir before building, and a dirty
  tracked file would be at the mercy of any upstream change. Expect it to show as a local commit
  ahead of the AUR remote.

### Files Modified
- `wlroots0.18/` (new — AUR checkout + shared `build.sh`, plus the local werror delta)
- `../KIROTUX/KIROTUX-PKG-BUILD/kiro-dwl/PKGBUILD` (comment only; that tree is not a git repo)

## 2026.07.23

### What Changed
- Bumped `chwd` from the pinned `1.22.1` to upstream `1.23.0` (`pkgrel` stays `1`).
  Triggered by the `/kiro-start-session` upstream-drift heartbeat, which reported
  "UPSTREAM MOVED". The report was misleading: master HEAD (`e99ec339`) *is* tag
  `1.24.1`, so there was no unreleased drift — the pin was simply three tags behind.
- **1.24.x is knowingly skipped, not pending.** Upstream `1.24.0` ported
  `scripts/chwd-kernel` to a hand-declared FFI on `alpm_pkg_get_installed_db()`, a libalpm
  symbol that does not exist in Arch's `libalpm.so.16` (checked on this box and in
  `~/Documents/chroot-archlinux`, both `pacman 7.1.0.r9`). A `1.24.1` build fails at link
  time with `ld.lld: error: undefined symbol: alpm_pkg_get_installed_db`. Upstream evidently
  builds against a patched pacman. Recorded as a comment in the PKGBUILD header so the next
  drift alert on 1.24.x reads as expected, not as a to-do.
- Catch-up note: the previous pin `1.22.1` was never built or published. The repo and
  this box both still carry `chwd-1.22.0-1`, and no CHANGELOG entry exists for 1.22.0
  or 1.22.1 (last chwd entry was 1.21.1). The `1.23.0` build supersedes both.
- Kept the nvidia-open → DKMS patch unchanged: `profiles/pci/graphic_drivers/profiles.toml`
  is byte-identical across `1.22.0..1.24.1`, so all three `prepare()` grep guards still match.

### Technical Details
- Real gain in this bump is upstream #260: `scripts/chwd`'s `pacman_handle` now shell-quotes
  every argument (`pacman` became a table instead of a concatenated string). Our injected
  `conditional_packages` snippet emits bare package names one per line, so it still passes
  cleanly through the new `split` + `shell_quote` path. Rest is clippy/rustfmt passes,
  Bulgarian i18n, and dependency churn. No new system dependencies — the `depends` array
  (pciutils, libusb, lua, pacman) is unchanged.
- The 1.24.1 `board_name` panic fix (#264) is **not** a reason to chase 1.24.x. The
  `.expect()` on `/sys/devices/virtual/dmi/id/board_name` only executes for profiles that
  carry a `board_name_pattern` key — and that key was *introduced* in 1.24.0, where
  `[handheld.rog-ally]` and `[handheld.msi-claw]` set `hwd_product_name_pattern = '.*'` and
  filter on board_name instead. So 1.24.0 is what would expose every machine (VMs included,
  where the DMI file is absent) to the panic; 1.24.1 only repairs its own regression.
  At 1.22.x/1.23.0 no profile has the key, the read never runs, and we are not exposed.
- Out-of-band tag audit (required because our PKGBUILD drops the `?signed` source qualifier):
  the `1.23.0` tag is GPG-signed by issuer fingerprint
  `B1B70BB1CD56047DEF31DE2EB62C3D10C54D5DA9` — the same key upstream pins in `validpgpkeys`.

### Files Modified
- `chwd/PKGBUILD`

## 2026.06.19

### What Changed
- Bumped `chwd` to upstream `1.21.1` (`pkgver=1.21.1`, `pkgrel` reset to `1`).
- Dropped the Kiro `[virtualbox]`/`[vmware]` vendor_id swap patch: upstream merged
  the fix in `1.21.1` (`profiles.toml` now ships `[virtualbox] = 80EE`,
  `[vmware] = 15AD` correctly), so the downstream sed + grep guards were not only
  redundant but would have failed the build (the guards grep for the old broken
  `15AD`/`80ee` state, which no longer exists).
- Kept the nvidia-open → DKMS patch: that `conditional_packages` block is byte-identical
  in `1.21.1`, still prefers per-kernel prebuilt `${kernel}-nvidia-open` modules from the
  cachyos repo, and still needs rewriting to a kernel-/repo-agnostic DKMS form.
- Added then removed `chwd/.nvchecker.toml`: settled on tracking upstream by **commit hash**
  (catches `profiles.toml` edits that land without a version/tag bump) rather than version,
  so the check became a `git ls-remote` comparison of our pinned tag's commit vs upstream
  `master` HEAD — which needs no nvchecker config. The drift check now lives as a read-only
  heartbeat in the `/kiro-start-session` and `/kiro-ready` skills (kept deliberately out of
  `1-build-all-packages.sh` and the ISO build / KIB). Hard patch breakage stays covered by
  the `prepare()` grep guards.

### Technical Details
- Verified by cloning both `1.21.0` and `1.21.1` tags and diffing
  `profiles/pci/graphic_drivers/profiles.toml`: the vendor_ids are fixed upstream; the
  nvidia-open `conditional_packages` snippet is unchanged, so the Fix #2 sed anchors
  (`^    modules=""$` … `^    echo "$modules"$`) still match.
- Trimmed `pkgdesc` to drop the virtualbox/vmware clause; rewrote the PKGBUILD header
  rationale to a one-line historical note and removed the entire Fix #1 block from
  `prepare()` while keeping the shared `local profiles=` line for Fix #2.

### Files Modified
- `chwd/PKGBUILD`
- `~/.claude/commands/kiro-start-session.md` (new step 11 — chwd upstream-drift heartbeat)
- `~/.claude/commands/kiro-ready.md` (new step 6b — chwd upstream drift, advisory)

## 2026.06.02

### What Changed
- Added new `kiro-arc-kde` package, replacing the old externally-built `edu-arc-kde`.
  Its build recipe was previously not on this box; it now lives here, sourced from
  our own fork `kirodubes/kiro-arc-kde` instead of the upstream AUR clone.
- Switched the package to the date-versioned scheme (`pkgver=26.06`, `pkgrel=01`)
  driven by `build.sh`'s auto-bump, dropping the AUR `pkgver()`/`git describe` logic.
- Wired `kiro-arc-kde` into the build flow (shared `build.sh`, `.previous-version`,
  regenerated `.SRCINFO`) and removed the raw AUR `kiro-arc-kde-git` clone.
- Updated the three build-critical package lists from `edu-arc-kde` to `kiro-arc-kde`
  (both ISOs + ATT). Built, published, and tested.

### Technical Details
- `source=("kiro-arc-kde::git+https://github.com/kirodubes/kiro-arc-kde.git")` — a plain
  git fetch of latest `master`; no `pkgver()` since the package is date-versioned.
- `conflicts` and `replaces` both list `edu-arc-kde arc-kde arc-kde-git kvantum-theme-arc`,
  so installed systems swap over on upgrade and the old names can't coexist.
- `prepare()` still strips `konversation/themes/papirus{,-dark}/src` (matched the fork's layout).
- Dropped the AUR `.git` and `epoch=2`; this is a fresh Kiro-named package, no upgrade path
  from the AUR `arc-kde-git` to preserve.

### Files Modified
- kiro-arc-kde/PKGBUILD (new, rewritten from the AUR clone)
- kiro-arc-kde/.SRCINFO (regenerated)
- kiro-arc-kde/build.sh, kiro-arc-kde/.previous-version (added)
- kiro-arc-kde-git/ (removed)
- ~/KIRO/kiro-iso/archiso/packages.x86_64 (edu-arc-kde → kiro-arc-kde)
- ~/KIRO/kiro-iso-next/archiso/packages.x86_64 (edu-arc-kde → kiro-arc-kde)
- ~/KIRO/archlinux-tweak-tool-gtk4/usr/share/archlinux-tweak-tool/data/nemesis_packages.txt (edu-arc-kde → kiro-arc-kde)
