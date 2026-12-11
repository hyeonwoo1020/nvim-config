#!/usr/bin/env bash
# External dependencies only. Plugins and language servers are installed by Neovim.
set -euo pipefail

NVIM_INSTALL_VERSION=0.12.6
NVIM_MIN_VERSION=0.11.3
NODE_MIN_VERSION=22.0.0
DEPS_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps"
DEPS_BIN="$DEPS_ROOT/bin"
CHECK_ONLY=0
DRY_RUN=0
APT_UPDATED=0
WORK_DIR=''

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

nvim_ready() {
    local output version
    output=$(nvim --version 2>/dev/null) || return 1
    [[ $output =~ NVIM[[:space:]]v([0-9]+\.[0-9]+\.[0-9]+) ]] || return 1
    version=${BASH_REMATCH[1]}
    [[ $output == *LuaJIT* ]] || return 1
    version_ge "$version" "$NVIM_MIN_VERSION"
}

node_ready() {
    local version npm_version
    version=$(command_version node --version) || return 1
    version_ge "$version" "$NODE_MIN_VERSION" || return 1
    [[ $(node -p 'Boolean(process.release.lts)' 2>/dev/null) == true ]] || return 1
    npm_version=$(command_version npm --version) || return 1
    version_ge "$npm_version" 7.0.0
}

dotnet_ready() {
    local output
    output=$(dotnet --list-sdks 2>/dev/null) || return 1
    [[ $output =~ (^|$'\n')10\.0\.[0-9]+[[:space:]] ]]
}

read_ubuntu() {
    [[ -r /etc/os-release ]] || { die 'Cannot read /etc/os-release.'; return 1; }
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ ${ID:-} == ubuntu ]] || { die 'This script supports Ubuntu only.'; return 1; }
    version_ge "${VERSION_ID:-0.0}" 22.04 || { die 'Ubuntu 22.04 or newer is required.'; return 1; }
}

run_root() {
    if ((DRY_RUN)); then printf '[DRY-RUN] sudo'; printf ' %q' "$@"; printf '\n'
    elif ((EUID == 0)); then "$@"
    else sudo -- "$@"
    fi
}

apt_update() {
    if ((!APT_UPDATED)); then
        run_root apt-get update
        APT_UPDATED=1
    fi
}

package_installed() {
    [[ $(dpkg-query -W -f='${Status}' "$1" 2>/dev/null) == 'install ok installed' ]]
}

ensure_packages() {
    local package
    local -a missing=()
    for package in "$@"; do
        if ! package_installed "$package"; then missing+=("$package"); fi
    done
    if ((${#missing[@]})); then
        apt_update
        run_root env DEBIAN_FRONTEND=noninteractive apt-get install --yes --no-remove --no-install-recommends "${missing[@]}"
    fi
}

ensure_dotnet() {
    if dotnet_ready; then log '[OK] .NET 10 SDK'; return; fi
    apt_update
    if ! apt-cache show dotnet-sdk-10.0 >/dev/null 2>&1; then
        ensure_packages software-properties-common
        run_root add-apt-repository --yes ppa:dotnet/backports
        run_root apt-get update
    fi
    run_root env DEBIAN_FRONTEND=noninteractive apt-get install --yes --no-remove --no-install-recommends dotnet-sdk-10.0
}

workspace() {
    if [[ -z $WORK_DIR ]]; then
        WORK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/nvim-deps.XXXXXXXX")
    fi
}

cleanup() {
    if [[ -n $WORK_DIR && -d $WORK_DIR ]]; then
        case $WORK_DIR in
            "${TMPDIR:-/tmp}"/nvim-deps.*) rm -rf -- "$WORK_DIR" ;;
        esac
    fi
}

fetch() { curl --fail --location --retry 3 --proto '=https' --tlsv1.2 "$1" --output "$2"; }

verify_sha256() {
    [[ $1 =~ ^[[:xdigit:]]{64}$ ]] || { die 'Invalid SHA256 checksum.'; return 1; }
    printf '%s  %s\n' "$1" "$2" | sha256sum --check --status || { die "Checksum mismatch: $2"; return 1; }
}

ensure_neovim() {
    if nvim_ready; then log "[OK] Neovim $(command_version nvim --version)"; return; fi
    if ((DRY_RUN)); then log "[DRY-RUN] Install official Neovim $NVIM_INSTALL_VERSION ($MACHINE), verify SHA256, link $DEPS_BIN/nvim"; return; fi
    workspace
    local asset checksum directory
    # SHA256 digests from the official v0.12.6 GitHub release assets.
    case $MACHINE in
        x86_64) asset=nvim-linux-x86_64; checksum=474430d53e6264f6d6dd18db42d6dc9df3a1b56ca9e88a325bbf860e1a811d87 ;;
        aarch64|arm64) asset=nvim-linux-arm64; checksum=8f1f64a0bdb97247034038c3823c6cbad5bdf9ecd5751b85494b71c3ee04c815 ;;
    esac
    directory="$DEPS_ROOT/neovim/v$NVIM_INSTALL_VERSION"
    if [[ ! -x $directory/bin/nvim ]]; then
        [[ ! -e $directory ]] || { die "Incomplete managed installation: $directory"; return 1; }
        fetch "https://github.com/neovim/neovim/releases/download/v$NVIM_INSTALL_VERSION/$asset.tar.gz" "$WORK_DIR/nvim.tar.gz"
        verify_sha256 "$checksum" "$WORK_DIR/nvim.tar.gz"
        mkdir -p "$WORK_DIR/neovim" "$DEPS_ROOT/neovim" "$DEPS_BIN"
        tar -xzf "$WORK_DIR/nvim.tar.gz" -C "$WORK_DIR/neovim"
        mv -- "$WORK_DIR/neovim/$asset" "$directory"
    fi
    mkdir -p "$DEPS_BIN"
    ln -sfnT -- "$directory/bin/nvim" "$DEPS_BIN/nvim"
    hash -r
}

