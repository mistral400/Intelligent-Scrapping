#!/usr/bin/bash

echo "8=====D Lancement Python ꓷ=====8"
echo ""

# ===== 1. Déterminer l'emplacement du script =====
SCRIPT_DIR=$(dirname "$(realpath "$0")")

# ===== 2. Se déplacer dans le dossier principal du projet =====
PROJET_DIR=$(dirname "$SCRIPT_DIR")
cd "$PROJET_DIR" || { echo "Erreur : impossible d'acceder au dossier principal"; exit 1; }

echo "Dossier : $(pwd)"

# ===== 3. Vérifier que main.py existe =====
if [ ! -f main.py ]; then
    echo "Erreur : main.py n'existe pas dans $(pwd)"
    exit 1
fi

echo "Programme : main.py"

# ===== 4. Mesurer le debut =====
DEBUT=$(date +%s)

# ===== 5. Lancer main.py avec Python 3 =====
echo "Lancement en cours..."
python3 main.py
RC=$?

# ===== 6. Mesurer la fin + calculer la duree =====
FIN=$(date +%s)
DUREE=$((FIN - DEBUT))

# ===== 7. Afficher le resultat =====
echo ""
if [ $RC -eq 0 ]; then
    echo "Execution reussie !"
else
    echo "Execution echouee !"
fi
echo "Duree : $DUREE secondes"
echo "Code de retour : $RC"

# ===== 8. Message de fin + code de retour =====
echo ""
echo "8=====D Finito ꓷ=====8"
exit $RC

