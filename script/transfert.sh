#!/usr/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/echo/echo.sh"

# ===== Configuration =====
MAC_USER="matisserheaume-viale"
SCRIPT_DIR=$(dirname "$(realpath "$0")")
PROJET_DIR=$(dirname "$SCRIPT_DIR")
REGISTRE="$PROJET_DIR/pipi"

MAC_IP=$(python3 - "$REGISTRE" <<'PY'
import json
import sys
import ipaddress

try:
    with open(sys.argv[1]) as fichier:
        registre = json.load(fichier)

    if not registre.get("discovery_running") or not registre.get("ready"):
        sys.exit(1)

    machines = [
        n for n in registre["nodes"]
        if n["role"] == "receiver"
        and n["status"] == "online"
        and not n.get("self")
    ]

    if len(machines) != 1:
        sys.exit(1)

    print(ipaddress.IPv4Address(machines[0]["ip"]))

except (OSError, ValueError, KeyError):
    sys.exit(1)
PY
) || {
    echo_error "Erreur : machine réceptrice indisponible"
    exit 1
}

echo_detail "Adresse IP du Mac detectee : $MAC_IP"
PORT=22
DEST="${SCRAPPING_DEST:-~/Intelligent-Scrapping/resultats/}"

# ===== 1. Vérifier le nombre d'arguments =====
if [ $# -ne 1 ]; then
    echo_error "Erreur : vous devez fournir exactement 1 fichier ou dossier"
    echo_detail "Usage : ./transfert.sh nom_fichier"
    exit 1
fi

# ===== 2. Vérifier l'existence =====
if [ ! -e "$1" ]; then
    echo_error "Erreur : l'élément '$1' n'existe pas"
    exit 1
fi

# ===== 3. Nom sans chemin + vérifier fichier ou dossier =====
NOM=$(basename "$1")
if [ -f "$1" ]; then
    TYPE="fichier"
elif [ -d "$1" ]; then
    TYPE="dossier"
else
    echo_error "Erreur : '$1' n'est ni un fichier ni un dossier"
    exit 1
fi
echo_detail "Fichier : $NOM"

# Mode local explicite pour les tests isolés uniquement.
if [ "${SCRAPPING_LOCAL_TRANSFER:-0}" = 1 ]; then
    echo_warning "Transfert local de remplacement : SSH/SCP non testés"
    mkdir -p "$DEST" || exit 1
    cp -R "$1" "$DEST/" || exit 1
    echo_success "Transfert local terminé"
    exit 0
fi

case "$DEST" in *[!a-zA-Z0-9_./~\-]*) echo_error "Destination distante invalide"; exit 1 ;; esac

# ===== 4. Vérifier la connexion SSH + créer la destination =====
if ssh -o BatchMode=yes -o ConnectTimeout=5 -p "$PORT" -T "$MAC_USER@$MAC_IP" "mkdir -p $DEST && echo OK" > /dev/null 2>&1; then
    echo_success "Connexion SSH : OK"
else
    echo_error "Erreur : impossible de se connecter au Mac ($MAC_USER@$MAC_IP)"
    exit 1
fi

# ===== 5. Cible construite à partir des variables =====
CIBLE="${MAC_USER}@${MAC_IP}:${DEST}"

# ===== 6. Transférer : SOURCE -> DESTINATION =====
echo_info "Transfert en cours..."
if [ "$TYPE" = "dossier" ]; then
    scp -r -P "$PORT" -o BatchMode=yes -o ConnectTimeout=5 "$1" "$CIBLE"
else
    scp -P "$PORT" -o BatchMode=yes -o ConnectTimeout=5 "$1" "$CIBLE"
fi

# ===== 7. Vérifier le résultat =====
if [ $? -eq 0 ]; then
    REPLY=0
    echo_success "Transfert reussi ! ($TYPE transfere vers $DEST)"
else
    REPLY=1
    echo_error "Erreur : le transfert a echoue"
fi

# ===== 8. Message de fin + code de retour =====
exit $REPLY
