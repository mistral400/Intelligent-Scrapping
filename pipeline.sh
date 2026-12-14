
#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$BASE_DIR/echo/echo.sh"
cd "$BASE_DIR"

DEBUT=$(date +%s)
RUN_ID="$(date +%Y%m%d-%H%M%S)-$$"
DOSSIER="resultats/$RUN_ID"
PIPI_REGISTRY_DIR="${PIPI_DIR:-$BASE_DIR}"
case "$PIPI_REGISTRY_DIR" in
    /*) ;;
    *) PIPI_REGISTRY_DIR="$BASE_DIR/$PIPI_REGISTRY_DIR" ;;
esac
PIPI_REGISTRY="$PIPI_REGISTRY_DIR/pipi"

mkdir -p logs "$DOSSIER"

# Conserver les couleurs sur le terminal, mais pas dans le journal.
if [[ -t 1 && ${TERM:-} != dumb ]]; then
    export ECHO_COLOR=1
else
    export ECHO_COLOR=0
fi
exec 3>&1
export ECHO_SPINNER_FD=3
exec > >(tee >(LC_ALL=C sed $'s/\x1b\\[[0-9;]*m//g' >> "logs/$RUN_ID.log")) 2>&1

trap 'echo_error "Pipeline interrompu à la ligne $LINENO"' ERR

format_sha256() {
    local line

    while IFS= read -r line; do
        case "$line" in
            *": OK")
                echo_success "$line" 1
                ;;
            *)
                printf '%s\n' "$line"
                ;;
        esac
    done
}


echo_info "INTELLIGENT-SCRAPPING"
echo_detail "Machine : $(hostname)" 1
echo_detail "Date : $(date)" 1
echo_detail "Session : $RUN_ID" 1 1

echo
echo_info "[1/8] Vérification des dépendances"
bash script/verifier.sh

echo
echo_info "[2/8] Découverte du réseau PIPI"

python3 - "$PIPI_REGISTRY" <<'PY'
import json
import sys
from datetime import datetime, timezone

with open(sys.argv[1]) as f:
    data = json.load(f)

age = (
    datetime.now(timezone.utc)
    - datetime.fromisoformat(data["updated_at"])
).total_seconds()

if not data.get("discovery_running") or not data.get("ready"):
    raise SystemExit("ERREUR : réseau indisponible")

if not 0 <= age <= 10:
    raise SystemExit("ERREUR : registre périmé")

from echo import echo as ECHO
ECHO.success("Réseau opérationnel")
PY

echo
echo_info "[3/8] Extraction des composants"

# Archiver les anciens résultats pour éviter
# de confondre les anciennes et nouvelles données.
mkdir -p "$DOSSIER/anciens"

for element in Composanto.xlsx PDF; do
    if [[ -e "$element" ]]; then
        mv "$element" "$DOSSIER/anciens/"
    fi
done

bash script/lancer.sh

echo
echo_info "[4/8] Validation des résultats"

python3 - <<'PY'
from pathlib import Path
from openpyxl import load_workbook
import re

refs = {
    m.group(1)
    for url in Path("liens.txt").read_text().splitlines()
    if (m := re.search(r"/(C\d+)\.html", url))
}

wb = load_workbook("Composanto.xlsx", read_only=True)
rows = list(wb.active.values)[1:]
wb.close()

found = {str(row[1]) for row in rows if len(row) >= 2}
pdfs = list(Path("PDF").glob("*.pdf"))

if not refs or found != refs or len(rows) != len(refs):
    raise SystemExit("ERREUR : résultats Excel incomplets")

if len(pdfs) != len(refs):
    raise SystemExit("ERREUR : nombre de PDF incorrect")

for pdf in pdfs:
    with pdf.open("rb") as f:
        if f.read(5) != b"%PDF-":
            raise SystemExit(f"ERREUR : PDF invalide : {pdf}")

from echo import echo as ECHO
ECHO.success(f"Composants validés : {len(refs)}")
ECHO.success(f"PDF validés : {len(pdfs)}")
PY

echo
echo_info "[5/8] Collecte des métadonnées"

mkdir -p "$DOSSIER/export/PDF"

cp Composanto.xlsx "$DOSSIER/export/"
cp PDF/*.pdf "$DOSSIER/export/PDF/"

{
    bash script/informations.sh Composanto.xlsx

    for fichier in PDF/*.pdf; do
        bash script/informations.sh "$fichier"
    done
} > "$DOSSIER/export/informations.txt"

pdf_files=("$DOSSIER/export/PDF/"*.pdf)

echo_detail "Fichier Excel : Composanto.xlsx" 1
echo_detail "Documents PDF : ${#pdf_files[@]}" 1
echo_detail "Métadonnées : informations.txt" 1 1
echo_success "Collecte terminée"

echo
echo_info "[6/8] Certification SHA-256"

(
    cd "$DOSSIER/export"
    if command -v shasum >/dev/null 2>&1; then
        hash_cmd=(shasum -a 256)
    else
        hash_cmd=(sha256sum)
    fi
    "${hash_cmd[@]}" Composanto.xlsx PDF/*.pdf informations.txt \
        > SHA256SUMS.txt

    "${hash_cmd[@]}" -c SHA256SUMS.txt | format_sha256
)

echo
echo_info "[7/8] Transfert sécurisé SSH/SCP"


# Destination unique pour chaque execution
EXPORT="$DOSSIER/export"
ENVOI="$DOSSIER/envoi/$RUN_ID"

mkdir -p "$DOSSIER/envoi"
mv "$EXPORT" "$ENVOI"

# Identifier le Mac depuis le registre PIPI
MAC_IP=$(python3 - "$PIPI_REGISTRY" <<'PIPI'
import json
import ipaddress
import sys
from datetime import datetime, timezone

with open(sys.argv[1]) as f:
    data = json.load(f)

age = (
    datetime.now(timezone.utc)
    - datetime.fromisoformat(data["updated_at"])
).total_seconds()

nodes = [
    n for n in data["nodes"]
    if n["role"] == "receiver"
    and n["status"] == "online"
    and not n.get("self")
]

if (
    not data.get("ready")
    or not data.get("discovery_running")
    or not 0 <= age <= 10
    or len(nodes) != 1
):
    raise SystemExit("Machine réceptrice indisponible")

print(ipaddress.IPv4Address(nodes[0]["ip"]))
PIPI
)

MAC_USER="${SCRAPPING_MAC_USER:-matisserheaume-viale}"
SSH_PORT="${SCRAPPING_SSH_PORT:-22}"

bash script/transfert.sh "$ENVOI"

echo
echo_info "[8/8] Vérification de l'intégrité distante"

if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    (cd "${SCRAPPING_DEST:?}/$RUN_ID" && shasum -a 256 -c SHA256SUMS.txt) | format_sha256
else
    REMOTE_DEST="${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}"
    case "$REMOTE_DEST" in *[!a-zA-Z0-9_./~\-]*) echo_error "Destination distante invalide"; exit 1 ;; esac
ssh -p "$SSH_PORT" -o BatchMode=yes \
    -o StrictHostKeyChecking=yes \
    -o ConnectTimeout=5 \
    "$MAC_USER@$MAC_IP" \
    "cd ${REMOTE_DEST%/}/$RUN_ID && \
    shasum -a 256 -c SHA256SUMS.txt" | format_sha256
fi

echo_success "Intégrité distante : VALIDÉE"
if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    echo_detail "Destination locale : $SCRAPPING_DEST/$RUN_ID"
else
    echo_detail "Destination : $MAC_IP:${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}/$RUN_ID"
fi


FIN=$(date +%s)

echo
ECHO-COLOR "#B5A2ED" "========================================"
echo_success "Pipeline terminé et validé"
echo_detail "Session : $RUN_ID" 1
echo_detail "Durée totale : $((FIN - DEBUT)) s" 1
echo_detail "Intégrité distante : 100 %" 1
echo_detail "Étapes validées : 8/8" 1
echo_detail "Code de retour : 0" 1 1
ECHO-COLOR "#B5A2ED" "========================================"
