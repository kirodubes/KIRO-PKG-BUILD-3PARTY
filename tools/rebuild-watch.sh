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
#   - Sync a private copy of the pacman databases (no root, the system
#     is never touched) and check every trigger in rebuild-triggers.conf.
#   - When Arch ships a trigger update that breaks packages we built
#     (Hyprland -> the plugins, libalpm -> pamac, Qt -> calamares, ...),
#     record a pending alert, email it once, and show a desktop
#     notification with a Seen button.
#   - A pending alert is shown again on every run (1 min after login,
#     then every hour) until Seen is clicked.
#   - Also check every project in upstream-watch.conf: when its latest
#     GitHub release differs from the tag in our UPSTREAM file, raise
#     the same alert (once per release) so a vendored bump is not missed.
#     A branch or a pull request can be followed there too, for a
#     package that carries our own patch (fastcompmgr).
#   - Changes nothing in any package; the rebuild stays manual.
#
#   Why: users wait for these rebuilds while Erik is away from the PC,
#   so the update has to reach him the moment it lands, and a missed
#   notification must come back. Run by systemd/kiro-rebuild-watch.timer.
#
#   Usage: rebuild-watch.sh            check + mail + notify
#          rebuild-watch.sh --status   list pending alerts
#          rebuild-watch.sh --test     fake alert through mail + notification
#          rebuild-watch.sh --ack ID   mark an alert as seen by hand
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
# Error handling
#####################################################################
on_error() {
    echo "${RED}ERROR on line $1: $2${RESET}"
    sleep 10
}
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

#####################################################################
# Functions
#####################################################################
SELF="${SCRIPT_DIR}/$(basename -- "${BASH_SOURCE[0]}")"
CONF="${SCRIPT_DIR}/rebuild-triggers.conf"
UPSTREAM_CONF="${SCRIPT_DIR}/upstream-watch.conf"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/kiro-rebuild-watch"
SEEN="${STATE_DIR}/seen"
PENDING="${STATE_DIR}/pending"
ACKED="${STATE_DIR}/acked"
DB="${XDG_CACHE_HOME:-$HOME/.cache}/kiro-rebuild-watch/db"
MAIL_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/kiro-rebuild-watch/mail.conf"

trim() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

# Value of KEY in an alert file (KEY=value lines).
alert_get() {
    sed -n "s/^$2=//p" "$1" | head -n1
}

sync_db() {
    log_section "Syncing a private pacman database in ${DB}"
    mkdir -p "$DB"
    [[ -L "${DB}/local" ]] || ln -s /var/lib/pacman/local "${DB}/local"
    fakeroot -- pacman -Sy --dbpath "$DB" --logfile /dev/null >/dev/null
}

# Arch's own package info: core first, then extra (never a Kiro/third-party repo).
pkg_info() {
    pacman -Si --dbpath "$DB" "core/$1" 2>/dev/null || pacman -Si --dbpath "$DB" "extra/$1" 2>/dev/null
}

info_field() {
    sed -n "s/^$1 *: //p" <<<"$2" | head -n1
}

minor_of() {
    sed -E 's/^([0-9]+:)?([0-9]+)(\.([0-9]+))?.*/\2.\4/' <<<"$1"
}

# What has to change for the trigger to count, per mode.
fingerprint() {
    local mode="$1" ver="$2" info="$3" sonames
    case "$mode" in
        version | build) printf '%s' "$ver" ;;
        minor) minor_of "$ver" ;;
        # Never changes while Arch ships it, so only the package disappearing raises an alert.
        removed) printf 'present' ;;
        soname)
            sonames="$(info_field Provides "$info" | tr -s ' ' '\n' | grep -E '^lib.*\.so=' | sort | paste -sd' ' - || true)"
            if [[ -n "$sonames" ]]; then
                printf '%s' "$sonames"
            else
                minor_of "$ver"
            fi
            ;;
        *) return 1 ;;
    esac
}

alert_id() {
    tr -c 'A-Za-z0-9._-' '-' <<<"${1}-${2}" | sed 's/-*$//'
}

# The opening words of the mail and the notification, per alert source.
source_words() {
    if [[ "$(alert_get "$1" source)" == "upstream" ]]; then
        echo "Upstream news:"
    else
        echo "Arch updated"
    fi
}