ensure_node() {
    if node_ready; then log "[OK] Node.js LTS $(command_version node --version) + npm"; return; fi
    if ((DRY_RUN)); then log "[DRY-RUN] Install latest official Node.js LTS >=22 ($MACHINE), verify SHA256, link node/npm/npx"; return; fi
    workspace
    local version architecture asset checksum directory command
    fetch 'https://nodejs.org/dist/index.json' "$WORK_DIR/node-index.json"
    version=$(python3 -c 'import json,sys; releases=json.load(open(sys.argv[1])); print(next(r["version"] for r in releases if r.get("lts") and int(r["version"].split(".")[0][1:]) >= 22))' "$WORK_DIR/node-index.json")
    [[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { die 'Invalid Node.js release version.'; return 1; }
    case $MACHINE in x86_64) architecture=x64 ;; aarch64|arm64) architecture=arm64 ;; esac
    asset="node-$version-linux-$architecture"
    directory="$DEPS_ROOT/node/$version"
    if [[ ! -x $directory/bin/node ]]; then
        [[ ! -e $directory ]] || { die "Incomplete managed installation: $directory"; return 1; }
        fetch "https://nodejs.org/dist/$version/SHASUMS256.txt" "$WORK_DIR/node-checksums.txt"
        checksum=$(awk -v filename="$asset.tar.xz" '$2 == filename { print $1; found=1; exit } END { if (!found) exit 1 }' "$WORK_DIR/node-checksums.txt")
        fetch "https://nodejs.org/dist/$version/$asset.tar.xz" "$WORK_DIR/node.tar.xz"
        verify_sha256 "$checksum" "$WORK_DIR/node.tar.xz"
        mkdir -p "$WORK_DIR/node" "$DEPS_ROOT/node" "$DEPS_BIN"
        tar -xJf "$WORK_DIR/node.tar.xz" -C "$WORK_DIR/node"
        mv -- "$WORK_DIR/node/$asset" "$directory"
    fi
    mkdir -p "$DEPS_BIN"
    for command in node npm npx; do ln -sfnT -- "$directory/bin/$command" "$DEPS_BIN/$command"; done
    hash -r
}

append_profile_source() {
    local profile=$1 source_line=$2
    if [[ ! -f $profile ]] || ! grep -Fqx -- "$source_line" "$profile"; then
        printf '\n# Neovim dependencies\n%s\n' "$source_line" >> "$profile"
    fi
}

