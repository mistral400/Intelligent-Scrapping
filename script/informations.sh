#!/usr/bin/bash
# Auteur : Matisse Rhéaume-Viale
#!/usr/bin/bash

echo "===== Informations fichier ====="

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
if [ "$(uname -s)" = Darwin ]; then
    echo "Creation : $(stat -f %SB "$1")"
else
    echo "Creation : $(stat -c %w "$1")"
fi

# Afficher la date de derniere modification
if [ "$(uname -s)" = Darwin ]; then
    echo "Modification : $(stat -f %Sm "$1")"
else
    echo "Modification : $(stat -c %y "$1")"
fi

# Afficher la taille en octets
if [ "$(uname -s)" = Darwin ]; then
    echo "Taille : $(stat -f %z "$1") octets"
else
    echo "Taille : $(stat -c %s "$1") octets"
fi

# SHASHASHA256
if command -v shasum >/dev/null 2>&1; then
    echo "SHA256 : $(shasum -a 256 "$1")"
else
    echo "SHA256 : $(sha256sum "$1")"
fi

echo "===== Finito ====="

