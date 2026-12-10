#!/usr/bin/env bash
# Auteur : Matisse Rhéa
# Simulation locale : aucune opération du pipeline réel n'est exécutée.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/echo.sh"
scenario="${1:-succes}"
case "$scenario" in
    succes|avertissement|echec) ;;
    *) printf 'Usage : %s [succes|avertissement|echec]\n' "$0" >&2; exit 2 ;;
esac

debut=$(date +%s)
echo_info "Intelligent-Scrapping — simulation locale ($scenario)"
echo_detail 'Aucune connexion ni transfert réel' 1 1

etape() {
    local numero="$1" titre="$2" resultat="$3" code="${4:-0}"
    echo_spinner_start "[$numero/8] $titre"
    sleep 0.5
    echo_spinner_finish "$code" "[$numero/8] $resultat"
}

etape 1 'Vérification des dépendances' 'Dépendances disponibles'
if [ "$scenario" = avertissement ]; then
    echo_warning 'Une dépendance facultative est simulée comme absente' 1 1
fi
etape 2 'Vérification du réseau' 'Réseau simulé disponible'
etape 3 'Exécution du scraping' 'Scraping simulé terminé'
etape 4 'Validation des résultats' 'Résultats simulés validés'
echo_detail 'Composants et PDF simulés : 3' 1 1
etape 5 'Collecte des fichiers et métadonnées' 'Collecte simulée terminée'
etape 6 'Génération des empreintes SHA-256' 'Empreintes simulées générées et vérifiées'
if [ "$scenario" = echec ]; then
    etape 7 'Transfert vers le Mac' 'Échec simulé du transfert' 1
    echo_error 'Simulation interrompue avant la vérification distante'
    exit 1
fi
etape 7 'Transfert vers le Mac' 'Transfert simulé terminé'
etape 8 'Vérification SHA-256 distante' 'Intégrité distante simulée validée'
fin=$(date +%s)
echo_success "Simulation terminée ($((fin - debut)) s)"
