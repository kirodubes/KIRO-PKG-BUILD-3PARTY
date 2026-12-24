#!/bin/bash
set -euo pipefail
#####################################################################
# Author    : Erik Dubois
# Website   : https://kiroproject.be
#####################################################################
#
#   DO NOT JUST RUN THIS. EXAMINE AND JUDGE. RUN AT YOUR OWN RISK.
#
#   Purpose:
#   - Rebuild flameshot-git and sparklines-git when their upstream has
#     new commits, test the result, and publish nemesis_repo once.
#   - A package that fails to build or fails its test is taken out again
#     and never published. The rebuild watch then mails and nags.
#   - Steps aside when another build or publish is busy, when somebody
#     has unpublished work in nemesis_repo, and on Saturday (that day a
#     publish rewrites the repo history, which should not run unattended).
#     The next run tries again; after two days of waiting it alerts.
#
#   Why: neither package is in chaotic-aur, so users only get upstream
#   fixes when we build them. Run by systemd/kiro-auto-build.timer.
#
#   Usage: auto-build.sh            check, build, test, publish
#          auto-build.sh --check    only say what would be built
#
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
# Configuration
#####################################################################
BUILD_DIR="$(dirname -- "${SCRIPT_DIR}")"
REPO_DIR="${HOME}/EDU/nemesis_repo"
PKG_DIR="${REPO_DIR}/x86_64"
REPO_URL="https://erikdubois.github.io/nemesis_repo/x86_64"
CHROOT="${HOME}/Documents/chroot-archlinux"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/kiro-auto-build"
WATCH_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/kiro-rebuild-watch"
UNPUBLISHED="${STATE_DIR}/unpublished"
WAITING="${STATE_DIR}/waiting-since"

# Fewest days between two builds: flameshot gets 10 to 20 commits a month.
PACKAGES=(sparklines-git flameshot-git)
declare -A MIN_DAYS=([sparklines-git]=0 [flameshot-git]=7)

# shellcheck source=../packages.conf
source "${BUILD_DIR}/packages.conf"

#####################################################################
# Error handling
#####################################################################
on_error() {
    echo "${RED}ERROR on line $1: $2${RESET}"
    raise_alert "auto-build" "script-$(date +%F)" "auto-build.sh stopped on line $1: $2"
    sleep 10
}
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

#####################################################################
# Functions
#####################################################################
# Hands the alert to rebuild-watch.sh, which mails it once and nags until Seen.
raise_alert() {
    local name="$1" what="$2" detail="$3" id="autobuild-$1-$2"
    [[ -f "${WATCH_STATE}/pending/${id}" || -f "${WATCH_STATE}/acked/${id}" ]] && return 0
    mkdir -p "${WATCH_STATE}/pending"
    {
        echo "source=upstream"
        echo "trigger=${name}"
        echo "old=last build"
        echo "new=${what}"
        echo "rebuild=${name}"
        echo "hint=The automatic build needs a look: journalctl _SYSTEMD_USER_UNIT=kiro-auto-build.service"
        echo "change=${detail}"
        echo "detected=$(date '+%Y-%m-%d %H:%M')"
        echo "mailed=no"
    } >"${WATCH_STATE}/pending/${id}"
}

state_field() {
    sed -n "s/^$2=//p" "${BUILD_DIR}/$1/.build-state" 2>/dev/null | head -n1
}

upstream_head() {
    git ls-remote "${PKG_UPSTREAM[$1]}" "${PKG_UPSTREAM_REF[$1]:-HEAD}" 2>/dev/null | awk 'NR == 1 { print $1 }'
}

# Newest package file of $1 in the repo folder.
newest_file() {
    find "${PKG_DIR}" -maxdepth 1 -name "$1-*.pkg.tar.zst" | pacsort -f | tail -n1
}

is_due() {
    local pkg="$1" new old built days
    new="$(upstream_head "$pkg" || true)"
    old="$(state_field "$pkg" upstream_commit)"
    if [[ -z "$new" ]]; then
        log_warn "${pkg}: upstream not reachable, trying again next run"
        return 1
    fi
    if [[ "$new" == "$old" ]]; then
        echo "${pkg}: up to date (${old:0:7})"
        return 1
    fi
    built="$(date -d "$(state_field "$pkg" built)" +%s 2>/dev/null || echo 0)"
    days=$((($(date +%s) - built) / 86400))
    if ((days < MIN_DAYS[$pkg])); then
        echo "${pkg}: new commits (${old:0:7} -> ${new:0:7}), last build ${days} days ago, waiting for ${MIN_DAYS[$pkg]}"
        return 1
    fi
    echo "${pkg}: build needed (${old:0:7} -> ${new:0:7})"
}