create_alert() {
    local trigger="$1" old="$2" new="$3" rebuild="$4" hint="$5" change="${6:-}" source="${7:-arch}" id
    id="$(alert_id "$trigger" "$new")"
    mkdir -p "$PENDING"
    {
        echo "source=${source}"
        echo "trigger=${trigger}"
        echo "old=${old}"
        echo "new=${new}"
        echo "rebuild=${rebuild}"
        echo "hint=${hint}"
        echo "change=${change}"
        echo "detected=$(date '+%Y-%m-%d %H:%M')"
        echo "mailed=no"
    } >"${PENDING}/${id}"
    log_warn "${trigger} ${old} -> ${new}: time to build ${CYAN}${rebuild}${RESET}"
}

check_triggers() {
    local first_run=false line trigger mode rebuild hint info ver fp old_line old_fp old_ver tmp
    [[ -f "$SEEN" ]] || first_run=true
    tmp="$(mktemp "${STATE_DIR}/seen.XXXXXX")"
    log_section "Checking $(grep -cvE '^[[:space:]]*(#|$)' "$CONF") triggers"
    while IFS= read -r line; do
        [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
        IFS='|' read -r trigger mode rebuild hint <<<"$line"
        trigger="$(trim "$trigger")" mode="$(trim "$mode")" rebuild="$(trim "$rebuild")" hint="$(trim "$hint")"
        old_line="$(grep -m1 -P "^\Q${trigger}\E\t" "$SEEN" 2>/dev/null || true)"
        if ! info="$(pkg_info "$trigger")"; then
            # Seen before and now gone: Arch dropped it (wlroots0.18, 2026-09). Alert once, then remember it as removed.
            if [[ -n "$old_line" ]] && ! $first_run && [[ "$(cut -f2 <<<"$old_line")" != "removed" ]]; then
                old_ver="$(cut -f3 <<<"$old_line")"
                create_alert "$trigger" "$old_ver" "removed" "$rebuild" "$hint" "dropped from core and extra"
                printf '%s\t%s\t%s\n' "$trigger" "removed" "$old_ver" >>"$tmp"
            else
                log_warn "${trigger} not found in core or extra -- check rebuild-triggers.conf"
                [[ -n "$old_line" ]] && echo "$old_line" >>"$tmp"
            fi
            continue
        fi
        ver="$(info_field Version "$info")"
        # Mode build keeps the pkgrel: Arch can rebuild a package without a new version (hyprland 0.57.2-4 -> -5).
        [[ "$mode" == "build" ]] || ver="${ver%-*}"
        fp="$(fingerprint "$mode" "$ver" "$info")"
        if [[ -n "$old_line" ]] && ! $first_run; then
            old_fp="$(cut -f2 <<<"$old_line")"
            old_ver="$(cut -f3 <<<"$old_line")"
            if [[ "$old_fp" != "$fp" ]]; then
                # A soname bump can come without a version change, so show what moved.
                if [[ "$mode" == "soname" && "$old_fp" == lib* ]]; then
                    create_alert "$trigger" "$old_ver" "$ver" "$rebuild" "$hint" "${old_fp} -> ${fp}"
                else
                    create_alert "$trigger" "$old_ver" "$ver" "$rebuild" "$hint"
                fi
            else
                echo "${trigger} ${ver}: unchanged"
            fi
        else
            echo "${trigger} ${ver}: recorded"
        fi
        printf '%s\t%s\t%s\n' "$trigger" "$fp" "$ver" >>"$tmp"
    done <"$CONF"
    mv "$tmp" "$SEEN"
    $first_run && log_info "First run: current versions recorded, alerts start from the next Arch update"
    return 0
}

check_release() {
    local name="$1" file="$2" rebuild="$3" hint="$4" repo vendored latest id
    file="${file/#\~/$HOME}"
    if [[ ! -r "$file" ]]; then
        log_warn "${name}: ${file} not found -- check upstream-watch.conf"
        return 0
    fi
    repo="$(grep -m1 -oP 'github\.com/\K[^/\s]+/[^/\s]+' "$file" | sed 's/\.git$//' || true)"
    vendored="$(sed -n 's/^tag: *//p' "$file" | head -n1)"
    if [[ -z "$repo" || -z "$vendored" ]]; then
        log_warn "${name}: no GitHub URL or tag line in ${file}"
        return 0
    fi
    # Unauthenticated API: 60 calls an hour, plenty for an hourly timer.
    latest="$(curl --silent --fail --max-time 30 "https://api.github.com/repos/${repo}/releases/latest" \
        | python3 -c 'import json, sys; print(json.load(sys.stdin).get("tag_name", ""))' 2>/dev/null || true)"
    if [[ -z "$latest" ]]; then
        log_warn "${name}: GitHub gave no latest release for ${repo} -- trying again next run"
        return 0
    fi
    if [[ "$latest" == "$vendored" ]]; then
        echo "${name} ${vendored}: up to date"
        return 0
    fi
    id="$(alert_id "$name" "$latest")"
    if [[ -f "${PENDING}/${id}" || -f "${ACKED}/${id}" ]]; then
        echo "${name} ${latest}: already alerted (we vendor ${vendored})"
        return 0
    fi
    create_alert "$name" "$vendored" "$latest" "$rebuild" "$hint" \
        "https://github.com/${repo}/releases/tag/${latest}" upstream
}

