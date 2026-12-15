#!/usr/bin/env bash
# ==============================================================================
# BlueFalcon Server WARP — Uninstaller
# Version: v1.2
# ==============================================================================

set -uo pipefail

readonly INSTALL_DIR="/opt/bluefalcon/warp"
readonly BIN_CMD="/usr/local/bin/bf-warp"
readonly PANEL_SERVICE="bluefalcon-panel"

readonly GREEN='\033[0;32m'
readonly RED='\033[0;31m'
readonly YELLOW='\033[1;33m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

has_tty() {
    ( exec 3<>/dev/tty ) 2>/dev/null
}

restore_tty() {
    tput cnorm 2>/dev/null || true
    { stty sane </dev/tty; } 2>/dev/null || true
}
trap restore_tty EXIT

if [[ "${EUID}" -ne 0 ]]; then
    echo -e "${RED}[✖] Uninstaller must be run as root.${NC}"
    exit 1
fi

PURGE_ENGINE=0
if [[ "${BF_NON_INTERACTIVE:-0}" != "1" ]] && has_tty; then
    echo ""
    echo -e "${YELLOW}[!] WARNING: This will uninstall BlueFalcon Server WARP (${INSTALL_DIR}).${NC}"
    ans=""
    read -rp "Uninstall BlueFalcon Server WARP? [y/N]: " ans </dev/tty || true
    case "${ans}" in
        [Yy]|[Yy][Ee][Ss]) ;;
        *)
            echo -e "${CYAN}[i]${NC} Uninstall cancelled."
            exit 0
            ;;
    esac
    if [[ -f /etc/wireguard/wgcf.conf ]]; then
        purge_ans=""
        read -rp "Also stop & remove the active WARP wgcf tunnel? [Y/n]: " purge_ans </dev/tty || true
        case "${purge_ans:-Y}" in
            [Nn]*) PURGE_ENGINE=0 ;;
            *) PURGE_ENGINE=1 ;;
        esac
    fi
else
    # Non-interactive uninstall (e.g. from Web Panel Store): purge tunnel cleanly too
    [[ -f /etc/wireguard/wgcf.conf ]] && PURGE_ENGINE=1
fi

if [[ "${PURGE_ENGINE}" -eq 1 && -x "${INSTALL_DIR}/core/actions.sh" ]]; then
    bash "${INSTALL_DIR}/core/actions.sh" uninstall || true
fi

rm -f "${BIN_CMD}"
rm -rf "${INSTALL_DIR}"

if [[ "${BF_FROM_PANEL:-0}" != "1" ]] && command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "${PANEL_SERVICE}" 2>/dev/null; then
    systemctl restart "${PANEL_SERVICE}" 2>/dev/null || true
fi

echo -e "${GREEN}[✔] BlueFalcon Server WARP uninstalled cleanly.${NC}"
