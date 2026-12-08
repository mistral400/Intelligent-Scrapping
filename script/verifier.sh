#!/usr/bin/bash

echo "8=====D Verif dependances ꓷ=====8"
echo ""

# ===== Initialiser la variable d'erreur =====
ERREUR=0

# ===== Programmes Linux =====
echo "=== Programmes Linux ==="

# python3
command -v python3 > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "Pypython est installationner"
else
    echo "Python 3 est manquant"
    ERREUR=1
fi

# ssh
command -v ssh > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "ssh est installe yay"
else
    echo "ssh est perdu"
    ERREUR=1
fi

# scp
command -v scp > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "scp est installe"
else
    echo "scp est manquant"
    ERREUR=1
fi

# stat
command -v stat > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "stat est installe"
else
    echo "stat est manquant"
    ERREUR=1
fi

# sha256sum
command -v sha256sum > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "sha256sum est installe"
else
    echo "sha256sum est manquant"
    ERREUR=1
fi

# ===== Bibliotheques Python =====
echo "=== Bibliotheques Python ==="

# requests
python3 -c "import requests" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "requests est installe"
else
    echo "requests est manquant"
    ERREUR=1
fi

# bs4
python3 -c "import bs4" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "bs4 est installe"
else
    echo "bs4 est manquant"
    ERREUR=1
fi

# html5lib
python3 -c "import html5lib" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "html5lib est installe"
else
    echo "html5lib est manquant"
    ERREUR=1
fi

# openpyxl
python3 -c "import openpyxl" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "openpyxl est installe"
else
    echo "openpyxl est manquant"
    ERREUR=1
fi

# ===== Resultat final =====
if [ $ERREUR -eq 0 ]; then
    echo "toute est good"
fi

echo ""
echo "8=====D Verif finito ꓷ=====8"

exit $ERREUR

