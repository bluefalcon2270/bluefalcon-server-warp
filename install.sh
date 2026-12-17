#!/usr/bin/env bash
# ==============================================================================
# BlueFalcon WARP Server — Unified Installer
# Version: v1.11
# Install Path: /opt/bluefalcon/warp
# Global Shortcut: bf-warp
# ==============================================================================

set -uo pipefail

readonly WARP_REPO="https://github.com/bluefalcon2270/bluefalcon-warp-server.git"
readonly WARP_VERSION_URL="https://raw.githubusercontent.com/bluefalcon2270/bluefalcon-warp-server/main/VERSION"
readonly INSTALL_DIR="/opt/bluefalcon/warp"
readonly BIN_CMD="/usr/local/bin/bf-warp"
readonly PANEL_SERVICE="bluefalcon-panel"
readonly FALLBACK_VERSION="v1.11"

readonly GREEN='\033[0;32m'
readonly RED='\033[0;31m'
readonly YELLOW='\033[1;33m'
readonly BOLD_BLUE='\033[1;34m'
readonly CYAN='\033[0;36m'
readonly BOLD='\033[1m'
readonly NC='\033[0m'

has_tty() {
    ( exec 3<>/dev/tty ) 2>/dev/null
}

restore_tty() {
    tput cnorm 2>/dev/null || true
    { stty sane </dev/tty; } 2>/dev/null || true
}
trap restore_tty EXIT
trap 'restore_tty; echo -e "\n${YELLOW}[!] Cancelled.${NC}"; exit 130' INT TERM

if [[ "${EUID}" -ne 0 ]]; then
    echo -e "${RED}[✖] This installer must be run as root (use sudo or log in as root).${NC}"
    exit 1
fi

read_tty() {
    local prompt="$1"
    local __var="$2"
    local input=""
    if has_tty; then
        read -rp "${prompt}" input </dev/tty || true
    else
        read -rp "${prompt}" input || true
    fi
    printf -v "${__var}" '%s' "${input}"
}

fetch_latest_version() {
    local remote=""
    if command -v curl >/dev/null 2>&1; then
        remote="$(curl -fsSL --max-time 6 "${WARP_VERSION_URL}" 2>/dev/null | tr -d '[:space:]' || true)"
    fi
    echo "${remote:-${FALLBACK_VERSION}}"
}

get_local_version() {
    if [[ -f "${INSTALL_DIR}/VERSION" ]]; then
        tr -d '[:space:]' < "${INSTALL_DIR}/VERSION"
    else
        echo ""
    fi
}

check_os() {
    if [[ ! -f /etc/os-release ]]; then
        echo -e "${RED}[✖] Cannot detect OS (/etc/os-release missing).${NC}"
        exit 1
    fi
    # shellcheck disable=SC1091
    . /etc/os-release
    if [[ "${ID:-}" == "ubuntu" && ("${VERSION_ID:-}" == "22.04" || "${VERSION_ID:-}" == "24.04") ]] || \
       [[ "${ID:-}" == "debian" && ("${VERSION_ID:-}" == "11" || "${VERSION_ID:-}" == "12" || "${VERSION_ID:-}" == "13") ]]; then
        echo -e "${GREEN}[✔]${NC} ${PRETTY_NAME:-${ID} ${VERSION_ID}}"
    else
        echo -e "${YELLOW}[!] Officially supported: Ubuntu 22.04/24.04 & Debian 11/12/13. Continuing...${NC}"
    fi
}

