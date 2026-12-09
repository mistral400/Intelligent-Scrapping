
#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$BASE_DIR/echo/echo.sh"
cd "$BASE_DIR"

DEBUT=$(date +%s)
RUN_ID="$(date +%Y%m%d-%H%M%S)-$$"
DOSSIER="resultats/$RUN_ID"

mkdir -p logs "$DOSSIER"

# Conserver les couleurs sur le terminal, mais pas dans le journal.
if [[ -t 1 && ${TERM:-} != dumb ]]; then
    export ECHO_COLOR=1
else
    export ECHO_COLOR=0
fi
exec > >(tee >(LC_ALL=C sed 

trap 'echo_error "Pipeline interrompu à la ligne $LINENO"' ERR

echo_info "INTELLIGENT-SCRAPPING"
echo_detail "Machine : $(hostname)" 1
echo_detail "Date : $(date)" 1
echo_detail "Session : $RUN_ID" 1 1

echo
echo_info "[1/8] Vérification des dépendances"
bash script/verifier.sh

echo
echo_info "[2/8] Vérification du réseau"

python3 - <<'PY'
import json
from datetime import datetime, timezone

with open("pipi") as f:
    data = json.load(f)

age = (
    datetime.now(timezone.utc)
    - datetime.fromisoformat(data["updated_at"])
).total_seconds()

if not data.get("discovery_running") or not data.get("ready"):
    raise SystemExit("ERREUR : réseau indisponible")

if not 0 <= age <= 10:
    raise SystemExit("ERREUR : registre périmé")

print("Réseau opérationnel")
PY

echo
echo_info "[3/8] Exécution du scraping"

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

print(f"Composants validés : {len(refs)}")
print(f"PDF validés : {len(pdfs)}")
PY

echo
echo_info "[5/8] Collecte des fichiers et métadonnées"

mkdir -p "$DOSSIER/export/PDF"

cp Composanto.xlsx "$DOSSIER/export/"
cp PDF/*.pdf "$DOSSIER/export/PDF/"

{
    bash script/informations.sh Composanto.xlsx

    for fichier in PDF/*.pdf; do
        bash script/informations.sh "$fichier"
    done
} > "$DOSSIER/export/informations.txt"

echo
echo_info "[6/8] Génération des empreintes SHA-256"

(
    cd "$DOSSIER/export"
    if command -v shasum >/dev/null 2>&1; then
        hash_cmd=(shasum -a 256)
    else
        hash_cmd=(sha256sum)
    fi
    "${hash_cmd[@]}" Composanto.xlsx PDF/*.pdf informations.txt \
        > SHA256SUMS.txt

    "${hash_cmd[@]}" -c SHA256SUMS.txt
)

echo
echo_info "[7/8] Transfert vers le Mac"


# Destination unique pour chaque execution
EXPORT="$DOSSIER/export"
ENVOI="$DOSSIER/envoi/$RUN_ID"

mkdir -p "$DOSSIER/envoi"
mv "$EXPORT" "$ENVOI"

# Identifier le Mac depuis le registre PIPI
MAC_IP=$(python3 - <<'PIPI'
import json
import ipaddress
from datetime import datetime, timezone

with open("pipi") as f:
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

MAC_USER="matisserheaume-viale"

bash script/transfert.sh "$ENVOI"

echo
echo_info "[8/8] Verification SHA-256 distante"

if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    (cd "${SCRAPPING_DEST:?}/$RUN_ID" && shasum -a 256 -c SHA256SUMS.txt)
else
    REMOTE_DEST="${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}"
    case "$REMOTE_DEST" in *[!a-zA-Z0-9_./~\-]*) echo_error "Destination distante invalide"; exit 1 ;; esac
ssh -o BatchMode=yes \
    -o StrictHostKeyChecking=yes \
    -o ConnectTimeout=5 \
    "$MAC_USER@$MAC_IP" \
    "cd ${REMOTE_DEST%/}/$RUN_ID && \
    shasum -a 256 -c SHA256SUMS.txt"
fi

echo_success "Integrite distante : VALIDEE"
if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    echo_detail "Destination locale : $SCRAPPING_DEST/$RUN_ID"
else
    echo_detail "Destination : $MAC_IP:${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}/$RUN_ID"
fi


FIN=$(date +%s)

echo
echo_success "Pipeline terminé et validé ($((FIN - DEBUT)) s)"
echo_detail "Session : $RUN_ID"
s/\\x1b\\[[0-9;]*m//g' >> "logs/$RUN_ID.log")) 2>&1

trap 'echo_error "Pipeline interrompu à la ligne $LINENO"' ERR

echo_info "INTELLIGENT-SCRAPPING"
echo_detail "Machine : $(hostname)" 1
echo_detail "Date : $(date)" 1
echo_detail "Session : $RUN_ID" 1 1

echo
echo_info "[1/8] Vérification des dépendances"
bash script/verifier.sh

echo
echo_info "[2/8] Vérification du réseau"

python3 - <<'PY'
import json
from datetime import datetime, timezone

with open("pipi") as f:
    data = json.load(f)

age = (
    datetime.now(timezone.utc)
    - datetime.fromisoformat(data["updated_at"])
).total_seconds()

if not data.get("discovery_running") or not data.get("ready"):
    raise SystemExit("ERREUR : réseau indisponible")

if not 0 <= age <= 10:
    raise SystemExit("ERREUR : registre périmé")

print("Réseau opérationnel")
PY

echo
echo_info "[3/8] Exécution du scraping"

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

print(f"Composants validés : {len(refs)}")
print(f"PDF validés : {len(pdfs)}")
PY

echo
echo_info "[5/8] Collecte des fichiers et métadonnées"

mkdir -p "$DOSSIER/export/PDF"

cp Composanto.xlsx "$DOSSIER/export/"
cp PDF/*.pdf "$DOSSIER/export/PDF/"

{
    bash script/informations.sh Composanto.xlsx

    for fichier in PDF/*.pdf; do
        bash script/informations.sh "$fichier"
    done
} > "$DOSSIER/export/informations.txt"

echo
echo_info "[6/8] Génération des empreintes SHA-256"

(
    cd "$DOSSIER/export"
    if command -v shasum >/dev/null 2>&1; then
        hash_cmd=(shasum -a 256)
    else
        hash_cmd=(sha256sum)
    fi
    "${hash_cmd[@]}" Composanto.xlsx PDF/*.pdf informations.txt \
        > SHA256SUMS.txt

    "${hash_cmd[@]}" -c SHA256SUMS.txt
)

echo
echo_info "[7/8] Transfert vers le Mac"


# Destination unique pour chaque execution
EXPORT="$DOSSIER/export"
ENVOI="$DOSSIER/envoi/$RUN_ID"

mkdir -p "$DOSSIER/envoi"
mv "$EXPORT" "$ENVOI"

# Identifier le Mac depuis le registre PIPI
MAC_IP=$(python3 - <<'PIPI'
import json
import ipaddress
from datetime import datetime, timezone

with open("pipi") as f:
    data = json.load(f)

age = (
    datetime.now(timezone.utc)
    - datetime.fromisoformat(data["updated_at"])
).total_seconds()

nodes = [
    n for n in data["nodes"]
    if n["role"] == "ia"
    and n["status"] == "online"
    and not n.get("self")
]

if (
    not data.get("ready")
    or not data.get("discovery_running")
    or not 0 <= age <= 10
    or len(nodes) != 1
):
    raise SystemExit("Machine IA indisponible")

print(ipaddress.IPv4Address(nodes[0]["ip"]))
PIPI
)

MAC_USER="matisserheaume-viale"

bash script/transfert.sh "$ENVOI"

echo
echo_info "[8/8] Verification SHA-256 distante"

if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    (cd "${SCRAPPING_DEST:?}/$RUN_ID" && shasum -a 256 -c SHA256SUMS.txt)
else
    REMOTE_DEST="${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}"
    case "$REMOTE_DEST" in *[!a-zA-Z0-9_./~\-]*) echo_error "Destination distante invalide"; exit 1 ;; esac
ssh -o BatchMode=yes \
    -o StrictHostKeyChecking=yes \
    -o ConnectTimeout=5 \
    "$MAC_USER@$MAC_IP" \
    "cd ${REMOTE_DEST%/}/$RUN_ID && \
    shasum -a 256 -c SHA256SUMS.txt"
fi

echo_success "Integrite distante : VALIDEE"
if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    echo_detail "Destination locale : $SCRAPPING_DEST/$RUN_ID"
else
    echo_detail "Destination : $MAC_IP:${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}/$RUN_ID"
fi


FIN=$(date +%s)

echo
echo_success "Pipeline terminé et validé ($((FIN - DEBUT)) s)"
echo_detail "Session : $RUN_ID"
