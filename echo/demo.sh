#!/usr/bin/env bash
# Auteur : Matisse Rhéa
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/echo.sh"
echo_info 'ECHO — démonstration'
echo_detail 'Présentation des étapes' 1
echo_success 'Préparation terminée' 1
echo_warning 'Opération simulée' 1
echo_error 'Exemple d’erreur' 1 1
echo_stream 'Le texte peut apparaître progressivement.'
echo_spinner_start 'Traitement simulé'
sleep 1
echo_spinner_finish 0 'Traitement simulé terminé'
echo_spinner_start 'Autre traitement simulé'
sleep 1
echo_spinner_finish 1 'Échec simulé'
