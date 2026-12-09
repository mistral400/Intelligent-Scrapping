#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BASE_DIR"

source echo/echo.sh

PI_IP="${PI_IP:-192.168.77.2}"
PI_USER="${PI_USER:-matisserv}"
BROADCAST="${PIPI_BROADCAST:-192.168.77.255}"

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
mkdir -p ~/Intelligent-Scrapping/resultats

ECHO_QUIET_TASK=1 ECHO-SPIN \
    "Vérification du Raspberry Pi" \
    ping -c 1 "$PI_IP" >/dev/null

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

ssh -t "$PI_USER@$PI_IP" \
    'cd ~/Intelligent-Scrapping && bash pi.bash'

echo_success "Exécution distribuée terminée"

echo_detail "Résultats : ~/Intelligent-Scrapping/resultats"

open ~/Intelligent-Scrapping/resultats