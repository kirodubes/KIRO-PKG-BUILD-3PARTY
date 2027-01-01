#!/bin/bash
set -euo pipefail
#####################################################################
# Author    : Erik Dubois
# Website   : https://kiroproject.be
#####################################################################
#
#   DO NOT JUST RUN THIS. EXAMINE AND JUDGE. RUN AT YOUR OWN RISK.
#
# Purpose:
#   Bring every AUR-backed package directory in this repo up to date
#   with its current AUR tree. Each AUR repo is cloned once into
#   ~/.cache/kiro-aur/<pkg> and then rsync'ed into the package dir, so
#   companion files (.install scripts, pacman hooks, .json, patches)
#   travel with the PKGBUILD instead of drifting out of sync.
#
#   Packages carrying a Kiro local delta declare it in packages.conf as
#   an explicit patch under patches/<pkg>/. The patch is replayed on top
#   of the fresh AUR tree and -- if it no longer applies -- the package
#   is reported for manual attention rather than shipped unpatched.
#
#   The delta list is deliberately explicit rather than auto-detected by
#   diffing against the AUR: for a package that is merely STALE, that
#   diff is the staleness itself, and replaying it would revert the very
#   update the sync just pulled in.
#
#   Nothing new lands unseen: when a recipe changed, the script shows the
#   changed lines and the kiro-aur-check findings, and asks. Without a yes
#   (or without a terminal) the package keeps the recipe it had.
#
#   Run with --check to report what would change without writing or asking.
#
# Why:
#   Nothing in the old flow ever looked at upstream. Fixed-version
#   packages went stale in place (lastpass sat 4 releases behind) and
#   VCS packages never rebuilt, because the local PKGBUILD literals
#   they were compared against never changed.
#   The review is there because we sign and ship what comes in here: the
#   Debian anacron backdoor (CVE-2026-159651) was an ordinary-looking
#   packaging patch that nobody questioned for a year.
#####################################################################

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

#####################################################################
# Colors
#####################################################################
if command -v tput >/dev/null 2>&1 && [[ -t 1 ]]; then
    RED="$(tput setaf 1)"
    GREEN="$(tput setaf 2)"
    YELLOW="$(tput setaf 3)"
    BLUE="$(tput setaf 4)"
    CYAN="$(tput setaf 6)"
    RESET="$(tput sgr0)"
else
    RED="" GREEN="" YELLOW="" BLUE="" CYAN="" RESET=""
fi

#####################################################################
# Logging
#####################################################################
log_section() {
    echo
    echo "${GREEN}############################################################################${RESET}"
    echo "$1"
    echo "${GREEN}############################################################################${RESET}"
    echo
}

log_info() {
    echo
    echo "${BLUE}############################################################################${RESET}"
    echo "$1"
    echo "${BLUE}############################################################################${RESET}"
    echo
}

log_warn() {
    echo
    echo "${YELLOW}############################################################################${RESET}"
    echo "$1"
    echo "${YELLOW}############################################################################${RESET}"
    echo
}

log_error() {
    echo
    echo "${RED}############################################################################${RESET}"
    echo "$1"
    echo "${RED}############################################################################${RESET}"
    echo
}

log_success() {
    echo
    echo "${GREEN}############################################################################${RESET}"
    echo "$1"
    echo "${GREEN}############################################################################${RESET}"
    echo
}

#####################################################################
# Error handling
#####################################################################
on_error() {
    local lineno="$1"
    local cmd="$2"
    echo
    echo "${RED}ERROR on line ${lineno}: ${cmd}${RESET}"
    echo
    sleep 10
}

trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

#####################################################################
# Configuration
#####################################################################
CACHE_DIR="${HOME}/.cache/kiro-aur"
AUR_BASE="https://aur.archlinux.org"
CHECK_ONLY="false"
FAILED_PKGS=()
CHANGED_PKGS=()
HELD_PKGS=()
STAGE_DIR=""
AUR_CHECK="/usr/local/bin/kiro-aur-check"

# build.sh and our state files are ours, not AUR's -- protect them.
OUR_FILES=(--exclude=.git --exclude=build.sh --exclude=.build-state
    --exclude=.current-version --exclude=.previous-version)