# The commit_pins of a hyprpm.toml, one "hyprland-commit plugin-commit # comment" per line, in file order
# (newest last), so the last line names the newest pin.
hyprpm_pins() {
    grep -oP '\[\s*"\K[0-9a-f]{40}"\s*,\s*"[0-9a-f]{40}"\s*\],?\s*(#.*)?' \
        | sed -E 's/"\s*,\s*"/ /; s/"\s*\],?\s*/ /; s/ +$//'
}

check_pins() {
    local name="$1" repo="$2" rebuild="$3" hint="$4" saved="${STATE_DIR}/pins/$1" now added old_label new_label id
    now="$(curl --silent --fail --max-time 30 "https://raw.githubusercontent.com/${repo}/HEAD/hyprpm.toml" \
        | hyprpm_pins || true)"
    if [[ -z "$now" ]]; then
        log_warn "${name}: no commit_pins in ${repo}'s hyprpm.toml -- trying again next run"
        return 0
    fi
    mkdir -p "${STATE_DIR}/pins"
    if [[ ! -f "$saved" ]]; then
        printf '%s\n' "$now" >"$saved"
        echo "${name}: $(wc -l <"$saved") pins recorded"
        return 0
    fi
    # Compare on the two commits only, so a reworded comment is not a change.
    added="$(comm -13 <(cut -d' ' -f1,2 "$saved" | sort) <(cut -d' ' -f1,2 <<<"$now" | sort))"
    if [[ -z "$added" ]]; then
        echo "${name}: pins unchanged"
        return 0
    fi
    old_label="$(tail -n1 "$saved" | sed -n 's/.*# *//p')"
    new_label="$(grep -F -- "$(tail -n1 <<<"$added")" <<<"$now" | sed -n 's/.*# *//p')"
    id="$(alert_id "$name" "$(tail -n1 <<<"$added" | cut -c42-48)")"
    create_alert "$name" "${old_label:-last pin}" "${new_label:-new pin}" "$rebuild" "$hint" \
        "new pin(s): $(tr '\n' ';' <<<"$added" | sed 's/;$//') -- https://github.com/${repo}/blob/HEAD/hyprpm.toml" upstream
    printf '%s\n' "$now" >"$saved"
}

# Compare what GitHub says now with the last run; alert on a change, the first run only records.
# The saved value moves on after the alert, so every change is reported once.
track_change() {
    local name="$1" now="$2" rebuild="$3" hint="$4" url="$5" saved="${STATE_DIR}/tracked/$1" old
    mkdir -p "${STATE_DIR}/tracked"
    if [[ ! -f "$saved" ]]; then
        printf '%s\n' "$now" >"$saved"
        echo "${name}: ${now} recorded"
        return 0
    fi
    old="$(<"$saved")"
    if [[ "$old" == "$now" ]]; then
        echo "${name}: ${now}, unchanged"
        return 0
    fi
    create_alert "$name" "$old" "$now" "$rebuild" "$hint" "$url" upstream
    printf '%s\n' "$now" >"$saved"
}

