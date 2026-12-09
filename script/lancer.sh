#!/usr/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/echo/echo.sh"

# ===== 1. Déterminer l'emplacement du script =====
SCRIPT_DIR=$(dirname "$(realpath "$0")")

# ===== 2. Se déplacer dans le dossier principal du projet =====
PROJET_DIR=$(dirname "$SCRIPT_DIR")
cd "$PROJET_DIR" || { echo_error "Erreur : impossible d'acceder au dossier principal"; exit 1; }

echo_detail "Dossier : $(pwd)"

# ===== 3. Vérifier que main.py existe =====
if [ ! -f main.py ]; then
    echo_error "Erreur : main.py n'existe pas dans $(pwd)"
    exit 1
fi

echo_detail "Moteur de scraping : Python 3" 1

# ===== 4. Mesurer le debut =====
DEBUT=$(date +%s)

# ===== 5. Lancer main.py avec Python 3 =====
if _echo_spinner_tty && [ "${ECHO_QUIET_TASK:-1}" = 1 ]; then
    SCRAPING_LOG=$(mktemp) || exit 1

    ECHO_QUIET_TASK=1 ECHO-SPIN "Scraping des composants" \
        bash -c 'python3 main.py > "$1" 2>&1' _ "$SCRAPING_LOG"
    RC=$?

    cat "$SCRAPING_LOG"
    rm -f "$SCRAPING_LOG"
    SPIN_USED=1
else
    echo_info "Lancement en cours..."
    python3 main.py
    RC=$?
    SPIN_USED=0
fi

# ===== 6. Mesurer la fin + calculer la duree =====
FIN=$(date +%s)
DUREE=$((FIN - DEBUT))

# ===== 7. Afficher le resultat =====
if [ $RC -eq 0 ]; then
    echo_success "Execution reussie !"
else
    echo_error "Execution echouee !"
fi
if [ "$SPIN_USED" -eq 0 ]; then
    echo_detail "Duree : $DUREE secondes"
fi
echo_detail "Code de retour : $RC"

# ===== 8. Message de fin + code de retour =====
exit $RC

