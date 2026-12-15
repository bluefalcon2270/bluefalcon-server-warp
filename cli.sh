#!/usr/bin/env bash
# ==============================================================================
# BlueFalcon Server WARP — Standalone CLI (bf-warp)
# Version: v1.2
# Install Path: /opt/bluefalcon/warp
# Global Shortcut: bf-warp
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
readonly SCRIPT_DIR
readonly INSTALL_DIR="/opt/bluefalcon/warp"
readonly PANEL_INSTALLER_URL="https://raw.githubusercontent.com/bluefalcon2270/bluefalcon-server-panel/main/install.sh"

# shellcheck source=core/actions.sh
source "${SCRIPT_DIR}/core/actions.sh"

if [[ -f "${SCRIPT_DIR}/VERSION" ]]; then
    WARP_VERSION="$(tr -d '[:space:]' < "${SCRIPT_DIR}/VERSION")"
else
    WARP_VERSION="v1.2"
fi
readonly WARP_VERSION
readonly DIM='\033[2m'

# --- TTY Safety Trap (Rule 11) ---
has_tty() {
    ( exec 3<>/dev/tty ) 2>/dev/null
}

restore_tty() {
    tput cnorm 2>/dev/null || true
    { stty sane </dev/tty; } 2>/dev/null || true
}
trap restore_tty EXIT
trap 'restore_tty; echo -e "\n${YELLOW}[!] Interrupted.${NC}\n"; exit 130' INT TERM

require_root() {
    if [[ "${EUID}" -ne 0 ]]; then
        echo -e "${RED}[✖] Error: bf-warp requires root privileges. Run with sudo or as root.${NC}"
        exit 1
    fi
}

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

pause_prompt() {
    restore_tty
    echo ""
    if has_tty; then
        read -n 1 -s -r -p "Press any key to continue..." </dev/tty || true
    else
        read -n 1 -s -r -p "Press any key to continue..." || true
    fi
    echo ""
}

draw_warp_status() {
    local v4_vps v6_vps v4_trace v6_trace v4_st v4_ip v6_st v6_ip
    v4_vps="$(get_true_vps_ipv4)"
    v6_vps="$(get_true_vps_ipv6)"
    v4_trace="$(query_cf_trace 4)"
    v6_trace="$(query_cf_trace 6)"
    IFS='|' read -r v4_st v4_ip <<< "${v4_trace}"
    IFS='|' read -r v6_st v6_ip <<< "${v6_trace}"

    local v4_vps_out v4_warp_out v6_vps_out v6_warp_out
    if [[ "${v4_st}" == "on" || "${v4_st}" == "plus" ]]; then
        local tier="WARP"
        [[ "${v4_st}" == "plus" ]] && tier="WARP+"
        v4_vps_out="${YELLOW}${v4_vps}${NC}"
        v4_warp_out="${GREEN}${v4_ip:-Active} (● ${tier})${NC}"
    else
        v4_vps_out="${GREEN}${v4_vps} (● Active)${NC}"
        v4_warp_out="${DIM}OFFLINE${NC}"
    fi

    if [[ "${v6_st}" == "on" || "${v6_st}" == "plus" ]]; then
        local tier6="WARP"
        [[ "${v6_st}" == "plus" ]] && tier6="WARP+"
        v6_vps_out="${YELLOW}${v6_vps}${NC}"
        v6_warp_out="${GREEN}${v6_ip:-Active} (● ${tier6})${NC}"
    else
        v6_vps_out="${GREEN}${v6_vps}${NC}"
        [[ "${v6_vps}" != "N/A" ]] && v6_vps_out="${GREEN}${v6_vps} (● Active)${NC}"
        v6_warp_out="${DIM}OFFLINE${NC}"
    fi

    local eng="Not Installed"
    if is_warp_engine_installed; then
        if is_warp_interface_up; then
            eng="${GREEN}Installed · Running${NC}"
        else
            eng="${YELLOW}Installed · Stopped${NC}"
        fi
    fi

    echo -e "${BOLD_BLUE}==============================================================${NC}"
    echo -e "${BOLD_BLUE}          🦅 BlueFalcon Server WARP (${WARP_VERSION})            ${NC}"
    echo -e "${BOLD_BLUE}==============================================================${NC}"
    echo -e "  Engine Status : ${eng}"
    echo -e "  VPS  (IPv4)   : ${v4_vps_out}"
    echo -e "  WARP (IPv4)   : ${v4_warp_out}"
    echo -e "  VPS  (IPv6)   : ${v6_vps_out}"
    echo -e "  WARP (IPv6)   : ${v6_warp_out}"
    echo -e "${BOLD_BLUE}--------------------------------------------------------------${NC}"
}

prompt_target() {
    local __var="$1"
    echo ""
    echo -e "  Select Routing Target:"
    echo -e "    ${CYAN}1.${NC} IPv4 Only"
    echo -e "    ${CYAN}2.${NC} IPv6 Only"
    echo -e "    ${CYAN}3.${NC} Dual-Stack (IPv4 & IPv6) ${DIM}[Recommended]${NC}"
    echo ""
    local t=""
    read_tty "Select target [1-3] (default 3): " t
    t="${t:-3}"
    printf -v "${__var}" '%s' "${t}"
}