# source = owner/repo#branch
check_branch() {
    local name="$1" repo="${2%%#*}" ref="${2#*#}" commit
    commit="$(curl --silent --fail --max-time 30 "https://api.github.com/repos/${repo}/commits/${ref}" \
        | python3 -c 'import json, sys; print(json.load(sys.stdin)["sha"][:10])' 2>/dev/null || true)"
    if [[ -z "$commit" ]]; then
        log_warn "${name}: GitHub gave no commit for ${repo} ${ref} -- trying again next run"
        return 0
    fi
    track_change "$name" "$commit" "$3" "$4" "https://github.com/${repo}/commits/${ref}"
}

# source = owner/repo#number
check_pull() {
    local name="$1" repo="${2%%#*}" number="${2#*#}" state
    state="$(curl --silent --fail --max-time 30 "https://api.github.com/repos/${repo}/pulls/${number}" \
        | python3 -c 'import json, sys
d = json.load(sys.stdin)
print("merged" if d["merged"] else d["state"], "with", d["comments"] + d["review_comments"], "comments")' 2>/dev/null || true)"
    if [[ -z "$state" ]]; then
        log_warn "${name}: GitHub gave no answer for ${repo} pull request ${number} -- trying again next run"
        return 0
    fi
    track_change "$name" "$state" "$3" "$4" "https://github.com/${repo}/pull/${number}"
}

check_upstreams() {
    local line name kind src rebuild hint
    [[ -f "$UPSTREAM_CONF" ]] || return 0
    log_section "Checking $(grep -cvE '^[[:space:]]*(#|$)' "$UPSTREAM_CONF") upstreams"
    while IFS= read -r line; do
        [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
        IFS='|' read -r name kind src rebuild hint <<<"$line"
        name="$(trim "$name")" kind="$(trim "$kind")" src="$(trim "$src")"
        rebuild="$(trim "$rebuild")" hint="$(trim "$hint")"
        case "$kind" in
            release) check_release "$name" "$src" "$rebuild" "$hint" ;;
            pins) check_pins "$name" "$src" "$rebuild" "$hint" ;;
            branch) check_branch "$name" "$src" "$rebuild" "$hint" ;;
            pull) check_pull "$name" "$src" "$rebuild" "$hint" ;;
            *) log_warn "${name}: unknown kind '${kind}' in upstream-watch.conf" ;;
        esac
    done <"$UPSTREAM_CONF"
    return 0
}

send_mail() {
    local file="$1" trigger old new rebuild hint change subject msg
    trigger="$(alert_get "$file" trigger)" old="$(alert_get "$file" old)" new="$(alert_get "$file" new)"
    rebuild="$(alert_get "$file" rebuild)" hint="$(alert_get "$file" hint)"
    change="$(alert_get "$file" change)"
    # Own 0600 file in ~/.config; holds MAIL_TO, SMTP_USER, SMTP_PASS (Gmail app password).
    # shellcheck source=/dev/null
    source "$MAIL_CONF"
    if [[ -z "${MAIL_TO:-}" || -z "${SMTP_USER:-}" || -z "${SMTP_PASS:-}" ]]; then
        log_warn "${MAIL_CONF} is incomplete -- desktop notification only"
        return 0
    fi
    subject="Kiro rebuild: ${trigger} ${old} -> ${new} - build ${rebuild}"
    msg="$(mktemp)"
    {
        echo "From: Kiro rebuild watch <${MAIL_FROM:-$SMTP_USER}>"
        echo "To: ${MAIL_TO}"
        echo "Subject: ${subject}"
        echo "Date: $(date -R)"
        echo "Content-Type: text/plain; charset=UTF-8"
        echo
        echo "$(source_words "$file") ${trigger}: ${old} -> ${new}"
        if [[ "$(alert_get "$file" source)" == "upstream" ]]; then
            echo "Details: ${change}"
        elif [[ -n "$change" ]]; then
            echo "Library change: ${change}"
        fi
        echo
        echo "Time to rebuild: ${rebuild}"
        echo
        echo "What to do: ${hint}"
        echo
        echo "Detected: $(alert_get "$file" detected)"
        echo "Click Seen on the desktop notification to stop the reminders."
    } >"$msg"
    # The password goes in through a curl config on a pipe, so it never shows up in ps.
    if curl --silent --show-error --ssl-reqd --max-time 60 \
        --url "smtps://${SMTP_HOST:-smtp.gmail.com}:465" \
        --mail-from "${MAIL_FROM:-$SMTP_USER}" --mail-rcpt "$MAIL_TO" \
        --upload-file "$msg" -K <(printf 'user = "%s:%s"\n' "$SMTP_USER" "$SMTP_PASS"); then
        sed -i 's/^mailed=no$/mailed=yes/' "$file"
        log_success "Mailed: ${subject}"
    else
        log_warn "Mail failed for ${trigger} -- retrying on the next run"
    fi
    rm -f "$msg"
}