others_busy() {
    pgrep -x makechrootpkg >/dev/null && return 0
    pgrep -f '^(/usr/bin/|/bin/)?bash [^ ]*(/flow-|kiro-[^ ]*batch|up\.sh|1-build-all-packages\.sh)' >/dev/null
}

# up.sh commits everything it finds, so unpublished work of somebody else must never be there.
foreign_changes() {
    local own='x86_64/(sparklines-git|flameshot-git)-'
    # After a publish of ours that failed halfway, the database and index.html are ours too.
    [[ -f "$UNPUBLISHED" ]] && own+='|x86_64/nemesis_repo|index\.html|\.pkg\.tar\.zst\.sig$'
    git -C "$REPO_DIR" status --porcelain --untracked-files=all | grep -vE "$own" || true
}

can_work() {
    local reason=""
    if [[ "$(date +%u)" -eq 6 ]]; then
        reason="Saturday: a publish today rewrites the repo history"
    elif others_busy; then
        reason="another build or publish is running"
    elif [[ -n "$(foreign_changes)" ]]; then
        reason="unpublished work in nemesis_repo: $(foreign_changes | head -n3 | paste -sd';')"
    fi
    if [[ -z "$reason" ]]; then
        rm -f "$WAITING"
        return 0
    fi
    log_warn "Not now, next run tries again: ${reason}"
    [[ -f "$WAITING" ]] || date +%s >"$WAITING"
    if (($(date +%s) - $(<"$WAITING") > 2 * 86400)); then
        raise_alert "auto-build" "waiting-$(<"$WAITING")" "Waiting for more than two days: ${reason}"
    fi
    return 1
}

# Runs the new program in the chroot it was built in, which has the libraries users get.
smoke_test() {
    local pkg="$1" file="$2" dir out
    dir="$(mktemp -d)"
    bsdtar -xf "$file" -C "$dir" || return 1
    chmod 755 "$dir"
    case "$pkg" in
        sparklines-git)
            out="$(arch-nspawn "${CHROOT}/${USER}" --bind-ro="${dir}:/mnt" /mnt/usr/bin/sparklines 1 5 22 2>&1)" || true
            grep -q '▁▂█' <<<"$out" || { echo "$out"; return 1; }
            ;;
        flameshot-git)
            out="$(arch-nspawn "${CHROOT}/${USER}" --bind-ro="${dir}:/mnt" \
                /usr/bin/env QT_QPA_PLATFORM=offscreen timeout 60 /mnt/usr/bin/flameshot --version 2>&1)" || true
            grep -qE '^Flameshot v?[0-9]' <<<"$out" || { echo "$out"; return 1; }
            ;;
        *) echo "no test for ${pkg}"; return 1 ;;
    esac
    rm -rf "$dir"
    echo "${pkg}: test passed"
}

# Puts the published package file and the build state back, so the next run retries.
take_out() {
    local pkg="$1" file
    git -C "$REPO_DIR" restore -- "x86_64/${pkg}-*"
    git -C "$REPO_DIR" ls-files --others -- "x86_64/${pkg}-*" | while IFS= read -r file; do
        rm -v "${REPO_DIR}/${file}"
    done
    cp "${STATE_DIR}/${pkg}.build-state" "${BUILD_DIR}/${pkg}/.build-state"
}

build_one() {
    local pkg="$1" old_file old_ver new_file new_ver commit problem=""
    commit="$(upstream_head "$pkg" || true)"
    old_file="$(newest_file "$pkg")"
    old_ver="$(pacman -Qp "$old_file" 2>/dev/null | awk '{ print $2 }')"
    cp "${BUILD_DIR}/${pkg}/.build-state" "${STATE_DIR}/${pkg}.build-state"

    log_section "Building ${pkg}"
    if ! (cd "${BUILD_DIR}/${pkg}" && ./build.sh); then
        problem="the build failed"
    else
        new_file="$(newest_file "$pkg")"
        new_ver="$(pacman -Qp "$new_file" 2>/dev/null | awk '{ print $2 }')"
        if (($(vercmp "$new_ver" "$old_ver") <= 0)); then
            problem="version ${new_ver} is not newer than ${old_ver}, pacman would never offer it"
        elif ! smoke_test "$pkg" "$new_file"; then
            problem="${new_ver} was built but failed its test"
        fi
    fi

    if [[ -n "$problem" ]]; then
        log_error "${pkg}: ${problem}. Not published."
        take_out "$pkg"
        raise_alert "$pkg" "${commit:0:7}" "$problem"
        return 1
    fi
    echo "${pkg} ${old_ver} -> ${new_ver}" >>"$UNPUBLISHED"
}

