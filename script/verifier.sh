#!/usr/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/echo/echo.sh"

# ===== Initialiser la variable d'erreur =====
ERREUR=0

# ===== Programmes Linux =====
echo_info "=== Programmes Linux ==="

# python3
command -v python3 > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "Pypython est installationner"
else
    echo_error "Python 3 est manquant"
    ERREUR=1
fi

# ssh
command -v ssh > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "ssh est installe yay"
else
    echo_error "ssh est perdu"
    ERREUR=1
fi

# scp
command -v scp > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "scp est installe"
else
    echo_error "scp est manquant"
    ERREUR=1
fi

# stat
command -v stat > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "stat est installe"
else
    echo_error "stat est manquant"
    ERREUR=1
fi

# sha256sum
command -v shasum > /dev/null 2>&1 || command -v sha256sum > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "sha256sum est installe"
else
    echo_error "sha256sum est manquant"
    ERREUR=1
fi

# ===== Bibliotheques Python =====
echo_info "=== Bibliotheques Python ==="

# requests
python3 -c "import requests" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "requests est installe"
else
    echo_error "requests est manquant"
    ERREUR=1
fi

# bs4
python3 -c "import bs4" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "bs4 est installe"
else
    echo_error "bs4 est manquant"
    ERREUR=1
fi

# html5lib
python3 -c "import html5lib" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "html5lib est installe"
else
    echo_error "html5lib est manquant"
    ERREUR=1
fi

# openpyxl
python3 -c "import openpyxl" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo_success "openpyxl est installe"
else
    echo_error "openpyxl est manquant"
    ERREUR=1
fi

# ===== Resultat final =====
if [ $ERREUR -eq 0 ]; then
    echo_success "toute est good"
fi

exit $ERREUR

