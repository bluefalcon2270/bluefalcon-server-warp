# Changelog

## [v1.1] - 2026-12-15
### Added
- Built shared WARP routing engine (`core/actions.sh`) downloading official `wgcf` releases directly from GitHub (`amd64`/`arm64`), with 5× registration/generation retries, `setsid` TTY safety, anti-lockout IPv4/IPv6 `lookup main prio 18` rules, `rp_filter = 2`, `accept_ra = 2`, and `@reboot` delayed start cron.
- Built standalone `install.sh`, interactive `cli.sh` (`bf-warp` with live True VPS vs WARP IPv4/IPv6 dashboard and Option 5 Web Panel delegation to `bf-panel`), and `uninstall.sh` with automatic `bluefalcon-panel` reload hooks.
- Added drop-in `panel_plugin/` (`manifest.json`, `routes.py`, `templates/warp.html`) featuring the Single Green Circle True Server IP vs WARP IP cards, Start/Stop/Remove controls, Target & WARP+ Key installer, and live trace refresh.
- Added end-to-end plugin integration tests (`tests/test_warp_plugin.py`).

## [v1.0] - 2026-12-15
### Added
- Initial repository scaffold for **BlueFalcon Server WARP** (Part of the [BlueFalcon Server Suite](https://github.com/bluefalcon2270/bluefalcon-server-suite)).