# $1 = message, $2 = sound file (played by the notification daemon).
tell() {
    notify-send --app-name="Kiro auto build" -i dialog-information \
        --hint="string:sound-file:/usr/share/sounds/ocean/stereo/$2.oga" "Kiro auto build" "$1" || true
}

# GitHub Pages serves a push some minutes later; only then can users update.
wait_until_live() {
    local try live pkg ver missing
    for try in {1..30}; do
        live="$(curl -sfL --max-time 30 "${REPO_URL}/nemesis_repo.db?${EPOCHSECONDS}" | tar tz 2>/dev/null || true)"
        missing=0
        while read -r pkg _ _ ver; do
            grep -qxF "${pkg}-${ver}/" <<<"$live" || missing=1
        done <"$UNPUBLISHED"
        [[ "$missing" -eq 0 ]] && return 0
        echo "Not live yet (check ${try} of 30)"
        sleep 30
    done
    return 1
}

publish() {
    local pkg ver
    [[ -f "$UNPUBLISHED" ]] || return 0
    can_work || return 0
    log_section "Publishing nemesis_repo: $(paste -sd',' "$UNPUBLISHED")"
    if ! "${HOME}/.bin/kiro-unlock-signing-key.sh" || ! "${REPO_DIR}/up.sh"; then
        raise_alert "auto-build" "publish-$(date +%F)" "Built and tested, but the publish failed; the next run retries it"
        return 1
    fi
    while read -r pkg _ _ ver; do
        if ! tar tzf "${PKG_DIR}/nemesis_repo.db" | grep -xF "${pkg}-${ver}/" >/dev/null; then
            raise_alert "auto-build" "publish-$(date +%F)" "${pkg} ${ver} is not in the published database"
            return 1
        fi
    done <"$UNPUBLISHED"
    if wait_until_live; then
        tell "Updated on nemesis_repo: $(paste -sd',' "$UNPUBLISHED")" complete-media-burn
    else
        tell "Pushed, but not live on GitHub Pages after 15 minutes: $(paste -sd',' "$UNPUBLISHED")" message-attention
    fi
    log_success "Published: $(paste -sd',' "$UNPUBLISHED")"
    rm -f "$UNPUBLISHED"
}

# Only the state files: other sessions may have work in this repo.
push_build_state() {
    local files=("${PACKAGES[@]/%//.build-state}")
    git -C "$BUILD_DIR" diff --quiet HEAD -- "${files[@]}" && return 0
    git -C "$BUILD_DIR" commit -q -m "Record automatic rebuild" -- "${files[@]}"
    git -C "$BUILD_DIR" push -q origin HEAD || log_warn "Push of the build state failed, it goes out with the next push"
}

#####################################################################
# Main
#####################################################################
main() {
    local pkg due=() failed=0
    mkdir -p "$STATE_DIR"

    log_section "Checking ${PACKAGES[*]}"
    for pkg in "${PACKAGES[@]}"; do
        if is_due "$pkg"; then due+=("$pkg"); fi
    done
    [[ "${1:-}" == "--check" ]] && return 0
    if [[ ${#due[@]} -eq 0 && ! -f "$UNPUBLISHED" ]]; then
        log_success "$(basename "$0") done, nothing to build"
        return 0
    fi

    # The lock of kiro-run-batch-visible.sh: one batch at a time on this machine.
    exec 9>/tmp/kiro-batch-build.lock
    if ! flock -n 9; then
        log_warn "A batch build is running, next run tries again"
        return 0
    fi
    can_work || return 0

    [[ ${#due[@]} -eq 0 ]] || tell "Build starts: ${due[*]}" message-new-instant
    for pkg in "${due[@]}"; do
        build_one "$pkg" || failed=1
    done
    publish || failed=1
    push_build_state

    [[ "$failed" -eq 0 ]] || { log_error "$(basename "$0") finished with a problem, see above"; return 0; }
    log_success "$(basename "$0") done"
}

main "$@"
