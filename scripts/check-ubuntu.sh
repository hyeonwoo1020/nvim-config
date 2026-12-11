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
    version_ge "${VERSION_ID:-0.0}" 22.04 || { die 'Ubuntu 22.04 or newer is required.'; return 1; }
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
    if version_ge "$version" 22.0.0 && [[ $(node -p 'Boolean(process.release.lts)' 2>/dev/null) == true ]]; then
        log "[OK] Node.js: $version (requires >=22, LTS)"
    else
        log "[MISSING/OLD] Node.js: $version (requires >=22, LTS)"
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

check_dependencies() {
    FAILED=0
    check_neovim
    check_version Git 2.19.0 git --version
    check_version ripgrep '' rg --version
    check_node
    check_version npm 7.0.0 npm --version
    check_version Python 3.10.0 python3 --version
    local command
    for command in curl tar gzip xz unzip xclip wl-copy; do
        if command -v "$command" >/dev/null 2>&1; then
            log "[OK] $command: available"
        else
            log "[MISSING] $command"
            FAILED=1
        fi
    done
    if python3 -B -m pip --version >/dev/null 2>&1; then
        log '[OK] Python pip'
    else
        log '[MISSING] Python pip'
        FAILED=1
    fi
    if python3 -B -c 'import venv, ensurepip' >/dev/null 2>&1; then
        log '[OK] Python venv/ensurepip'
    else
        log '[MISSING] Python venv/ensurepip'
        FAILED=1
    fi
    check_dotnet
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
