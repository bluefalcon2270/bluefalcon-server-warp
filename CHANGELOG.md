# Changelog

## [v1.14] - 2026-12-19
### Changed
- **Unified Server Suite Compatibility:** Updated plugin test imports and README links to point to the unified **BlueFalcon Server Suite v10.0** (`bluefalcon-server-suite`).

## [v1.13] - 2026-12-18
### Changed
- **IP Overview Header Layout (`panel_plugin/templates/warp.html`):** Centered the `Routing` and `Plan` pills between `IP Overview` (left) and `Refresh` (right) on desktop; on phone, placed `IP Overview` and `Refresh` on the top row with `Routing` and `Plan` centered side-by-side underneath.

## [v1.12] - 2026-12-17
### Changed
- **Local Workspace Layout:** Updated `.agents/AGENTS.md` and `tests/test_warp_plugin.py` sibling `Panel` path to match `d:\Dev\Github\BlueFalcon\10- Server Suite\`.

## [v1.11] - 2026-12-17
### Changed
- **Reordered WARP Layout (`panel_plugin/templates/warp.html`):** Moved **IP Overview** (`Server IP` + `WARP IP`) to the top with the `Routing` and `Plan` chips cleanly placed in its header, and placed the `Cloudflare WARP` status toggle & `⚙` Settings controls bar directly below it.
- **Project Rename:** Renamed project display name, repository slug, and links to **BlueFalcon WARP Server** (`bluefalcon-warp-server`).

## [v1.10] - 2026-12-17
### Changed
- **Living Status/Toggle Pill & Gear Settings Popup (`panel_plugin/templates/warp.html`):** Combined WARP status and Stop/Start into one pulsing green/red interactive pill (morphing into `Stop`/`Start` on hover), replaced the inline drawer & overflow menu with a crisp `⚙` Settings popup modal containing `Routing Mode`, `WARP+ License Key`, and a bottom Danger Zone for `Remove WARP`.

## [v1.9] - 2026-12-17
### Fixed
- **WireGuard & AmneziaWG Connectivity While WARP Is Active (`core/actions.sh`, `install.sh`):** Added explicit `FwMark = 51820`, `prio 17` fwmark policy routing, `iptables`/`ip6tables` `mangle` CONNMARK rules on the native VPS interface, and live `wg set wg0 fwmark 51820` / `awg set awg0 fwmark 51820` tagging so outer VPN handshakes always reply via native `eth0` while client internet traffic still exits through Cloudflare WARP. Existing WARP installs automatically upgrade routing on update or next start.

## [v1.8] - 2026-12-17
### Changed
- **Mobile-Polished Top Card & Global Toolbar (`panel_plugin/templates/warp.html`):** Anchored the `ⓘ` info popover cleanly in the mobile card header (never orphaned below stat chips), used the responsive 2-column `.bf-meta-strip` layout, wired `Stop`/`Start`, `WARP Settings`, and `Remove WARP` into the global `.bf-action-bar` previewer, and made `Apply Mode` / `Apply Key` full-width on mobile.

## [v1.7] - 2026-12-17
### Changed
- **Short Header Title (`panel_plugin/templates/warp.html`):** Shortened panel header title from `Cloudflare WARP` to `WARP` for consistency across the suite.

## [v1.6] - 2026-12-17
### Changed
- **Redesigned WARP Panel UI (`panel_plugin/templates/warp.html`):** Unified the top bar with clean `.bf-meta-chip` status pills (`Status`, `Routing`, `Plan`), replaced technical policy-routing text with a plain-English `ⓘ` info popover, standardized mobile-friendly `Stop`/`Start`, `WARP Settings`, and `Remove WARP` buttons, simplified the `IP Overview` card (`Server IP` vs `WARP IP`), and routed alerts through global floating toasts.

## [v1.5] - 2026-12-15
### Added
- **One-Step Web Panel Install:** `install.sh` now honors `BF_AUTO_SETUP=1` (`BF_WARP_TARGET`, `BF_WARP_LICENSE`) so installing WARP from the Web Panel `+ Add Module` setup modal configures and starts the tunnel immediately in one step.

## [v1.4] - 2026-12-15
### Added
- **Web Panel Parity:** Added inline **Change Routing Mode** (IPv4 Only / IPv6 Only / Dual-Stack) and **Upgrade to WARP+** controls to the Web Panel WARP tab so users can switch routing targets or apply a WARP+ license key anytime without removing WARP first.
- Exposed `current_target` in `/warp/api/trace` and added the `upgrade_plus` action endpoint in `panel_plugin/routes.py` preserving the active routing mode.

## [v1.3] - 2026-12-15
### Changed
- Unified Server WARP installation and removal: `install.sh` asks for the routing target (`1` IPv4 / `2` IPv6 / `3` Dual-Stack) on fresh install, deploys the `wgcf` tunnel immediately, and opens `bf-warp` directly; `uninstall.sh` removes both the tunnel and CLI together cleanly.
- Redesigned `install.sh`, `cli.sh` (`bf-warp`), and `uninstall.sh` to the unified 50-char minimal layout with smart GitHub version checking, clean `---` divider between live status and menu options, and 5 streamlined actions (`Start / Stop WARP`, `Change Routing Mode`, `Upgrade to WARP+`, `Update Server WARP`, `Uninstall Server WARP`).

## [v1.2] - 2026-12-15
### Fixed
- Guarded `systemctl restart bluefalcon-panel` in `install.sh` and `uninstall.sh` with `BF_FROM_PANEL != 1` so installing or uninstalling from the Web Panel `+ Add Module` store completes cleanly with exit code `0` instead of receiving `SIGTERM` mid-script.

## [v1.1] - 2026-12-15
### Added
- Built shared WARP routing engine (`core/actions.sh`) downloading official `wgcf` releases directly from GitHub (`amd64`/`arm64`), with 5× registration/generation retries, `setsid` TTY safety, anti-lockout IPv4/IPv6 `lookup main prio 18` rules, `rp_filter = 2`, `accept_ra = 2`, and `@reboot` delayed start cron.
- Built standalone `install.sh`, interactive `cli.sh` (`bf-warp` with live True VPS vs WARP IPv4/IPv6 dashboard and Option 5 Web Panel delegation to `bf-panel`), and `uninstall.sh` with automatic `bluefalcon-panel` reload hooks.
- Added drop-in `panel_plugin/` (`manifest.json`, `routes.py`, `templates/warp.html`) featuring the Single Green Circle True Server IP vs WARP IP cards, Start/Stop/Remove controls, Target & WARP+ Key installer, and live trace refresh.
- Added end-to-end plugin integration tests (`tests/test_warp_plugin.py`).

## [v1.0] - 2026-12-15
### Added
- Initial repository scaffold for **BlueFalcon WARP Server** (Part of the [BlueFalcon Server Suite](https://github.com/bluefalcon2270/bluefalcon-server-suite)).