# Rule 9: Lightweight Web Panel delegation
menu_web_panel() {
    if command -v bf-panel >/dev/null 2>&1; then
        if has_tty; then
            bf-panel </dev/tty
        else
            bf-panel
        fi
        restore_tty
        return
    fi

    echo ""
    echo -e "${YELLOW}[i] The unified BlueFalcon Web Panel (bf-panel) is not installed yet.${NC}"
    local ans=""
    read_tty "Install BlueFalcon Server Panel now? [Y/n]: " ans
    case "${ans:-Y}" in
        [Nn]*) return ;;
        *)
            local tmp
            tmp="$(mktemp /tmp/bf-panel-XXXXXX.sh)"
            if curl -fsSL --max-time 20 "${PANEL_INSTALLER_URL}" -o "${tmp}"; then
                chmod +x "${tmp}"
                if has_tty; then
                    bash "${tmp}" </dev/tty
                else
                    bash "${tmp}"
                fi
                rm -f "${tmp}"
                restore_tty
            else
                rm -f "${tmp}"
                echo -e "${RED}[✖] Failed to download Web Panel installer.${NC}"
                pause_prompt
            fi
            ;;
    esac
}

show_help() {
    echo "BlueFalcon Server WARP CLI (${WARP_VERSION})"
    echo ""
    echo "Usage: bf-warp [command]"
    echo ""
    echo "Commands:"
    echo "  (no args)   Open interactive Server WARP menu"
    echo "  status      Show True Server IP vs WARP IP trace status"
    echo "  toggle      Toggle WARP tunnel On/Off"
    echo "  version     Show installed version"
    echo "  help        Show this help message"
}

show_main_menu() {
    clear
    draw_warp_status
    echo ""
    echo -e "  ${CYAN}1.${NC} Install / Reconfigure WARP (Free)"
    echo -e "  ${CYAN}2.${NC} Install / Upgrade WARP+ (License Key)"
    echo -e "  ${CYAN}3.${NC} Toggle WARP On/Off"
    echo -e "  ${CYAN}4.${NC} Remove WARP Routing Engine"
    echo -e "  ${DIM}--------------------------------------------------------------${NC}"
    echo -e "  ${CYAN}5.${NC} Web Panel (${CYAN}bf-panel${NC})"
    echo -e "  ${CYAN}6.${NC} Update Server WARP"
    echo -e "  ${CYAN}7.${NC} Uninstall Server WARP"
    echo -e "  ${CYAN}0.${NC} Exit"
    echo ""
}

main() {
    case "${1:-}" in
        version|-v|--version)
            echo "BlueFalcon Server WARP ${WARP_VERSION}"
            exit 0
            ;;
        help|-h|--help)
            show_help
            exit 0
            ;;
        status)
            echo ""
            draw_warp_status
            echo ""
            exit 0
            ;;
        toggle)
            require_root
            action_toggle_warp
            exit $?
            ;;
        "") ;;
        *)
            echo -e "${RED}[✖] Unknown command: $1${NC}"
            show_help
            exit 1
            ;;
    esac

    require_root

    while true; do
        show_main_menu
        local choice=""
        read_tty "Select option [0-7]: " choice
        case "${choice}" in
            1)
                local t=""
                prompt_target t
                if [[ "${t}" =~ ^[1-3]$ ]]; then
                    echo ""
                    action_install_warp "${t}" "free"
                else
                    echo -e "${RED}[✖] Invalid target.${NC}"
                fi
                pause_prompt
                ;;
            2)
                echo ""
                local key=""
                read_tty "Enter WARP+ License Key: " key
                if [[ -n "${key}" ]]; then
                    local t=""
                    prompt_target t
                    if [[ "${t}" =~ ^[1-3]$ ]]; then
                        echo ""
                        action_install_warp "${t}" "${key}"
                    else
                        echo -e "${RED}[✖] Invalid target.${NC}"
                    fi
                else
                    echo -e "${YELLOW}[!] License key cannot be empty.${NC}"
                fi
                pause_prompt
                ;;
            3)
                echo ""
                action_toggle_warp
                pause_prompt
                ;;
            4)
                echo ""
                local c=""
                read_tty "Remove WARP routing engine & wgcf config from server? [y/N]: " c
                case "${c}" in
                    [Yy]|[Yy][Ee][Ss]) action_purge_warp_engine ;;
                    *) echo -e "${CYAN}[i]${NC} Cancelled." ;;
                esac
                pause_prompt
                ;;
            5) menu_web_panel ;;
            6)
                echo ""
                BF_NO_LAUNCH=1 BF_NON_INTERACTIVE=1 bash "${INSTALL_DIR}/install.sh"
                pause_prompt
                ;;
            7)
                if [[ -x "${INSTALL_DIR}/uninstall.sh" ]]; then
                    if has_tty; then
                        bash "${INSTALL_DIR}/uninstall.sh" </dev/tty
                    else
                        bash "${INSTALL_DIR}/uninstall.sh"
                    fi
                    [[ ! -d "${INSTALL_DIR}" ]] && exit 0
                else
                    echo -e "${RED}[✖] Uninstaller not found.${NC}"
                    pause_prompt
                fi
                ;;
            0)
                echo -e "\n${GREEN}[✔]${NC} Exiting bf-warp.\n"
                exit 0
                ;;
            *)
                echo -e "\n${RED}[✖] Invalid option.${NC}"
                sleep 1
                ;;
        esac
    done
}

main "$@"