mail_pending() {
    local file
    for file in "$PENDING"/*; do
        [[ -f "$file" ]] || continue
        [[ "$(alert_get "$file" mailed)" == "no" ]] || continue
        if [[ ! -r "$MAIL_CONF" ]]; then
            log_warn "No ${MAIL_CONF} -- desktop notification only"
            return 0
        fi
        send_mail "$file"
    done
}

# Each notification waits for its click in its own transient unit: the oneshot
# service would otherwise kill it on exit. The fixed unit name avoids duplicates
# while one is still on screen.
notify_pending() {
    local file id unit
    for file in "$PENDING"/*; do
        [[ -f "$file" ]] || continue
        id="$(basename "$file")"
        unit="kiro-rebuild-ack-${id}"
        if systemctl --user is-active --quiet "${unit}.service"; then
            echo "${id}: notification still on screen"
            continue
        fi
        systemd-run --user --collect --quiet --unit="$unit" "$SELF" --notify "$id" \
            || log_warn "Could not start the notification for ${id}"
    done
}

xml_escape() {
    sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' <<<"$1"
}

show_notification() {
    local id="$1" file="${PENDING}/$1" answer body
    [[ -f "$file" ]] || return 0
    body="$(source_words "$file") $(alert_get "$file" trigger) $(alert_get "$file" old) -> $(alert_get "$file" new)."
    [[ -n "$(alert_get "$file" change)" ]] && body+=$'\n'"$(alert_get "$file" change)"
    body+=$'\n'"$(alert_get "$file" hint)"
    answer="$(notify-send --app-name="Kiro rebuild watch" --icon=software-update-urgent \
        --hint=string:sound-file:/usr/share/sounds/ocean/stereo/message-attention.oga \
        --urgency=critical --expire-time=0 --action=seen=Seen --wait \
        "Time to build: $(alert_get "$file" rebuild)" "$(xml_escape "$body")" || true)"
    if [[ "$answer" == "seen" ]]; then
        ack_alert "$id"
    else
        echo "${id}: closed without Seen -- shown again on the next run"
    fi
}

ack_alert() {
    local id="$1"
    if [[ ! -f "${PENDING}/${id}" ]]; then
        log_warn "No pending alert ${id}"
        return 0
    fi
    mkdir -p "$ACKED"
    mv "${PENDING}/${id}" "${ACKED}/${id}"
    log_success "${id} marked as seen"
}

show_status() {
    local file found=false
    log_section "Pending rebuild alerts"
    for file in "$PENDING"/*; do
        [[ -f "$file" ]] || continue
        found=true
        printf '%s%s%s  %s -> %s  build: %s  (detected %s, mailed %s)\n' "$CYAN" "$(basename "$file")" "$RESET" \
            "$(alert_get "$file" old)" "$(alert_get "$file" new)" "$(alert_get "$file" rebuild)" \
            "$(alert_get "$file" detected)" "$(alert_get "$file" mailed)"
    done
    $found || echo "None"
}

#####################################################################
# Main
#####################################################################
main() {
    mkdir -p "$STATE_DIR" "$PENDING"
    case "${1:-}" in
        --notify)
            show_notification "${2:?alert id}"
            return 0
            ;;
        --ack)
            ack_alert "${2:?alert id}"
            return 0
            ;;
        --status)
            show_status
            return 0
            ;;
        --test)
            create_alert "TEST" "1.0" "2.0" "nothing (test alert)" "This is a test of the rebuild watch: click Seen."
            ;;
        "")
            exec 9>"${STATE_DIR}/lock"
            if ! flock -n 9; then
                log_info "Another rebuild-watch run is busy"
                return 0
            fi
            sync_db
            check_triggers
            check_upstreams
            ;;
        *)
            log_error "Unknown option: $1"
            return 1
            ;;
    esac
    mail_pending
    notify_pending
    log_success "$(basename "$0") done"
}

main "$@"