configure_path() {
    [[ -d $DEPS_BIN ]] || return 0
    local profile
    local source_line='[ ! -r "${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/env.sh" ] || . "${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/env.sh"'
    if ((DRY_RUN)); then log '[DRY-RUN] Add the managed dependency PATH to ~/.profile and ~/.bashrc'; return; fi
    cat > "$DEPS_ROOT/env.sh" <<'ENV'
# Managed by the Neovim dependency installer.
_nvim_deps_bin="${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/bin"
case ":$PATH:" in
    *":$_nvim_deps_bin:"*) ;;
    *) PATH="$_nvim_deps_bin:$PATH" ;;
esac
export PATH
unset _nvim_deps_bin
ENV
    for profile in "$HOME/.profile" "$HOME/.bashrc"; do
        append_profile_source "$profile" "$source_line"
    done
}

check_dependencies() {
    local failed=0 command version
    if nvim_ready; then log '[OK] Neovim >=0.11.3 (LuaJIT)'; else log '[MISSING/OLD] Neovim >=0.11.3 with LuaJIT'; failed=1; fi
    if node_ready; then log '[OK] Node.js LTS >=22 + npm'; else log '[MISSING/OLD] Node.js LTS >=22 + npm'; failed=1; fi
    if dotnet_ready; then log '[OK] .NET 10 SDK'; else log '[MISSING] .NET 10 SDK'; failed=1; fi
    version=$(command_version git --version) || version=0.0.0
    if version_ge "$version" 2.19.0; then log '[OK] Git >=2.19'; else log '[MISSING/OLD] Git >=2.19'; failed=1; fi
    version=$(command_version python3 --version) || version=0.0.0
    if version_ge "$version" 3.10.0; then log '[OK] Python >=3.10'; else log '[MISSING/OLD] Python >=3.10'; failed=1; fi
    for command in rg curl tar gzip xz unzip sha256sum xclip wl-copy; do
        if command -v "$command" >/dev/null 2>&1; then log "[OK] $command"; else log "[MISSING] $command"; failed=1; fi
    done
    python3 -m pip --version >/dev/null 2>&1 || { log '[MISSING] Python pip'; failed=1; }
    python3 -c 'import venv, ensurepip' >/dev/null 2>&1 || { log '[MISSING] Python venv/ensurepip'; failed=1; }
    return "$failed"
}

main() {
    local argument
    for argument in "$@"; do
        case $argument in
            --check) CHECK_ONLY=1 ;;
            --dry-run) DRY_RUN=1 ;;
            --help|-h) log 'Usage: ./scripts/install-ubuntu.sh [--check | --dry-run]'; return ;;
            *) die "Unknown option: $argument"; return 1 ;;
        esac
    done
    ((!(CHECK_ONLY && DRY_RUN))) || { die 'Choose --check or --dry-run.'; return 1; }
    read_ubuntu
    MACHINE=$(uname -m)
    case $MACHINE in x86_64|aarch64|arm64) ;; *) die "Unsupported architecture: $MACHINE"; return 1 ;; esac
    [[ $DEPS_ROOT == /* ]] || { die 'XDG_DATA_HOME must be an absolute path.'; return 1; }
    export PATH="$DEPS_BIN:$PATH"
    if ((CHECK_ONLY)); then check_dependencies; return; fi
    command -v apt-get >/dev/null || { die 'apt-get is required.'; return 1; }
    if ((!DRY_RUN && EUID != 0)); then command -v sudo >/dev/null || { die 'sudo is required.'; return 1; }; fi
    ensure_packages git ripgrep ca-certificates curl tar gzip xz-utils unzip python3 python3-pip python3-venv xclip wl-clipboard libstdc++6
    ensure_dotnet
    ensure_neovim
    ensure_node
    configure_path
    if ((DRY_RUN)); then log 'Dry run complete. No packages or profiles were changed.'; return; fi
    check_dependencies
    log 'Dependencies ready.'
    if [[ -f $DEPS_ROOT/env.sh ]]; then
        log 'Open a new terminal, or run:'
        log '. "${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/env.sh"'
    fi
    log 'Start nvim; lazy.nvim and Mason install the configured plugins and language servers.'
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    trap cleanup EXIT
    main "$@"
fi
