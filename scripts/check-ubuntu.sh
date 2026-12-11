#!/usr/bin/env bash
# Read-only checks for the external dependencies used by this Neovim configuration.
set -euo pipefail

FAILED=0

log() { printf '%s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; return 1; }

version_ge() {
    [[ $1 =~ ^[0-9]+(\.[0-9]+){1,3}$ && $2 =~ ^[0-9]+(\.[0-9]+){1,3}$ ]] || return 1
    local -a actual required
    local index left right
    IFS=. read -r -a actual <<< "$1"
    IFS=. read -r -a required <<< "$2"
    for index in 0 1 2 3; do
        left=${actual[index]:-0}; right=${required[index]:-0}
        if ((10#$left > 10#$right)); then return 0; fi
        if ((10#$left < 10#$right)); then return 1; fi
    done
}

command_version() {
    local output
    output=$("$@" 2>/dev/null) || return 1
    [[ $output =~ ([0-9]+\.[0-9]+\.[0-9]+) ]] || return 1
    printf '%s\n' "${BASH_REMATCH[1]}"
}

read_ubuntu() {
    [[ -r /etc/os-release ]] || { die 'Cannot read /etc/os-release.'; return 1; }
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ ${ID:-} == ubuntu ]] || { die 'This script supports Ubuntu only.'; return 1; }
}

check_version() {
    local name=$1 minimum=$2 version requirement
    shift 2
    requirement=${minimum:+">=$minimum"}
    requirement=${requirement:-available}
    version=$(command_version "$@") || version='unavailable'
    if [[ $version != unavailable ]] && { [[ -z $minimum ]] || version_ge "$version" "$minimum"; }; then
        log "[OK] $name: $version (requires $requirement)"
    else
        log "[MISSING/OLD] $name: $version (requires $requirement)"
        FAILED=1
    fi
}

check_neovim() {
    local output version='unavailable'
    output=$(nvim --version 2>/dev/null) || output=''
    if [[ $output =~ NVIM[[:space:]]v([0-9]+\.[0-9]+\.[0-9]+) ]]; then version=${BASH_REMATCH[1]}; fi
    if version_ge "$version" 0.11.3 && [[ $output == *LuaJIT* ]]; then
        log "[OK] Neovim: $version (requires >=0.11.3, LuaJIT)"
    else
        log "[MISSING/OLD] Neovim: $version (requires >=0.11.3, LuaJIT)"
        FAILED=1
    fi
}

check_node() {
    local version
    version=$(command_version node --version) || version='unavailable'
    # TypeScript Language Server 6.1.0 declares node >=22.22.2.
    if version_ge "$version" 22.22.2; then
        log "[OK] Node.js: $version (requires >=22.22.2, TypeScript LSP)"
    else
        log "[MISSING/OLD] Node.js: $version (requires >=22.22.2, TypeScript LSP)"
        FAILED=1
    fi
}

check_dotnet() {
    local output version remainder versions=''
    output=$(dotnet --list-sdks 2>/dev/null) || output=''
    while read -r version remainder; do
        if [[ -n $version ]]; then versions+="${versions:+, }$version"; fi
    done <<< "$output"
    versions=${versions:-not found or SDK unavailable}
    if [[ $output =~ (^|$'\n')10\.0\.[0-9]+[[:space:]]+\[ ]]; then
        log "[OK] .NET SDK (C#): $versions (requires 10.0 SDK)"
    else
        log "[OPTIONAL] .NET SDK (C#): $versions (requires 10.0 SDK)"
        log 'C# LSP will be disabled.'
    fi
}

check_tool() {
    local name=$1 tool
    shift
    for tool in "$@"; do
        if command -v "$tool" >/dev/null 2>&1; then
            log "[OK] $name: $tool"
            return
        fi
    done
    log "[MISSING] $name: requires one of $*"
    FAILED=1
}

check_clipboard() {
    local provider=''
    if [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null 2>&1 && command -v wl-paste >/dev/null 2>&1; then
        provider=wl-clipboard
    elif [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v waycopy >/dev/null 2>&1 && command -v waypaste >/dev/null 2>&1; then
        provider=wayclip
    elif [[ -n ${DISPLAY:-} ]] && command -v xsel >/dev/null 2>&1; then
        provider=xsel
    elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null 2>&1; then
        provider=xclip
    elif command -v win32yank.exe >/dev/null 2>&1; then
        provider=win32yank
    fi
    if [[ -n $provider ]]; then
        log "[OK] System clipboard: $provider"
    else
        log '[OPTIONAL] System clipboard: local provider not detected; see :checkhealth vim.provider'
    fi
}

check_dependencies() {
    FAILED=0
    check_neovim
    check_version Git 2.19.0 git --version
    check_version ripgrep '' rg --version
    check_node
    check_version npm '' npm --version
    check_tool 'Download (Mason)' curl wget
    check_tool 'ZIP extraction (Mason)' unzip
    check_tool 'TAR extraction (Mason)' gtar tar
    check_tool 'Gzip decompression (LuaLS)' gzip
    check_dotnet
    check_clipboard
    if ((FAILED)); then
        log 'Dependency check failed. Install or update the reported requirements, then run this check again.'
    else
        log 'All required Neovim dependencies are available.'
    fi
    return "$FAILED"
}

main() {
    local argument
    for argument in "$@"; do
        case $argument in
            --help|-h) log 'Usage: ./scripts/check-ubuntu.sh'; return ;;
            *) die "Unknown option: $argument"; return 1 ;;
        esac
    done
    read_ubuntu
    check_dependencies
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
