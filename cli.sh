#!/usr/bin/env bash
# ==============================================================================
# BlueFalcon WARP Server — Standalone CLI (bf-warp)
# Version: v1.13
# Install Path: /opt/bluefalcon/warp
# Global Shortcut: bf-warp
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
readonly SCRIPT_DIR
readonly INSTALL_DIR="/opt/bluefalcon/warp"
readonly WARP_VERSION_URL="https://raw.githubusercontent.com/bluefalcon2270/bluefalcon-warp-server/main/VERSION"

# shellcheck source=core/actions.sh
source "${SCRIPT_DIR}/core/actions.sh"

if [[ -f "${SCRIPT_DIR}/VERSION" ]]; then
    WARP_VERSION="$(tr -d '[:space:]' < "${SCRIPT_DIR}/VERSION")"
else
    WARP_VERSION="v1.13"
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
trap 'restore_tty; echo -e "\n${YELLOW}[!] Cancelled.${NC}\n"; exit 130' INT TERM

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

detect_current_target() {
    if [[ -f "${WGCF_CONF}" ]]; then
        local allowed
        allowed="$(grep -E '^AllowedIPs' "${WGCF_CONF}" | head -n 1 | cut -d= -f2- | tr -d '[:space:]')"
        if [[ "${allowed}" == "0.0.0.0/0" ]]; then
            echo "1"; return
        elif [[ "${allowed}" == "::/0" ]]; then
            echo "2"; return
        fi
    fi
    echo "3"
}

draw_status_block() {
    local v4_vps v6_vps v4_trace v6_trace v4_st v4_ip v6_st v6_ip
    v4_vps="$(get_true_vps_ipv4)"
    v6_vps="$(get_true_vps_ipv6)"
    v4_trace="$(query_cf_trace 4)"
    v6_trace="$(query_cf_trace 6)"
    IFS='|' read -r v4_st v4_ip <<< "${v4_trace}"
    IFS='|' read -r v6_st v6_ip <<< "${v6_trace}"

    local state_badge
    if is_warp_engine_installed; then
        if is_warp_interface_up; then
            state_badge="${GREEN}[Running]${NC}"
        else
            state_badge="${RED}[Stopped]${NC}"
        fi
    else
        state_badge="${RED}[Not Configured]${NC}"
    fi

    echo -e "  WARP      : ${state_badge}"
    echo ""

    if [[ "${v4_st}" == "on" || "${v4_st}" == "plus" ]]; then
        printf "  VPS IPv4  : %-22s\n" "${v4_vps}"
    else
        printf "  VPS IPv4  : %-22s ${GREEN}[Active]${NC}\n" "${v4_vps}"
    fi

    if [[ "${v6_st}" == "on" || "${v6_st}" == "plus" ]]; then
        printf "  VPS IPv6  : %-22s\n" "${v6_vps}"
    else
        if [[ "${v6_vps}" != "N/A" ]]; then
            printf "  VPS IPv6  : %-22s ${GREEN}[Active]${NC}\n" "${v6_vps}"
        else
            printf "  VPS IPv6  : %-22s\n" "${v6_vps}"
        fi
    fi

    echo ""

    if [[ "${v4_st}" == "on" || "${v4_st}" == "plus" ]]; then
        local tag4="Active"
        [[ "${v4_st}" == "plus" ]] && tag4="WARP+"
        printf "  WARP IPv4 : %-22s ${GREEN}[%s]${NC}\n" "${v4_ip:-Connected}" "${tag4}"
    else
        printf "  WARP IPv4 : ${DIM}[Offline]${NC}\n"
    fi

    if [[ "${v6_st}" == "on" || "${v6_st}" == "plus" ]]; then
        local tag6="Active"
        [[ "${v6_st}" == "plus" ]] && tag6="WARP+"
        printf "  WARP IPv6 : %-22s ${GREEN}[%s]${NC}\n" "${v6_ip:-Connected}" "${tag6}"
    else
        printf "  WARP IPv6 : ${DIM}[Offline]${NC}\n"
    fi
}

menu_change_routing_mode() {
    clear
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo -e "${BOLD_BLUE}               Change Routing Mode                ${NC}"
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo ""
    echo -e "  ${CYAN}1.${NC} IPv4 Only"
    echo -e "  ${CYAN}2.${NC} IPv6 Only"
    echo -e "  ${CYAN}3.${NC} Dual-Stack (IPv4 & IPv6)"
    echo -e "  ${CYAN}0.${NC} Back"
    echo ""

    local t=""
    while true; do
        read_tty "Select target [default: 3]: " t
        t="${t:-3}"
        if [[ "${t}" == "0" ]]; then
            return 0
        elif [[ "${t}" =~ ^[1-3]$ ]]; then
            break
        fi
        echo -e "${RED}[✖] Invalid option. Choose 0–3.${NC}"
    done

    echo ""
    action_install_warp "${t}" "free"
    pause_prompt
}

