#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BASE_DIR"

source echo/echo.sh

# La configuration propre au Pi est chargée ici, y compris en SSH non interactif.
if [ -f "$BASE_DIR/config.local.env" ]; then
    set -a
    source "$BASE_DIR/config.local.env"
    set +a
fi

# Utiliser le venv du dépôt s'il existe; garder Python système comme solution de repli.
if [ -x "$BASE_DIR/.venv/bin/python3" ]; then
    PATH="$BASE_DIR/.venv/bin:$PATH"
    export PATH
fi

BROADCAST="${PIPI_BROADCAST:-192.168.77.255}"
PIPI_REGISTRY_DIR="${PIPI_DIR:-$BASE_DIR}"
case "$PIPI_REGISTRY_DIR" in
    /*) ;;
    *) PIPI_REGISTRY_DIR="$BASE_DIR/$PIPI_REGISTRY_DIR" ;;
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

echo_info "INTELLIGENT-SCRAPPING — Raspberry Pi"

mkdir -p logs

echo_info "Démarrage du nœud scraping"

bash script.sh scraping --broadcast "$BROADCAST" \
    > logs/pipi-pi.log 2>&1 &

PIPI_PID=$!

wait_network() {
    local i

    for ((i=0; i<30; i++)); do

        kill -0 "$PIPI_PID" 2>/dev/null || return 1

        if python3 - "$PIPI_REGISTRY_DIR/pipi" <<'PY'
import json
import sys
from datetime import datetime, timezone

try:
    with open(sys.argv[1]) as f:
        data = json.load(f)

    age = (
        datetime.now(timezone.utc)
        - datetime.fromisoformat(data["updated_at"])
    ).total_seconds()

    assert data["ready"]
    assert data["discovery_running"]
    assert 0 <= age <= 10

except (OSError, ValueError, KeyError, AssertionError):
    raise SystemExit(1)
PY
        then
            return 0
        fi

        sleep 1
    done

    return 1
}

ECHO_QUIET_TASK=1 ECHO-SPIN \
    "Découverte des nœuds PIPI" wait_network

echo_success "Réseau opérationnel"

export ECHO_QUIET_TASK=1

bash pipeline.sh
