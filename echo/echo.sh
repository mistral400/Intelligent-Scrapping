#!/usr/bin/env bash
# Auteur : Matisse Rhéaume-Viale
# ECHO v0.1.1 — Bibliothèque d'affichage en terminal (compatible Bash 3.2+).

# Vérifie si la sortie standard (fd 1) est un terminal interactif et non "dumb".
_echo_tty() { [ -t 1 ] && [ "${TERM:-}" != dumb ]; }

# Fonction interne générique pour afficher un message typé, indenté et coloré.
# Arguments :
#   $1 (kind)  : type de message (info, success, warning, error, detail)
#   $2 (text)  : texte à afficher
#   $3 (level) : niveau d'indentation en arbre (0 par défaut)
#   $4 (last)  : vaut 1 si c'est le dernier élément d'une branche (└─), sinon 0 (├─)
_echo_message() {
    local kind="$1" text="$2" level="${3:-0}" last="${4:-0}" symbol rgb prefix='' i

    # Associe chaque type de message à un symbole et une couleur RGB (R;G;B).
    case "$kind" in
        info)    symbol='●'; rgb='138;180;232' ;;
        success) symbol='✓'; rgb='141;198;155' ;;
        warning) symbol='!'; rgb='228;189;114' ;;
        error)   symbol='✗'; rgb='229;128;128' ;;
        detail)  symbol='·'; rgb='136;136;136' ;;
    esac

    # Construit le préfixe d'indentation arborescent si level > 0.
    if [ "$level" -gt 0 ]; then
        i=1
        while [ "$i" -lt "$level" ]; do
            prefix="$prefix  "
            i=$((i + 1))
        done
        if [ "$last" = 1 ]; then
            prefix="${prefix}└─ "
        else
            prefix="${prefix}├─ "
        fi
    fi

    # Applique les séquences ANSI truecolor (24 bits) si ECHO_COLOR=1,
    # ou en mode auto (par défaut) lorsque la sortie est un TTY et ECHO_COLOR != 0.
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

# Raccourcis publics (en minuscules) pour chaque type de message.
echo_info()    { _echo_message info "$@"; }
echo_success() { _echo_message success "$@"; }
echo_warning() { _echo_message warning "$@"; }
echo_error()   { _echo_message error "$@"; }
echo_detail()  { _echo_message detail "$@"; }

# Affiche un texte caractère par caractère avec un délai (effet "machine à écrire").
# Arguments : $1 = texte, $2 = délai en secondes entre chaque caractère (défaut : 0.02).
echo_stream() {
    local text="$1" delay="${2:-0.02}" i=0
    if _echo_tty; then
        while [ "$i" -lt "${#text}" ]; do
            printf '%s' "${text:$i:1}"
            sleep "$delay"
            i=$((i + 1))
        done
        printf '\n'
    else
        printf '%s\n' "$text"
    fi
}

# Démarre un spinner animé bicolore (bleu et rouge) en arrière-plan.
# Argument : $1 = libellé affiché à côté du spinner.
_echo_spinner_tty() {
    [ -t "${ECHO_SPINNER_FD:-1}" ] && [ "${TERM:-}" != dumb ]
}

echo_spinner_start() {
    ECHO_SPINNER_START=$(date +%s)
    ECHO_SPINNER_PID=''
    if _echo_spinner_tty; then
        (
            
            local idx=0 rgb
            while :; do
                for frame in ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏; do
                    if [ "$idx" -eq 0 ]; then
                        rgb='80;150;255'
                    else
                        rgb='235;85;85'
                    fi
                    idx=$(( (idx + 1) % 2 ))
                    printf '\r\033[2K\033[38;2;%sm%s\033[0m %s' "$rgb" "$frame" "$1" >&"${ECHO_SPINNER_FD:-1}"
                    sleep 0.08
                done
            done
        ) &
        ECHO_SPINNER_PID=$!
    fi
}

# Arrête le spinner, calcule la durée écoulée et affiche un bilan succès/erreur.
# Arguments : $1 = code de retour (0 = succès, autre = erreur), $2 = libellé.
echo_spinner_finish() {
    local exit_code="$1" text="$2" now duration
    if [ -n "${ECHO_SPINNER_PID:-}" ]; then
        kill "$ECHO_SPINNER_PID" 2>/dev/null || :
        wait "$ECHO_SPINNER_PID" 2>/dev/null || :
        printf '\r\033[2K' >&"${ECHO_SPINNER_FD:-1}" 
    fi
    now=$(date +%s)
    duration=$((now - ECHO_SPINNER_START))
    if [ "$exit_code" -eq 0 ]; then
        echo_success "$text (${duration} s)"
    else
        echo_error "$text (${duration} s)"
    fi
    ECHO_SPINNER_PID=''
}

# --- Alias en majuscules avec tirets ---

ECHO-INFO()    { echo_info "$@"; }
ECHO-SUCCESS() { echo_success "$@"; }
ECHO-WARN()    { echo_warning "$@"; }
ECHO-ERROR()   { echo_error "$@"; }
ECHO-DETAIL()  { echo_detail "$@"; }
ECHO-STREAM()  { echo_stream "$@"; }

# Affiche un texte dans une couleur hexadécimale sur 6 chiffres (#RRGGBB ou RRGGBB).
# Retourne 2 si le code hexadécimal est invalide.
ECHO-COLOR() {
    local hex="${1#\#}" r g b
    shift
    [[ "$hex" =~ ^[0-9a-fA-F]{6}$ ]] || return 2
    r=$((16#${hex:0:2}))
    g=$((16#${hex:2:2}))
    b=$((16#${hex:4:2}))
    if [ "${ECHO_COLOR:-auto}" = 1 ] || { [ "${ECHO_COLOR:-auto}" != 0 ] && _echo_tty; }; then
        printf '\033[38;2;%s;%s;%sm%s\033[0m\n' "$r" "$g" "$b" "$*"
    else
        printf '%s\n' "$*"
    fi
}

# Affiche une barre de progression de 20 caractères selon (current / total).
# Arguments : $1 = valeur courante, $2 = total (> 0), reste = libellé optionnel.
# Retourne 2 si les valeurs sont invalides ou si current > total.
ECHO-LOAD() {
    local current="$1" total="$2" pct i bar=""
    shift 2
    [[ "$current" =~ ^(0|[1-9][0-9]*)$ && "$total" =~ ^[1-9][0-9]*$ ]] || return 2
    [ "$current" -le "$total" ] || return 2
    pct=$((current * 100 / total))
    for ((i=0;i<20;i++)); do
        if [ "$i" -lt "$((pct / 5))" ]; then
            bar="${bar}━"
        else
            bar="${bar}─"
        fi
    done
    ECHO-COLOR "#B5A2ED" "$bar $pct% $*"
}

# Exécute une commande en affichant un spinner (si ECHO_QUIET_TASK=1 et TTY)
# ou un simple message d'info, puis affiche le résultat et la durée.
# Arguments : $1 = libellé, [-- optionnel], commande et ses arguments.
ECHO-SPIN() {
    local label="$1" exit_code=0
    shift
    if [ "${1:-}" = -- ]; then shift; fi
    [ "$#" -gt 0 ] || return 2

    if [ "${ECHO_QUIET_TASK:-0}" = 1 ] && _echo_spinner_tty; then
        echo_spinner_start "$label"
    else
        ECHO_SPINNER_START=$(date +%s)
        ECHO_SPINNER_PID=""
        echo_info "$label"
    fi

    "$@" || exit_code=$?

    echo_spinner_finish "$exit_code" "$label"
    return "$exit_code"
}
