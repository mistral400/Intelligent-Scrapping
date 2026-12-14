#!/usr/bin/bash
# Auteur : Matisse Rhéaume-Viale
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/echo/echo.sh"

# ===== Initialiser la variable d'erreur =====
ERREUR=0

# ===== Programmes Linux =====
echo_info "Dépendances système"

# python3
command -v python3 > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "Python 3 est installé"
else
    echo_error "Python 3 est manquant"
    ERREUR=1
fi

# ssh
command -v ssh > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "SSH est installé"
else
    echo_error "SSH est manquant"
    ERREUR=1
fi

# scp
command -v scp > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "SCP est installé"
else
    echo_error "SCP est manquant"
    ERREUR=1
fi

# stat
command -v stat > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "stat est installé"
else
    echo_error "stat est manquant"
    ERREUR=1
fi

# sha256sum
command -v shasum > /dev/null 2>&1 || command -v sha256sum > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "sha256sum est installé"
else
    echo_error "sha256sum est manquant"
    ERREUR=1
fi

# ===== Bibliotheques Python =====
echo_info "Bibliothèques Python"

# requests
python3 -c "import requests" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "requests est installé"
else
    echo_error "requests est manquant"
    ERREUR=1
fi

# bs4
python3 -c "import bs4" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "BeautifulSoup4 est installé"
else
    echo_error "BeautifulSoup4 est manquant"
    ERREUR=1
fi

# html5lib
python3 -c "import html5lib" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "html5lib est installé"
else
    echo_error "html5lib est manquant"
    ERREUR=1
fi

# openpyxl
python3 -c "import openpyxl" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "openpyxl est installé"
else
    echo_error "openpyxl est manquant"
    ERREUR=1
fi

# ===== Resultat final =====
if [ $ERREUR -eq 0 ]; then
    echo_success "Toutes les dépendances sont disponibles"
fi

exit $ERREUR