# shellcheck source=packages.conf
source "${SCRIPT_DIR}/packages.conf"

#####################################################################
# Functions
#####################################################################
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --check) CHECK_ONLY="true" ;;
            *) log_error "Unknown option: $1"; exit 1 ;;
        esac
        shift
    done
}

# Every package dir on disk must be classified in packages.conf, so a new
# folder cannot slip through the sync unnoticed.
validate_classification() {
    local dir name missing=()

    for dir in "${SCRIPT_DIR}"/*/; do
        name="$(basename "${dir}")"
        [[ -f "${dir}/PKGBUILD" ]] || continue
        [[ -v PKG_CLASS[${name}] ]] || missing+=("${name}")
    done

    if [[ "${#missing[@]}" -gt 0 ]]; then
        log_error "Unclassified package dirs (add them to packages.conf):
$(printf '  %s\n' "${missing[@]}")"
        exit 1
    fi
}

fetch_aur_tree() {
    local pkg="$1"
    local cache="${CACHE_DIR}/${pkg}"

    if [[ -d "${cache}/.git" ]]; then
        git -C "${cache}" fetch --quiet origin
        git -C "${cache}" reset --quiet --hard origin/HEAD
    else
        rm -rf "${cache}"
        git clone --quiet "${AUR_BASE}/${pkg}.git" "${cache}"
    fi
}

# Kiro deltas are declared in packages.conf, never inferred. Each is a
# -p1 patch under patches/<pkg>/ applied after the AUR tree lands.
apply_kiro_patches() {
    local pkg="$1"
    local target="$2"
    local dir="${SCRIPT_DIR}/patches/${pkg}"
    local p

    [[ -d "${dir}" ]] || return 0

    for p in "${dir}"/*.patch; do
        [[ -e "${p}" ]] || continue
        if ! patch -p1 --forward --no-backup-if-mismatch -d "${target}" < "${p}" >/dev/null 2>&1; then
            log_error "${pkg}: Kiro patch does not apply: $(basename "${p}")
The AUR tree has moved under it. Resolve by hand, then update the patch."
            return 1
        fi
    done
}

# What would change in the package dir. .SRCINFO is left out: it only repeats
# the PKGBUILD. Control characters become '?', so that a recipe cannot hide
# lines from the reader with terminal escape codes.
recipe_diff() {
    local target="$1"
    local stage="$2"
    local rc=0

    diff -ruN --no-dereference --exclude=.SRCINFO "${OUR_FILES[@]}" \
        "${target}" "${stage}" > "${STAGE_DIR}/recipe.diff" || rc=$?
    if [[ "${rc}" -gt 1 ]]; then
        log_error "Could not compare ${target} with the AUR"
        return 1
    fi
    LC_ALL=C tr '\000-\010\013-\037\177' '?' < "${STAGE_DIR}/recipe.diff"
}

show_diff() {
    awk -v red="${RED}" -v green="${GREEN}" -v cyan="${CYAN}" -v reset="${RESET}" '
        /^(diff|---|\+\+\+|@@)/ { print cyan $0 reset; next }
        /^\+/ { print green $0 reset; next }
        /^-/  { print red $0 reset; next }
        { print }
    ' <<< "$1"
}

# Show the changes and the scanner's findings, then ask. Returns 1 for
# anything but a clear yes.
review_recipe() {
    local pkg="$1"
    local stage="$2"
    local changes="$3"
    local answer=""

    log_warn "${pkg}: the AUR recipe changed. Read the lines below."
    show_diff "${changes}"

    if [[ ! -x "${AUR_CHECK}" || ! -x /usr/bin/cachyos-pi-scan ]]; then
        log_warn "${pkg}: kiro-aur-check or cachyos-pi-scan is missing, so only the lines above were shown"
    elif ! PKGBASE="${pkg}" "${AUR_CHECK}" "${stage}"; then
        return 1
    fi

    if ! { : < /dev/tty; } 2>/dev/null; then
        log_warn "${pkg}: no terminal to ask on"
        return 1
    fi
    printf '%s ' "${YELLOW}Use this new recipe for ${pkg}? [y/N]${RESET}" > /dev/tty
    read -r answer < /dev/tty || answer=""
    [[ "${answer}" == [yY] ]]
}

# The new recipe is put together in a temporary folder, Kiro patches
# included, so the package dir is only written after the review.
sync_package() {
    local pkg="$1"
    local target="${SCRIPT_DIR}/${pkg}"
    local stage="${STAGE_DIR}/${pkg}"
    local changes

    fetch_aur_tree "${pkg}"
    mkdir -p "${stage}"
    rsync -a "${OUR_FILES[@]}" "${CACHE_DIR}/${pkg}/" "${stage}/"

    if ! apply_kiro_patches "${pkg}" "${stage}"; then
        FAILED_PKGS+=("${pkg}")
        [[ "${CHECK_ONLY}" == "true" ]] || echo "${pkg}: Kiro patch failed to apply" >> /tmp/failed
        return 0
    fi

    changes="$(recipe_diff "${target}" "${stage}")"

    if [[ "${CHECK_ONLY}" == "true" ]]; then
        if [[ -n "${changes}" ]]; then
            log_info "${pkg}: AUR recipe differs — would ask, then sync"
            show_diff "${changes}"
            CHANGED_PKGS+=("${pkg}")
        fi
        return 0
    fi

    if [[ -n "${changes}" ]]; then
        if ! review_recipe "${pkg}" "${stage}" "${changes}"; then
            log_warn "${pkg}: new recipe not used, the package keeps the one it had"
            HELD_PKGS+=("${pkg}")
            return 0
        fi
        CHANGED_PKGS+=("${pkg}")
    fi

    rsync -a --delete "${OUR_FILES[@]}" "${stage}/" "${target}/"
}

sync_all() {
    local pkg class total count

    total=0
    for pkg in "${!PKG_CLASS[@]}"; do
        [[ "${PKG_CLASS[${pkg}]}" == "local" ]] && continue
        total=$((total + 1))
    done

    log_section "Syncing ${total} AUR packages into $(basename "${SCRIPT_DIR}")"

    count=0
    for pkg in $(printf '%s\n' "${!PKG_CLASS[@]}" | sort); do
        class="${PKG_CLASS[${pkg}]}"

        if [[ "${class}" == "local" ]]; then
            log_info "${pkg}: not on the AUR (class: local) — skipping sync"
            continue
        fi

        if [[ ! -d "${SCRIPT_DIR}/${pkg}" ]]; then
            log_error "${pkg}: listed in packages.conf but the directory is missing"
            FAILED_PKGS+=("${pkg}")
            continue
        fi

        count=$((count + 1))
        log_info "Package ${count} of ${total}: ${pkg} (${class})"
        sync_package "${pkg}"
    done
}

report() {
    log_section "AUR sync summary"

    if [[ "${#CHANGED_PKGS[@]}" -gt 0 ]]; then
        if [[ "${CHECK_ONLY}" == "true" ]]; then
            echo "${GREEN}Would sync:${RESET}"
        else
            echo "${GREEN}Synced:${RESET}"
        fi
        printf '  %s\n' "${CHANGED_PKGS[@]}"
    else
        echo "Nothing synced."
    fi

    if [[ "${#HELD_PKGS[@]}" -gt 0 ]]; then
        echo
        echo "${YELLOW}New recipe not used, old one kept (run again to review):${RESET}"
        printf '  %s\n' "${HELD_PKGS[@]}"
    fi

    if [[ "${#FAILED_PKGS[@]}" -gt 0 ]]; then
        echo
        echo "${RED}Needs manual attention:${RESET}"
        printf '  %s\n' "${FAILED_PKGS[@]}"
        return 1
    fi
}

#####################################################################
# Main
#####################################################################
main() {
    parse_args "$@"
    mkdir -p "${CACHE_DIR}"
    STAGE_DIR="$(mktemp -d)"
    trap 'rm -rf "${STAGE_DIR}"' EXIT
    validate_classification
    sync_all
    report

    log_success "$(basename "$0") done"
}

main "$@"