install_deps() {
    local missing=()
    command -v git >/dev/null 2>&1 || missing+=("git")
    command -v curl >/dev/null 2>&1 || missing+=("curl")
    if (( ${#missing[@]} > 0 )); then
        echo -e "${CYAN}[*]${NC} Installing dependencies (${missing[*]})..."
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y
        apt-get install -y "${missing[@]}"
    else
        echo -e "${GREEN}[✔]${NC} Core dependencies ready (git, curl)."
    fi
}

sync_repo() {
    mkdir -p /opt/bluefalcon
    if [[ -d "${INSTALL_DIR}/.git" ]]; then
        echo -e "${CYAN}[*]${NC} Updating ${INSTALL_DIR}..."
        git -C "${INSTALL_DIR}" remote set-url origin "${WARP_REPO}" 2>/dev/null || true
        git -C "${INSTALL_DIR}" fetch --all --prune
        git -C "${INSTALL_DIR}" reset --hard origin/main
    else
        [[ -d "${INSTALL_DIR}" ]] && rm -rf "${INSTALL_DIR}"
        echo -e "${CYAN}[*]${NC} Installing to ${INSTALL_DIR}..."
        git clone "${WARP_REPO}" "${INSTALL_DIR}"
    fi
}

configure_shortcuts_and_panel() {
    chmod +x "${INSTALL_DIR}/install.sh" "${INSTALL_DIR}/cli.sh" "${INSTALL_DIR}/uninstall.sh" "${INSTALL_DIR}/core/actions.sh"
    ln -sf "${INSTALL_DIR}/cli.sh" "${BIN_CMD}"

    # Rule 9: Reload unified Web Panel when installed from CLI (Panel Core handles its own reload when BF_FROM_PANEL=1)
    if [[ "${BF_FROM_PANEL:-0}" != "1" ]] && command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "${PANEL_SERVICE}" 2>/dev/null; then
        echo -e "${CYAN}[*]${NC} Active BlueFalcon Web Panel detected — reloading to mount WARP tab..."
        systemctl restart "${PANEL_SERVICE}" 2>/dev/null || true
    fi
}

launch_cli() {
    if [[ "${BF_NO_LAUNCH:-0}" == "1" || "${BF_NON_INTERACTIVE:-0}" == "1" ]]; then
        return 0
    fi
    if has_tty; then
        exec "${BIN_CMD}" </dev/tty
    fi
}

prompt_routing_target() {
    local ver="$1"
    local __out="$2"
    clear
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo -e "${BOLD_BLUE}         🦅 BlueFalcon WARP Server (${ver})         ${NC}"
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo ""
    echo -e "  ${CYAN}1.${NC} IPv4 Only"
    echo -e "  ${CYAN}2.${NC} IPv6 Only"
    echo -e "  ${CYAN}3.${NC} Dual-Stack (IPv4 & IPv6)"
    echo ""

    local t=""
    while true; do
        read_tty "Select target [default: 3]: " t
        t="${t:-3}"
        if [[ "${t}" =~ ^[1-3]$ ]]; then
            printf -v "${__out}" '%s' "${t}"
            return 0
        fi
        echo -e "${RED}[✖] Invalid option. Choose 1, 2, or 3.${NC}"
    done
}

main() {
    local latest_ver local_ver is_installed=0 chosen_target=""
    latest_ver="$(fetch_latest_version)"
    local_ver="$(get_local_version)"
    if [[ -d "${INSTALL_DIR}/.git" && -x "${INSTALL_DIR}/cli.sh" ]]; then
        is_installed=1
    fi

    # Non-interactive path (Web Panel + Store / Update Components)
    if [[ "${BF_NON_INTERACTIVE:-0}" == "1" ]] || ! has_tty; then
        check_os
        install_deps
        sync_repo
        configure_shortcuts_and_panel
        if [[ "${BF_AUTO_SETUP:-0}" == "1" ]]; then
            echo ""
            bash "${INSTALL_DIR}/core/actions.sh" install "${BF_WARP_TARGET:-3}" "${BF_WARP_LICENSE:-free}" || return $?
        else
            bash "${INSTALL_DIR}/core/actions.sh" refresh-routing || true
        fi
        echo -e "${GREEN}[✔]${NC} BlueFalcon WARP Server ($(get_local_version)) ready. Command: ${CYAN}bf-warp${NC}"
        return 0
    fi

    if [[ "${is_installed}" -eq 1 ]]; then
        # Case 1C: Already on latest version -> go straight to Main Menu
        if [[ -n "${local_ver}" && "${local_ver}" == "${latest_ver}" ]]; then
            configure_shortcuts_and_panel
            launch_cli
            return 0
        fi

        # Case 1B: Newer version available on GitHub
        clear
        echo -e "${BOLD_BLUE}==================================================${NC}"
        echo -e "${BOLD_BLUE}         🦅 BlueFalcon WARP Server (${local_ver:-unknown})         ${NC}"
        echo -e "${BOLD_BLUE}==================================================${NC}"
        echo ""
        echo -e "  Status          : ${GREEN}Already installed${NC}"
        echo -e "  Current Version : ${BOLD}${local_ver:-unknown}${NC}"
        echo -e "  Latest Version  : ${CYAN}${BOLD}${latest_ver}${NC}"
        echo ""

        local upd=""
        read_tty "Update BlueFalcon WARP Server to ${latest_ver}? [Y/n]: " upd
        case "${upd:-Y}" in
            [Nn]*)
                launch_cli
                return 0
                ;;
        esac
    else
        # Case 1A: Fresh unified install (CLI + WARP tunnel together)
        clear
        echo -e "${BOLD_BLUE}==================================================${NC}"
        echo -e "${BOLD_BLUE}         🦅 BlueFalcon WARP Server (${latest_ver})         ${NC}"
        echo -e "${BOLD_BLUE}==================================================${NC}"
        echo ""
        echo -e "  Cloudflare WARP & WARP+ Outbound Routing"
        echo -e "  Command : ${CYAN}bf-warp${NC}"
        echo -e "  Path    : ${INSTALL_DIR}"
        echo ""

        local ans=""
        read_tty "Install BlueFalcon WARP Server (${latest_ver})? [Y/n]: " ans
        case "${ans:-Y}" in
            [Nn]*)
                echo -e "\nCancelled."
                exit 0
                ;;
        esac

        prompt_routing_target "${latest_ver}" chosen_target
    fi

    echo ""
    check_os
    install_deps
    sync_repo
    configure_shortcuts_and_panel

    # Fresh interactive install also deploys & starts WARP tunnel immediately
    if [[ "${is_installed}" -eq 0 && -n "${chosen_target}" ]]; then
        echo ""
        bash "${INSTALL_DIR}/core/actions.sh" install "${chosen_target}" "free" || true
    else
        bash "${INSTALL_DIR}/core/actions.sh" refresh-routing || true
    fi

    echo -e "\n${GREEN}[✔]${NC} BlueFalcon WARP Server ($(get_local_version)) ready! Use '${CYAN}bf-warp${NC}' anytime."
    sleep 1
    launch_cli
}

main "$@"
