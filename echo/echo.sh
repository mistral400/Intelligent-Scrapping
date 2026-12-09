#!/usr/bin/env bash
# ECHO v0.1.1 — bibliothèque de présentation Bash 3.2+.
_echo_tty() { [ -t 1 ] && [ "${TERM:-}" != dumb ]; }
_echo_message() {
    local kind="$1" text="$2" level="${3:-0}" last="${4:-0}" symbol rgb prefix='' i
    case "$kind" in
        info) symbol='●'; rgb='138;180;232' ;;
        success) symbol='✓'; rgb='141;198;155' ;;
        warning) symbol='!'; rgb='228;189;114' ;;
        error) symbol='✗'; rgb='229;128;128' ;;
        detail) symbol='·'; rgb='136;136;136' ;;
    esac
    if [ "$level" -gt 0 ]; then
        i=1; while [ "$i" -lt "$level" ]; do prefix="$prefix  "; i=$((i + 1)); done
        if [ "$last" = 1 ]; then prefix="${prefix}└─ "; else prefix="${prefix}├─ "; fi
    fi
    if [ "${ECHO_COLOR:-auto}" = 1 ] || { [ "${ECHO_COLOR:-auto}" != 0 ] && _echo_tty; }; then
        if [ "$kind" = detail ]; then
            printf '%s\033[38;2;%sm%s %s\033[0m\n' "$prefix" "$rgb" "$symbol" "$text"
        else
            printf '%s\033[38;2;%sm%s\033[0m \033[38;2;229;229;229m%s\033[0m\n' "$prefix" "$rgb" "$symbol" "$text"
        fi
    else
        printf '%s%s %s\n' "$prefix" "$symbol" "$text"
    fi
}
echo_info() { _echo_message info "$@"; }
echo_success() { _echo_message success "$@"; }
echo_warning() { _echo_message warning "$@"; }
echo_error() { _echo_message error "$@"; }
echo_detail() { _echo_message detail "$@"; }
echo_stream() {
    local text="$1" delay="${2:-0.02}" i=0
    if _echo_tty; then
        while [ "$i" -lt "${#text}" ]; do printf '%s' "${text:$i:1}"; sleep "$delay"; i=$((i + 1)); done
        printf '\n'
    else printf '%s\n' "$text"; fi
}
echo_spinner_start() {
    ECHO_SPINNER_START=$(date +%s)
    ECHO_SPINNER_PID=''
    if _echo_tty; then
        (
            while :; do
                for frame in ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏; do
                    printf '\r\033[2K\033[38;2;181;162;237m%s\033[0m %s' "$frame" "$1"
                    sleep 0.08
                done
            done
        ) &
        ECHO_SPINNER_PID=$!
    fi
}
echo_spinner_finish() {
    local status="$1" text="$2" now duration
    if [ -n "${ECHO_SPINNER_PID:-}" ]; then
        kill "$ECHO_SPINNER_PID" 2>/dev/null || :
        wait "$ECHO_SPINNER_PID" 2>/dev/null || :
        printf '\r\033[2K'
    fi
    now=$(date +%s); duration=$((now - ECHO_SPINNER_START))
    if [ "$status" -eq 0 ]; then echo_success "$text (${duration} s)"; else echo_error "$text (${duration} s)"; fi
    ECHO_SPINNER_PID=''
}

ECHO-INFO() { echo_info "$@"; }
ECHO-SUCCESS() { echo_success "$@"; }
ECHO-WARN() { echo_warning "$@"; }
ECHO-ERROR() { echo_error "$@"; }
ECHO-DETAIL() { echo_detail "$@"; }
ECHO-STREAM() { echo_stream "$@"; }
ECHO-COLOR() {
    local hex="${1#\#}" r g b
    shift
    [[ "$hex" =~ ^[0-9a-fA-F]{6}$ ]] || return 2
    r=$((16#${hex:0:2})); g=$((16#${hex:2:2})); b=$((16#${hex:4:2}))
    if [ "${ECHO_COLOR:-auto}" = 1 ] || { [ "${ECHO_COLOR:-auto}" != 0 ] && _echo_tty; }; then
        printf '\033[38;2;%s;%s;%sm%s\033[0m\n' "$r" "$g" "$b" "$*"
    else printf '%s\n' "$*"; fi
}
ECHO-LOAD() {
    local current="$1" total="$2" pct i bar=""
    shift 2
    [[ "$current" =~ ^(0|[1-9][0-9]*)$ && "$total" =~ ^[1-9][0-9]*$ ]] || return 2
    [ "$current" -le "$total" ] || return 2
    pct=$((current * 100 / total))
    for ((i=0;i<20;i++)); do
        if [ "$i" -lt "$((pct / 5))" ]; then bar="${bar}━"; else bar="${bar}─"; fi
    done
    ECHO-COLOR "#B5A2ED" "$bar $pct% $*"
}
ECHO-SPIN() {
    local label="$1" status=0
    shift
    if [ "${1:-}" = -- ]; then shift; fi
    [ "$#" -gt 0 ] || return 2
    if [ "${ECHO_QUIET_TASK:-0}" = 1 ] && _echo_tty; then
        echo_spinner_start "$label"
    else
        ECHO_SPINNER_START=$(date +%s)
        ECHO_SPINNER_PID=""
        echo_info "$label"
    fi
    "$@" || status=$?
    echo_spinner_finish "$status" "$label"
    return "$status"
}