menu_upgrade_warp_plus() {
    clear
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo -e "${BOLD_BLUE}                 Upgrade to WARP+                 ${NC}"
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo ""

    local key=""
    read_tty "Enter WARP+ License Key (0 to cancel): " key
    if [[ -z "${key}" || "${key}" == "0" ]]; then
        return 0
    fi

    local cur_target
    cur_target="$(detect_current_target)"
    echo ""
    action_install_warp "${cur_target}" "${key}"
    pause_prompt
}

menu_update_warp() {
    clear
    local latest_ver=""
    latest_ver="$(curl -fsSL --max-time 6 "${WARP_VERSION_URL}" 2>/dev/null | tr -d '[:space:]' || true)"
    latest_ver="${latest_ver:-${WARP_VERSION}}"

    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo -e "${BOLD_BLUE}         🦅 BlueFalcon WARP Server (${WARP_VERSION})         ${NC}"
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo ""

    if [[ "${WARP_VERSION}" == "${latest_ver}" ]]; then
        echo -e "  Status          : ${GREEN}Up to date${NC}"
        echo -e "  Current Version : ${BOLD}${WARP_VERSION}${NC}"
        echo -e "  Latest Version  : ${BOLD}${latest_ver}${NC}"
        pause_prompt
        return 0
    fi

    echo -e "  Status          : ${GREEN}Already installed${NC}"
    echo -e "  Current Version : ${BOLD}${WARP_VERSION}${NC}"
    echo -e "  Latest Version  : ${CYAN}${BOLD}${latest_ver}${NC}"
    echo ""

    local upd=""
    read_tty "Update BlueFalcon WARP Server to ${latest_ver}? [Y/n]: " upd
    case "${upd:-Y}" in
        [Nn]*) return 0 ;;
        *)
            echo ""
            BF_NO_LAUNCH=1 BF_NON_INTERACTIVE=1 bash "${INSTALL_DIR}/install.sh"
            pause_prompt
            if has_tty; then
                exec "${INSTALL_DIR}/cli.sh" </dev/tty
            else
                exec "${INSTALL_DIR}/cli.sh"
            fi
            ;;
    esac
}

show_help() {
    echo "BlueFalcon WARP Server (${WARP_VERSION})"
    echo ""
    echo "Usage: bf-warp [command]"
    echo ""
    echo "Commands:"
    echo "  (no args)   Open interactive WARP Server menu"
    echo "  status      Show True Server IP vs WARP IP status"
    echo "  toggle      Start / Stop WARP tunnel"
    echo "  version     Show installed version"
    echo "  help        Show this help message"
}

show_main_menu() {
    clear
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo -e "${BOLD_BLUE}         🦅 BlueFalcon WARP Server (${WARP_VERSION})         ${NC}"
    echo -e "${BOLD_BLUE}==================================================${NC}"
    echo ""
    draw_status_block
    echo ""
    echo -e "${DIM}--------------------------------------------------${NC}"
    echo ""
    echo -e "  ${CYAN}1.${NC} Start / Stop WARP"
    echo -e "  ${CYAN}2.${NC} Change Routing Mode"
    echo -e "  ${CYAN}3.${NC} Upgrade to WARP+"
    echo -e "  ${CYAN}4.${NC} Update WARP Server"
    echo -e "  ${CYAN}5.${NC} Uninstall WARP Server"
    echo -e "  ${CYAN}0.${NC} Exit"
    echo ""
}

main() {
    case "${1:-}" in
        version|-v|--version)
            echo "BlueFalcon WARP Server ${WARP_VERSION}"
            exit 0
            ;;
        help|-h|--help)
            show_help
            exit 0
            ;;
        status)
            echo ""
            echo -e "${BOLD_BLUE}==================================================${NC}"
            echo -e "${BOLD_BLUE}         🦅 BlueFalcon WARP Server (${WARP_VERSION})         ${NC}"
            echo -e "${BOLD_BLUE}==================================================${NC}"
            echo ""
            draw_status_block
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
        read_tty "Select option [0-5]: " choice
        case "${choice}" in
            1)
                if ! is_warp_engine_installed; then
                    menu_change_routing_mode
                else
                    echo ""
                    action_toggle_warp
                    pause_prompt
                fi
                ;;
            2) menu_change_routing_mode ;;
            3) menu_upgrade_warp_plus ;;
            4) menu_update_warp ;;
            5)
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
                echo -e "\nBye! Run '${CYAN}bf-warp${NC}' anytime.\n"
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
