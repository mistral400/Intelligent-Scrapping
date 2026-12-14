#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BASE_DIR"

source echo/echo.sh

PI_IP="${PI_IP:-192.168.77.2}"
PI_USER="${PI_USER:-matisserv}"
PI_SSH_PORT="${PI_SSH_PORT:-22}"
BROADCAST="${PIPI_BROADCAST:-192.168.77.255}"
PI_PROJECT_DIR="${PI_PROJECT_DIR:-~/Intelligent-Scrapping}"
case "$PI_PROJECT_DIR" in
    \~/*) ;;
    *) echo_error "PI_PROJECT_DIR doit être relatif au dossier personnel du Pi (~/...)"; exit 2 ;;
esac
PI_PROJECT_SUBDIR="${PI_PROJECT_DIR#\~/}"
MAC_RESULTS_DIR="${MAC_RESULTS_DIR:-$HOME/Intelligent-Scrapping/resultats}"

if ! [[ "$PI_SSH_PORT" =~ ^[0-9]+$ ]] || [ "$PI_SSH_PORT" -lt 1 ] || [ "$PI_SSH_PORT" -gt 65535 ]; then
    echo_error "PI_SSH_PORT doit être compris entre 1 et 65535"
    exit 2
fi
if [ -z "$PI_PROJECT_SUBDIR" ] || ! [[ "$PI_PROJECT_SUBDIR" =~ ^[a-zA-Z0-9_./-]+$ ]]; then
    echo_error "PI_PROJECT_DIR contient des caractères non pris en charge"
    exit 2
fi
case "/$PI_PROJECT_SUBDIR/" in
    */../*|*/./*) echo_error "PI_PROJECT_DIR ne peut contenir . ou .. comme répertoire"; exit 2 ;;
esac

PIPI_PID=""

cleanup() {
    if [ -n "$PIPI_PID" ]; then
        kill "$PIPI_PID" 2>/dev/null || :
        wait "$PIPI_PID" 2>/dev/null || :
    fi
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

echo_info "INTELLIGENT-SCRAPPING — Mac"

echo_detail "Raspberry Pi : $PI_IP" 1

mkdir -p logs
mkdir -p "$MAC_RESULTS_DIR"

ECHO_QUIET_TASK=1 ECHO-SPIN \
    "Vérification du Raspberry Pi" \
    ping -c 1 "$PI_IP" >/dev/null

python3 - "$BROADCAST" <<'PY'
import ipaddress
import sys

try:
    ipaddress.IPv4Address(sys.argv[1])
except ipaddress.AddressValueError:
    raise SystemExit("PIPI_BROADCAST doit être une adresse IPv4")
PY

echo_success "Raspberry Pi accessible"

echo_info "Démarrage du nœud receiver"

bash script.sh receiver --broadcast "$BROADCAST" \
    > logs/pipi-mac.log 2>&1 &

PIPI_PID=$!

sleep 1

if ! kill -0 "$PIPI_PID" 2>/dev/null; then
    echo_error "Impossible de démarrer PIPI"
    exit 1
fi

echo_success "Nœud receiver démarré"

echo_info "Lancement distant du pipeline"

ssh -t -p "$PI_SSH_PORT" "$PI_USER@$PI_IP" \
    "cd \"\$HOME/$PI_PROJECT_SUBDIR\" && bash pi.bash"

echo_success "Exécution distribuée terminée"

echo_detail "Résultats : $MAC_RESULTS_DIR"

open "$MAC_RESULTS_DIR"
