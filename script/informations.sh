#!/usr/bin/bash
#!/usr/bin/bash

echo "8=====D Informations fichier ꓷ=====8"

if [ $# -ne 1 ]; then
    echo "Erreur : vous devez fournir exactement 1 fichier en argument"
    exit 1
fi

# Vérifier que le fichier existe
if [ ! -f "$1" ]; then
    echo "Erreur : le fichier '$1' n'existe pas"
    exit 1
fi

# Obtenir le nom du fichier sans son chemin car sinon trop long
NOM=$(basename "$1")

# Afficher le nom
echo "Fichier : $NOM"

# Afficher la date de creation
echo "Creation : $(stat -c %w "$1")"

# Afficher la date de derniere modification
echo "Modification : $(stat -c %y "$1")"

# Afficher la taille en octets
echo "Taille : $(stat -c %s "$1") octets"

# SHASHASHA256
echo "SHA256 : $(sha256sum "$1" | cut -c 1-256)"

echo "8=====D Finito ꓷ=====8"

