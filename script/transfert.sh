#!/usr/bin/bash

echo "8=====D Transfert fichier ꓷ=====8"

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
        if n["role"] == "ia"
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
    echo "Erreur : machine IA indisponible"
    exit 1
}

echo "Adresse IP du Mac detectee : $MAC_IP"
PORT=22
DEST="~/Intelligent-Scrapping/resultats/"

# ===== 1. Vérifier le nombre d'arguments =====
if [ $# -ne 1 ]; then
    echo "Erreur : vous devez fournir exactement 1 fichier ou dossier"
    echo "Usage : ./transfert.sh nom_fichier"
    exit 1
fi

# ===== 2. Vérifier l'existence =====
if [ ! -e "$1" ]; then
    echo "Erreur : l'élément '$1' n'existe pas"
    exit 1
fi

# ===== 3. Nom sans chemin + vérifier fichier ou dossier =====
NOM=$(basename "$1")
if [ -f "$1" ]; then
    TYPE="fichier"
elif [ -d "$1" ]; then
    TYPE="dossier"
else
    echo "Erreur : '$1' n'est ni un fichier ni un dossier"
    exit 1
fi
echo "Fichier : $NOM"

# ===== 4. Vérifier la connexion SSH + créer la destination =====
if ssh -o BatchMode=yes -o ConnectTimeout=5 -p "$PORT" -T "$MAC_USER@$MAC_IP" "mkdir -p $DEST && echo OK" > /dev/null 2>&1; then
    echo "Connexion SSH : OK"
else
    echo "Erreur : impossible de se connecter au Mac ($MAC_USER@$MAC_IP)"
    exit 1
fi

# ===== 5. Cible construite à partir des variables =====
CIBLE="${MAC_USER}@${MAC_IP}:${DEST}"

# ===== 6. Transférer : SOURCE -> DESTINATION =====
echo "Transfert en cours..."
if [ "$TYPE" = "dossier" ]; then
    scp -r -P "$PORT" -o BatchMode=yes -o ConnectTimeout=5 "$1" "$CIBLE"
else
    scp -P "$PORT" -o BatchMode=yes -o ConnectTimeout=5 "$1" "$CIBLE"
fi

# ===== 7. Vérifier le résultat =====
if [ $? -eq 0 ]; then
    REPLY=0
    echo "Transfert reussi ! ($TYPE transfere vers $DEST)"
else
    REPLY=1
    echo "Erreur : le transfert a echoue"
fi

# ===== 8. Message de fin + code de retour =====
echo "8=====D Finito ꓷ=====8"
exit $REPLY
