<div align="center">

# 🦅 BlueFalcon WARP Server

**Lightweight Cloudflare WARP & WARP+ server routing manager with anti-lockout policy routing. Part of BlueFalcon Server Suite.**

![Platform](https://img.shields.io/badge/Platform-Linux-FCC624?style=flat-square&logo=linux&logoColor=black)
![Version](https://img.shields.io/badge/Version-v1.14-007AFF?style=flat-square)
[![Suite](https://img.shields.io/badge/Part%20of-BlueFalcon%20Server%20Suite-0ea5e9?style=flat-square)](https://github.com/bluefalcon2270/bluefalcon-server-suite)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](LICENSE)

</div>

<br>

## 📖 About
Lightweight Cloudflare WARP & WARP+ outbound routing manager for Linux servers built on pure `wgcf` + `wireguard-tools` — zero GUI bloat, anti-lockout IPv4/IPv6 policy routing (`lookup main prio 18`), `rp_filter=2`, live Cloudflare trace diagnostics, and a drop-in Web Panel plugin.

> Part of the **[BlueFalcon Server Suite](https://github.com/bluefalcon2270/bluefalcon-server-suite)** ecosystem. Installs cleanly under `/opt/bluefalcon/warp` with global command `bf-warp`, and automatically registers its **WARP** tab in **[BlueFalcon Server Suite Web Panel](https://github.com/bluefalcon2270/bluefalcon-server-suite)** when installed.

## 🚀 Quick Install
```bash
bash <(curl -Ls https://raw.githubusercontent.com/bluefalcon2270/bluefalcon-warp-server/main/install.sh)
```

### CLI Commands (`bf-warp`)
```bash
bf-warp          # Open interactive WARP dashboard & management menu
bf-warp status   # Print True Server IP vs WARP IPv4/IPv6 trace status
bf-warp toggle   # Toggle WARP tunnel On/Off
bf-warp version  # Print installed version
bf-warp help     # Show usage help
```

## ✨ Features
- **Pure `wgcf` + WireGuard Engine:** Downloads official `wgcf` binary directly from GitHub (`amd64` / `arm64`) with 5× registration & profile generation retries and `setsid` TTY protection.
- **Anti-Lockout Policy Routing:** Keeps incoming SSH and panel traffic pinned to your native VPS IP via `lookup main prio 18`, `MTU = 1280`, loose `rp_filter = 2`, IPv6 `accept_ra = 2`, and `@reboot` delayed start.
- **Flexible Routing Modes:** IPv4 Only, IPv6 Only, or Dual-Stack (IPv4 & IPv6), with Free WARP or WARP+ License Key support.
- **Unified Web Panel Plugin (`panel_plugin/`):** Automatically adds the **WARP** tab to `BlueFalcon Server Suite Web Panel` with live Single Green Circle IP cards and Start/Stop/Install controls, plus **Option 5: Web Panel** in `bf-warp`.

## 💻 Supported Systems
| Operating System | Compatibility |
| :--- | :---: |
| **Ubuntu 22.04 / 24.04 LTS** | ✅ |
| **Debian 11 / 12 / 13** | ✅ |

---
<div align="center">
<i>Created by BlueFalcon</i>
</div>
